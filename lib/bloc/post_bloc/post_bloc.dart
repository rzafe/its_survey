import 'dart:async';
import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';

import '../../data/database/app_database_instance.dart';
import '../../data/database/entities/refuse_survey_entity.dart';
import '../../data/database/entities/survey_form_entity.dart';
import '../../data/model/_model.dart';
import '../../data/provider/api_repository/_api.dart';
import '../../utilities/_utils.dart';

part 'post_event.dart';
part 'post_state.dart';

class PostBloc extends Bloc<PostEvent, PostState> {
  PostBloc() : super(PostInitialState()) {
    on<PostLoginEvent>(_postLoginEvent);
    on<PostSurveyEvent>(_postSurveyEvent);
    on<PostSubmitRefuseSurveyEvent>(_postSubmitRefuseSurveyEvent);
    on<FetchAppVersionEvent>(_fetchAppVersionEvent);
    on<FetchAppMaintenanceEvent>(_fetchAppMaintenanceEvent);
    on<FetchSyncSurveyByUserEvent>(_fetchSyncSurveyByUserEvent);
    on<FetchSyncRefuseByUserEvent>(_fetchSyncRefuseByUserEvent);
  }

  bool _isSuccessStatus(dynamic status) {
    if (status is bool) return status;
    final value = (status ?? '').toString().trim().toLowerCase();
    return value == 'true' ||
        value == '1' ||
        value == 'yes' ||
        value == 'success';
  }

  /// --------------------------------------------------------------------------
  ///                             POST
  /// --------------------------------------------------------------------------
  FutureOr<void> _postLoginEvent(
    PostLoginEvent event,
    Emitter<PostState> emit,
  ) async
  {
    emit(PostLoadingState());

    /// Internet
    bool hasInternet = await check();
    if (!hasInternet) {
      emit(PostInternetErrorState());
      return;
    }

    /// API
    try {
      APIResult success = await PostsRepo.postLogin(
        username: event.username,
        pinCode: event.pinCode,
      );
      if (_isSuccessStatus(success.status)) {
        emit(PostLoginSuccessState(apiResult: success));
      } else {
        emit(PostLoginErrorState(apiResult: success));
      }
    } catch (e) {
      emit(PostSeverErrorState());
    }
  }

  FutureOr<void> _postSurveyEvent(
    PostSurveyEvent event,
    Emitter<PostState> emit,
  ) async
  {
    emit(PostLoadingState());

    /// Internet
    bool hasInternet = await check();
    if (!hasInternet) {
      try {
        final database = await AppDatabaseProvider.getInstance();
        final dao = database.surveyFormDao;
        final nowIso = DateTime.now().toIso8601String();
        final draftId =
            event.localDraftId ?? DateTime.now().millisecondsSinceEpoch;
        final existing = event.localDraftId == null
            ? null
            : await dao.findFormById(draftId);

        final localDraft = SurveyForm(
          id: draftId,
          formJson: jsonEncode(event.formData),
          createdAt: existing?.createdAt ?? nowIso,
        );

        if (existing == null) {
          await dao.insertForm(localDraft);
        } else {
          await dao.updateForm(localDraft);
        }
      } catch (e, stackTrace) {
        printDebug('Offline Survey save error: $e\n$stackTrace');
      }

      emit(PostNoConnectionSurveyState());
      return;
    }

    /// API
    try {
      event.onProgress?.call(0);
      APIResult success = await PostsRepo.postSurveyProfiling(
        formData: event.formData,
        onProgress: event.onProgress,
      );
      if (_isSuccessStatus(success.status)) {
        await incrementSurveySyncCount();
        emit(PostSurveySuccessState(apiResult: success));
      } else {
        emit(PostSurveyErrorState(apiResult: success));
      }
    } catch (e) {
      emit(PostSeverErrorState());
    }
  }

