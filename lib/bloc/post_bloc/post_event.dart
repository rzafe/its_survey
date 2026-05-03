part of 'post_bloc.dart';

@immutable
sealed class PostEvent {}

/// Login ----------------------------------------------------------------------
class PostLoginEvent extends PostEvent {
  final String username;
  final String pinCode;

  PostLoginEvent({required this.username, required this.pinCode});
}

/// Survey Profiling -----------------------------------------------------------
class PostSurveyEvent extends PostEvent {
  final Map<String, dynamic> formData;
  final int? localDraftId;
  final void Function(double progress)? onProgress;

  PostSurveyEvent({required this.formData, this.localDraftId, this.onProgress});
}

/// Refuse Survey --------------------------------------------------------------
class PostSubmitRefuseSurveyEvent extends PostEvent {
  final Map<String, dynamic> formData;
  final int? localDraftId;
  final void Function(double progress)? onProgress;

  PostSubmitRefuseSurveyEvent({
    required this.formData,
    this.localDraftId,
    this.onProgress,
  });
}

/// Fetch App Version ----------------------------------------------------------
class FetchAppVersionEvent extends PostEvent {
  final String? osType;

  FetchAppVersionEvent({required this.osType});
}

/// Fetch App Maintenance ------------------------------------------------------
class FetchAppMaintenanceEvent extends PostEvent {

  FetchAppMaintenanceEvent();
}

/// Fetch Sync Survey By User --------------------------------------------------
class FetchSyncSurveyByUserEvent extends PostEvent {
  final String credentialId;

  FetchSyncSurveyByUserEvent({required this.credentialId});
}

/// Fetch Sync Refuse By User --------------------------------------------------
class FetchSyncRefuseByUserEvent extends PostEvent {
  final String credentialId;

  FetchSyncRefuseByUserEvent({required this.credentialId});
}
