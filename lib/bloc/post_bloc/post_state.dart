part of 'post_bloc.dart';

@immutable
sealed class PostState {}

abstract class PostsActionState extends PostState {}

final class PostInitialState extends PostState {}

/// LOADING STATE --------------------------------------------------------------
class PostLoadingState extends PostState {}

class FetchLoadingState extends PostState {}

/// ERROR STATE ----------------------------------------------------------------
class PostInternetErrorState extends PostState {}

class PostSeverErrorState extends PostState {}

/// Login ----------------------------------------------------------------------
class PostLoginSuccessState extends PostState {
  final APIResult apiResult;
  PostLoginSuccessState({required this.apiResult});
}

class PostLoginErrorState extends PostState {
  final APIResult apiResult;
  PostLoginErrorState({required this.apiResult});
}

/// Survey Profiling -----------------------------------------------------------
class PostSurveySuccessState extends PostState {
  final APIResult apiResult;
  PostSurveySuccessState({required this.apiResult});
}

class PostSurveyErrorState extends PostState {
  final APIResult apiResult;
  PostSurveyErrorState({required this.apiResult});
}

class PostNoConnectionSurveyState extends PostState {
  PostNoConnectionSurveyState();
}

/// Submit Refuse Survey -------------------------------------------------------
class PostSubmitRefuseSuccessState extends PostState {
  final APIResult apiResult;
  PostSubmitRefuseSuccessState({required this.apiResult});
}

class PostSubmitRefuseErrorState extends PostState {
  final APIResult apiResult;
  PostSubmitRefuseErrorState({required this.apiResult});
}

class PostNoConnectionSubmitRefuseState extends PostState {
  PostNoConnectionSubmitRefuseState();
}

/// Fetch App Version ----------------------------------------------------------
class FetchAppVersionSuccessState extends PostState {
  final APIResult apiResult;
  FetchAppVersionSuccessState({required this.apiResult});
}

class FetchAppVersionErrorState extends PostState {
  final APIResult apiResult;
  FetchAppVersionErrorState({required this.apiResult});
}

/// Fetch App Maintenance ------------------------------------------------------
class FetchAppMaintenanceSuccessState extends PostState {
  final APIResult apiResult;
  FetchAppMaintenanceSuccessState({required this.apiResult});
}

class FetchAppMaintenanceErrorState extends PostState {
  final APIResult apiResult;
  FetchAppMaintenanceErrorState({required this.apiResult});
}

/// Fetch Sync Survey By User --------------------------------------------------
class FetchSyncSurveySuccessState extends PostState {
  final APIResult apiResult;
  FetchSyncSurveySuccessState({required this.apiResult});
}

class FetchSyncSurveyErrorState extends PostState {
  final APIResult apiResult;
  FetchSyncSurveyErrorState({required this.apiResult});
}

/// Fetch Sync Refuse By User --------------------------------------------------
class FetchSyncRefuseSuccessState extends PostState {
  final APIResult apiResult;
  FetchSyncRefuseSuccessState({required this.apiResult});
}

class FetchSyncRefuseErrorState extends PostState {
  final APIResult apiResult;
  FetchSyncRefuseErrorState({required this.apiResult});
}