  FutureOr<void> _postSubmitRefuseSurveyEvent(
    PostSubmitRefuseSurveyEvent event,
    Emitter<PostState> emit,
  ) async
  {
    emit(PostLoadingState());

    /// Internet
    bool hasInternet = await check();
    if (!hasInternet) {
      try {
        final database = await AppDatabaseProvider.getInstance();
        final dao = database.refuseSurveyDao;
        final nowIso = DateTime.now().toIso8601String();
        final draftId =
            event.localDraftId ?? DateTime.now().millisecondsSinceEpoch;
        final existing = event.localDraftId == null
            ? null
            : await dao.findFormById(draftId);

        final localDraft = RefuseSurvey(
          id: draftId,
          formJson: jsonEncode(event.formData),
          createdAt: existing?.createdAt ?? nowIso,
        );

        if (existing == null) {
          await dao.insertForm(localDraft);
        } else {
          await dao.updateForm(localDraft);
        }
      } catch (e, stackTrace) {
        printDebug('Offline Refuse save error: $e\n$stackTrace');
      }

      emit(PostNoConnectionSubmitRefuseState());
      return;
    }

    /// API
    try {
      event.onProgress?.call(0);
      APIResult success = await PostsRepo.postSubmitRefuseSurvey(
        formData: event.formData,
        onProgress: event.onProgress,
      );
      if (_isSuccessStatus(success.status)) {
        await incrementRefuseSyncCount();
        emit(PostSubmitRefuseSuccessState(apiResult: success));
      } else {
        emit(PostSubmitRefuseErrorState(apiResult: success));
      }
    } catch (e) {
      emit(PostSeverErrorState());
    }
  }

  /// --------------------------------------------------------------------------
  ///                             FETCH
  /// --------------------------------------------------------------------------
  FutureOr<void> _fetchAppVersionEvent(
    FetchAppVersionEvent event,
    Emitter<PostState> emit,
  ) async
  {
    emit(FetchLoadingState());

    /// Internet
    bool hasInternet = await check();
    if (!hasInternet) {
      emit(PostInternetErrorState());
      return;
    }

    /// API
    try {
      APIResult success = await PostsRepo.fetchAppVersion(
        osType: event.osType ?? '',
      );
      if (_isSuccessStatus(success.status)) {
        emit(FetchAppVersionSuccessState(apiResult: success));
      } else {
        emit(FetchAppVersionErrorState(apiResult: success));
      }
    } catch (e) {
      emit(PostSeverErrorState());
    }
  }

  FutureOr<void> _fetchAppMaintenanceEvent(
    FetchAppMaintenanceEvent event,
    Emitter<PostState> emit,
  ) async
  {
    emit(FetchLoadingState());

    /// Internet
    bool hasInternet = await check();
    if (!hasInternet) {
      emit(PostInternetErrorState());
      return;
    }

    /// API
    try {
      APIResult success = await PostsRepo.fetchAppMaintenance();
      if (_isSuccessStatus(success.status)) {
        emit(FetchAppMaintenanceSuccessState(apiResult: success));
      } else {
        emit(FetchAppMaintenanceErrorState(apiResult: success));
      }
    } catch (e) {
      emit(PostSeverErrorState());
    }
  }

  FutureOr<void> _fetchSyncSurveyByUserEvent(
    FetchSyncSurveyByUserEvent event,
    Emitter<PostState> emit,
  ) async
  {
    emit(FetchLoadingState());

    /// Internet
    bool hasInternet = await check();
    if (!hasInternet) {
      emit(PostInternetErrorState());
      return;
    }

    /// API
    try {
      APIResult success = await PostsRepo.fetchSyncSurveyByUser(
        credentialId: event.credentialId,
      );
      if (_isSuccessStatus(success.status)) {
        emit(FetchSyncSurveySuccessState(apiResult: success));
      } else {
        emit(FetchSyncSurveyErrorState(apiResult: success));
      }
    } catch (e) {
      emit(PostSeverErrorState());
    }
  }

  FutureOr<void> _fetchSyncRefuseByUserEvent(
    FetchSyncRefuseByUserEvent event,
    Emitter<PostState> emit,
  ) async
  {
    emit(FetchLoadingState());

    /// Internet
    bool hasInternet = await check();
    if (!hasInternet) {
      emit(PostInternetErrorState());
      return;
    }

    /// API
    try {
      APIResult success = await PostsRepo.fetchSyncRefuseByUser(
        credentialId: event.credentialId,
      );
      if (_isSuccessStatus(success.status)) {
        emit(FetchSyncRefuseSuccessState(apiResult: success));
      } else {
        emit(FetchSyncRefuseErrorState(apiResult: success));
      }
    } catch (e) {
      emit(PostSeverErrorState());
    }
  }
}
