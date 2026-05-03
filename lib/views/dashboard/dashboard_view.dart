import 'dart:convert';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../../bloc/common/_common.dart';
import '../../bloc/post_bloc/post_bloc.dart';
import '../../data/database/app_database_instance.dart';
import '../../data/database/entities/refuse_survey_entity.dart';
import '../../data/database/entities/survey_form_entity.dart';
import '../../data/model/_model.dart';
import '../../utilities/_utils.dart';
import '../login/_login.dart';
import '../survey_form/_survey.dart';
import '../survey_form/health/_health.dart';
import '../survey_form/refuse/_refuse.dart';
import '../widgets/_widget.dart';
import 'components/_components.dart';
import 'helper/_helper.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final PostBloc _postBloc = PostBloc();

  List<SurveyForm> _surveyForms = <SurveyForm>[];
  bool _isSurveyFormsLoading = false;
  int? _syncingSurveyDraftId;
  List<RefuseSurvey> _refuseForms = <RefuseSurvey>[];
  bool _isRefuseFormsLoading = false;
  int? _syncingRefuseDraftId;

  int _surveySyncCount = 0;
  int _refuseSyncCount = 0;

  final Battery _battery = Battery();
  int _batteryLevel = 0;

  @override
  void initState() {
    super.initState();
    _initBattery();
    _initData();
  }

  void _initData() async {
    await _loadSyncCounts();
    await _loadSurveyForms();
    await _loadRefuseForms();
  }

  Future<void> _loadSyncCounts() async {
    final sCount = await getSurveySyncCount();
    final rCount = await getRefuseSyncCount();
    if (mounted) {
      setState(() {
        _surveySyncCount = sCount;
        _refuseSyncCount = rCount;
      });
    }
  }

  void _initBattery() async {
    _batteryLevel = await _battery.batteryLevel;

    _battery.onBatteryStateChanged.listen((BatteryState state) async {
      final level = await _battery.batteryLevel;
      if (!mounted) return;
      setState(() {
        _batteryLevel = level;
      });
    });

    if (mounted) {
      setState(() {});
    }
  }

  /// Survey -------------------------------------------------------------------
  Future<void> _loadSurveyForms() async {
    if (!mounted) return;
    setState(() => _isSurveyFormsLoading = true);

    try {
      final database = await AppDatabaseProvider.getInstance();
      final forms = await database.surveyFormDao.findAllForms();
      if (!mounted) return;
      setState(() => _surveyForms = forms);
    } catch (e, stackTrace) {
      printDebug('Failed to load SurveyForm records: $e\n$stackTrace');
      if (!mounted) return;
      setState(() => _surveyForms = <SurveyForm>[]);
    } finally {
      if (!mounted) return;
      setState(() => _isSurveyFormsLoading = false);
    }
  }

  Future<void> _confirmDeleteSurveyForm(SurveyForm form) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Survey Draft'),
          content: const Text('Do you want to delete this saved survey draft?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('NO'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('YES'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;
    await _deleteSurveyForm(form);
  }

  Future<void> _deleteSurveyForm(SurveyForm form) async {
    try {
      final database = await AppDatabaseProvider.getInstance();
      await database.database.delete(
        'survey_form',
        where: 'id = ?',
        whereArgs: [form.id],
      );

      if (!mounted) return;
      showSnackBarNormal(context, message: 'Survey draft deleted.');
      await _loadSurveyForms();
    } catch (e, stackTrace) {
      printDebug('Failed to delete SurveyForm #${form.id}: $e\n$stackTrace');
      if (!mounted) return;
      showSnackBarError(context, message: 'Failed to delete survey draft.');
    }
  }

  Future<void> _syncSurveyDraft(SurveyForm form) async {
    try {
      final decoded = jsonDecode(form.formJson);
      if (decoded is! Map) {
        showSnackBarError(context, message: 'Unable to sync survey draft.');
        return;
      }

      final payload = Map<String, dynamic>.from(decoded);
      if (payload.isEmpty) {
        showSnackBarError(
          context,
          message: 'Survey draft has no data to sync.',
        );
        return;
      }

      setState(() => _syncingSurveyDraftId = form.id);
      final loadingCubit = context.read<LoadingCubit>();
      _postBloc.add(
        PostSurveyEvent(
          formData: payload,
          localDraftId: form.id,
          onProgress: (double progress) {
            if (!mounted) return;
            loadingCubit.emitSubmissionProgress(progress);
          },
        ),
      );
    } catch (e, stackTrace) {
      printDebug(
        'Failed to parse SurveyForm #${form.id} for sync: $e\n$stackTrace',
      );
      showSnackBarError(context, message: 'Unable to sync survey draft.');
    }
  }

  Future<void> _handleSurveyDraftSyncSuccess(String message) async {
    final syncingId = _syncingSurveyDraftId;
    _syncingSurveyDraftId = null;

    if (syncingId != null) {
      try {
        final database = await AppDatabaseProvider.getInstance();
        await database.database.delete(
          'survey_form',
          where: 'id = ?',
          whereArgs: [syncingId],
        );
      } catch (e, stackTrace) {
        printDebug(
          'Failed to delete synced SurveyForm #$syncingId: $e\n$stackTrace',
        );
      }
    }

    if (!mounted) return;
    await _loadSyncCounts();
    showSnackBarNormal(
      context,
      message: message.trim().isEmpty
          ? 'Survey draft synced successfully.'
          : message,
    );
    await _loadSurveyForms();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openSurveyDraft(SurveyForm form) async {
    try {
      final decoded = jsonDecode(form.formJson);
      if (decoded is! Map) {
        showSnackBarError(context, message: 'Unable to open survey draft.');
        return;
      }

      final initialAnswers = Map<String, dynamic>.from(decoded);

      await routes.pushNav(
        context,
        widget: HealthFormView(
          initialAnswers: initialAnswers,
          initialDraftId: form.id,
        ),
      );

      if (!mounted) return;
      await _loadSurveyForms();
    } catch (e, stackTrace) {
      printDebug('Failed to open SurveyForm #${form.id}: $e\n$stackTrace');
      if (!mounted) return;
      showSnackBarError(context, message: 'Unable to open survey draft.');
    }
  }

  /// End Survey ---------------------------------------------------------------

  /// Refuse -------------------------------------------------------------------
  Future<void> _loadRefuseForms() async {
    if (!mounted) return;
    setState(() => _isRefuseFormsLoading = true);

    try {
      final database = await AppDatabaseProvider.getInstance();
      final forms = await database.refuseSurveyDao.findAllForms();
      if (!mounted) return;
      setState(() => _refuseForms = forms);
    } catch (e, stackTrace) {
      printDebug('Failed to load RefuseSurvey records: $e\n$stackTrace');
      if (!mounted) return;
      setState(() => _refuseForms = <RefuseSurvey>[]);
    } finally {
      if (!mounted) return;
      setState(() => _isRefuseFormsLoading = false);
    }
  }

  Future<void> _confirmDeleteRefuseForm(RefuseSurvey form) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Unable to Interview Draft'),
          content: const Text('Do you want to delete this saved draft?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('NO'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('YES'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;
    await _deleteRefuseForm(form);
  }

  Future<void> _deleteRefuseForm(RefuseSurvey form) async {
    try {
      final database = await AppDatabaseProvider.getInstance();
      await database.database.delete(
        'refuse_survey',
        where: 'id = ?',
        whereArgs: [form.id],
      );

      if (!mounted) return;
      showSnackBarNormal(
        context,
        message: 'Unable to Interview draft deleted.',
      );
      await _loadRefuseForms();
    } catch (e, stackTrace) {
      printDebug('Failed to delete RefuseSurvey #${form.id}: $e\n$stackTrace');
      if (!mounted) return;
      showSnackBarError(
        context,
        message: 'Failed to delete Unable to Interview draft.',
      );
    }
  }

  Future<void> _syncRefuseDraft(RefuseSurvey form) async {
    try {
      final decoded = jsonDecode(form.formJson);
      if (decoded is! Map) {
        showSnackBarError(context, message: 'Unable to sync draft.');
        return;
      }

      final payload = Map<String, dynamic>.from(decoded);
      if (payload.isEmpty) {
        showSnackBarError(
          context,
          message: 'Unable to Interview draft has no data to sync.',
        );
        return;
      }

      setState(() => _syncingRefuseDraftId = form.id);
      final loadingCubit = context.read<LoadingCubit>();
      _postBloc.add(
        PostSubmitRefuseSurveyEvent(
          formData: payload,
          localDraftId: form.id,
          onProgress: (double progress) {
            if (!mounted) return;
            loadingCubit.emitSubmissionProgress(progress);
          },
        ),
      );
    } catch (e, stackTrace) {
      printDebug(
        'Failed to parse RefuseSurvey #${form.id} for sync: $e\n$stackTrace',
      );
      showSnackBarError(context, message: 'Unable to sync draft.');
    }
  }

  Future<void> _handleRefuseDraftSyncSuccess(String message) async {
    final syncingId = _syncingRefuseDraftId;
    _syncingRefuseDraftId = null;

    if (syncingId != null) {
      try {
        final database = await AppDatabaseProvider.getInstance();
        await database.database.delete(
          'refuse_survey',
          where: 'id = ?',
          whereArgs: [syncingId],
        );
      } catch (e, stackTrace) {
        printDebug(
          'Failed to delete synced RefuseSurvey #$syncingId: $e\n$stackTrace',
        );
      }
    }

    if (!mounted) return;
    await _loadSyncCounts();
    showSnackBarNormal(
      context,
      message: message.trim().isEmpty
          ? 'Data draft synced successfully.'
          : message,
    );
    await _loadRefuseForms();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _viewRefuseDraft(RefuseSurvey form) async {
    try {
      final decoded = jsonDecode(form.formJson);
      if (decoded is! Map) {
        showSnackBarError(context, message: 'Unable to open draft.');
        return;
      }

      final initialAnswers = Map<String, dynamic>.from(decoded);

      await routes.pushNav(
        context,
        widget: RefuseSurveyView(
          initialAnswers: initialAnswers,
          initialDraftId: form.id,
        ),
      );

      if (!mounted) return;
      await _loadRefuseForms();
    } catch (e, stackTrace) {
      printDebug('Failed to open RefuseSurvey #${form.id}: $e\n$stackTrace');
      if (!mounted) return;
      showSnackBarError(context, message: 'Unable to open draft.');
    }
  }

  /// End Refuse ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
      },
      child: BlocConsumer<PostBloc, PostState>(
        bloc: _postBloc,
        listener: (context, state) {
          if (state is FetchLoadingState || state is PostLoadingState) {
            context.read<LoadingCubit>().emitSetValue(true);
          } else if (state is PostInternetErrorState) {
            showSnackBarError(context, message: Common.noInternet);
            context.read<LoadingCubit>().emitSetValue(false);
          } else if (state is PostSeverErrorState) {
            context.read<LoadingCubit>().emitSetValue(false);
            _syncingSurveyDraftId = null;
            _syncingRefuseDraftId = null;
            showSnackBarError(context, message: 'Server error.');
            if (mounted) {
              setState(() {});
            }
          } else if (state is PostSurveySuccessState) {
            context.read<LoadingCubit>().emitSetValue(false);
            final successMessage = 'Survey sync successfully.';
            _handleSurveyDraftSyncSuccess(successMessage);
          } else if (state is PostSurveyErrorState) {
            context.read<LoadingCubit>().emitSetValue(false);
            _syncingSurveyDraftId = null;
            showSnackBarError(context, message: 'Failed to sync survey draft.');
            if (mounted) {
              setState(() {});
            }
          } else if (state is PostNoConnectionSurveyState) {
            context.read<LoadingCubit>().emitSetValue(false);
            _syncingSurveyDraftId = null;
            showSnackBarError(context, message: Common.noInternet);
            if (mounted) {
              setState(() {});
            }
          } else if (state is PostSubmitRefuseSuccessState &&
              _syncingRefuseDraftId != null) {
            context.read<LoadingCubit>().emitSetValue(false);
            final successMessage = 'Sync successfully.';
            _handleRefuseDraftSyncSuccess(successMessage);
          } else if (state is PostSubmitRefuseErrorState &&
              _syncingRefuseDraftId != null) {
            context.read<LoadingCubit>().emitSetValue(false);
            _syncingRefuseDraftId = null;
            showSnackBarError(
              context,
              message: 'Failed to sync Unable to Interview draft.',
            );
            if (mounted) {
              setState(() {});
            }
          } else if (state is PostNoConnectionSubmitRefuseState &&
              _syncingRefuseDraftId != null) {
            context.read<LoadingCubit>().emitSetValue(false);
            _syncingRefuseDraftId = null;
            showSnackBarError(context, message: Common.noInternet);
            if (mounted) {
              setState(() {});
            }
          }
        },
        builder: (context, state) {
          String username =
              context.read<UserCredentialCubit>().state?.username ?? '';
          return Scaffold(
            backgroundColor: Colors.white,
            extendBody: true,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashHeaderWidget(
                      title: username,
                      batteryLevel: '$_batteryLevel%',
                      margin: EdgeInsets.only(top: 10),
                      onTap: _showLogoutDialog,
                      onTapSettings: () {
                        routes.pushNav(context, widget: SettingsView());
                      },
                    ),
                    const Gap(5),
                    Image.asset(
                      Assets.transparentLogo,
                      width: width(context) * .23,
                      height: height(context) * .025,
                      fit: BoxFit.fill,
                    ),
                    const Gap(14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CustomText(
                            title: "Today's Sync Activity",
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            textColor: premiumTextPrimary,
                          ),
                          const Gap(10),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: primaryColor.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      CustomText(
                                        title: 'Survey',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        textColor: Colors.grey.shade800,
                                      ),
                                      const Gap(4),
                                      CustomText(
                                        title: '$_surveySyncCount',
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        textColor: primaryColor,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Gap(12),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: primaryColor.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      CustomText(
                                        title: 'Unable to Interview',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        textColor: Colors.grey.shade800,
                                      ),
                                      const Gap(4),
                                      CustomText(
                                        title: '$_refuseSyncCount',
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        textColor: primaryColor,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    /// All Sync
                    CustomText(
                      title: 'Synced Data',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      margin: const EdgeInsets.only(top: 20),
                    ),
                    CustomButton(
                      title: 'View Synced Surveys',
                      buttonWidth: double.infinity,
                      margin: const EdgeInsets.only(top: 5),
                      onTap: () {
                        final credId = context.read<UserCredentialCubit>()
                            .state?.id?.toString() ?? '';

                        routes.pushNav(
                          context,
                          widget: HealthSyncView(
                            credentialId: credId,
                          ),
                        );
                      },
                    ),
                    CustomButton(
                      title: 'View Synced – Unable to Interview',
                      buttonWidth: double.infinity,
                      margin: const EdgeInsets.only(top: 10),
                      onTap: () {
                        final credId = context.read<UserCredentialCubit>()
                            .state?.id?.toString() ?? '';

                        routes.pushNav(
                          context,
                          widget: RefuseSyncView(
                            credentialId: credId,
                          ),
                        );
                      },
                    ),

                    /// Quick Actions
                    CustomText(
                      title: 'Quick Actions',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      margin: const EdgeInsets.only(top: 20),
                    ),
                    DashQuickActions(
                      margin: EdgeInsets.only(top: 10),
                      onTapSurvey: () async {
                        final result = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => const HealthSurveyView(),
                          ),
                        );
                        if (!mounted ||
                            !shouldRefreshDashboardAfterHealthSurvey(result)) {
                          return;
                        }
                        await _loadSurveyForms();
                      },
                      onTapRefuse: () async {
                        final result = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => const RefuseSurveyView(),
                          ),
                        );
                        if (!mounted ||
                            !shouldRefreshDashboardAfterRefuseSurvey(result)) {
                          return;
                        }
                        await _loadRefuseForms();
                      },
                    ),
                    const Gap(18),
                    DashSurveyDraftSection(
                      surveyForms: _surveyForms,
                      isSurveyFormsLoading: _isSurveyFormsLoading,
                      syncingSurveyDraftId: _syncingSurveyDraftId,
                      onLoadSurveyForms: _loadSurveyForms,
                      onSyncSurveyDraft: _syncSurveyDraft,
                      onOpenSurveyDraft: _openSurveyDraft,
                      onConfirmDeleteSurveyForm: _confirmDeleteSurveyForm,
                    ),
                    const Gap(14),
                    DashRefuseDraftSection(
                      refuseForms: _refuseForms,
                      isRefuseFormsLoading: _isRefuseFormsLoading,
                      syncingRefuseDraftId: _syncingRefuseDraftId,
                      onLoadRefuseForms: _loadRefuseForms,
                      onSyncRefuseDraft: _syncRefuseDraft,
                      onViewRefuseDraft: _viewRefuseDraft,
                      onConfirmDeleteRefuseForm: _confirmDeleteRefuseForm,
                    ),
                    const Gap(24),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await prefs.saveDataEncrypted('logged_user_name', '');
                context.read<UserCredentialCubit>().emitSetValue(
                  UserCredential(),
                );
                context.read<UserProfileNameCubit>().emitSetValue('');
                routes.pushAndRemoveUntilNav(
                  context,
                  widget: const LoginPinView(),
                );
              },
              child: const Text('LOGOUT'),
            ),
          ],
        );
      },
    );
  }
}
