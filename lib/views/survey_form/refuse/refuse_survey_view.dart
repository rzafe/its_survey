import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../bloc/common/_common.dart';
import '../../../bloc/location/location_cubit.dart';
import '../../../bloc/post_bloc/post_bloc.dart';
import '../../../data/database/app_database_instance.dart';
import '../../../data/database/entities/refuse_survey_entity.dart';
import '../../../utilities/_utils.dart';
import '../../dashboard/_dashboard.dart';
import '../../widgets/_widget.dart';
import '../../widgets/appbar/_appbar.dart';
import '../_survey.dart';
import '../health/components/_components.dart';
import '../helper/_helper.dart';

enum _RefuseExitAction { cancel, leave, saveDraft }

int? refuseSubmittedDraftIdForCleanup({
  required int? activeDraftId,
  required int? initialDraftId,
}) {
  return activeDraftId ?? initialDraftId;
}

class RefuseSurveyView extends StatefulWidget {
  const RefuseSurveyView({
    super.key,
    this.initialAnswers,
    this.initialDraftId,
  });

  final Map<String, dynamic>? initialAnswers;
  final int? initialDraftId;

  @override
  State<RefuseSurveyView> createState() => _RefuseSurveyViewState();
}

class _RefuseSurveyViewState extends State<RefuseSurveyView> {
  final PostBloc _postBloc = PostBloc();
  static const Set<String> _autosaveIgnoredKeys = <String>{
    'latitude',
    'longitude',
    'credential_id',
    'user_name',
    'device_id',
    'device_name',
    'created_at',
    'region',
    'province',
    'municipality',
  };

  Position? _currentPosition;
  int? _activeDraftId;
  double? _initialLatitude;
  double? _initialLongitude;
  bool _canPop = false;

  File? _captureHouse;

  String? _currentSurveyStatus;
  final _surveyStatusOthersController = TextEditingController();
  final _remarksController = TextEditingController();
  String? _currentSelectedBarangay;
  final _houseUnitBlockLotNoController = TextEditingController();
  final _streetNameController = TextEditingController();
  final _subdivisionVillageController = TextEditingController();
  final _purokSitioController = TextEditingController();
  late final DraftAutosaveController<RefuseSurvey> _draftAutosaveController;

  List<TextEditingController> get _allControllers => <TextEditingController>[
    _surveyStatusOthersController,
    _remarksController,
    _houseUnitBlockLotNoController,
    _streetNameController,
    _subdivisionVillageController,
    _purokSitioController,
  ];

  bool get _showSurveyStatusOthersField => _currentSurveyStatus == 'Others';

  @override
  void initState() {
    super.initState();
    _activeDraftId = widget.initialDraftId;

    final initialAnswers = widget.initialAnswers;
    if (initialAnswers != null && initialAnswers.isNotEmpty) {
      _applyInitialAnswers(initialAnswers);
    }
    _draftAutosaveController = DraftAutosaveController<RefuseSurvey>(
      initialDraftId: widget.initialDraftId,
      initialComparablePayload: widget.initialAnswers,
      ignoredComparableKeys: _autosaveIgnoredKeys,
      buildComparablePayload: _buildComparableRefuseFormData,
      buildPersistedPayload: _buildAutosavePersistedRefuseFormData,
      findExisting: (int draftId) async {
        final database = await AppDatabaseProvider.getInstance();
        return database.refuseSurveyDao.findFormById(draftId);
      },
      insertDraft: (RefuseSurvey draft) async {
        final database = await AppDatabaseProvider.getInstance();
        await database.refuseSurveyDao.insertForm(draft);
      },
      updateDraft: (RefuseSurvey draft) async {
        final database = await AppDatabaseProvider.getInstance();
        await database.refuseSurveyDao.updateForm(draft);
      },
      createDraft:
          ({
            required int draftId,
            required String createdAtIso,
            required String formJson,
          }) => RefuseSurvey(
            id: draftId,
            formJson: formJson,
            createdAt: createdAtIso,
          ),
      onError: (Object error, StackTrace stackTrace) {
        printDebug(
          'Failed to autosave refuse draft locally: $error\n$stackTrace',
        );
      },
      onDraftSaved: (int draftId) {
        _activeDraftId = draftId;
      },
    );
    for (final controller in _allControllers) {
      controller.addListener(_scheduleAutosave);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        context.read<BarangayListCubit>().loadBarangays('MARILAO');

        _getCurrentPosition(context);
      } catch (e) {
        debugPrint(e.toString());
      }
    });
  }

  Future<void> _getCurrentPosition(BuildContext context) async {
    context.read<LoadingCubit>().emitSetValue(false);

    final hasPermission = await handleLocationPermission(context);
    if (!hasPermission) return;

    try {
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
      });
    } catch (e, stackTrace) {
      debugPrint('Error getting current position: ${e.toString()}');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  void setState(VoidCallback fn) {
    if (!mounted) return;
    super.setState(fn);
    _scheduleAutosave();
  }

  @override
  void dispose() {
    _draftAutosaveController.dispose();
    for (final controller in _allControllers) {
      controller.removeListener(_scheduleAutosave);
      controller.dispose();
    }
    super.dispose();
  }

  void _scheduleAutosave() {
    _draftAutosaveController.schedule();
  }

  File? _fileFromPath(dynamic rawPath) {
    final path = (rawPath ?? '').toString().trim();
    if (path.isEmpty) return null;
    return File(path);
  }

  String _asString(dynamic raw) {
    return (raw ?? '').toString().trim();
  }

  String? _asNullableString(dynamic raw) {
    final value = _asString(raw);
    return value.isEmpty ? null : value;
  }

  String _firstNonEmptyText(Iterable<String?> values) {
    for (final value in values) {
      final normalized = (value ?? '').trim();
      if (normalized.isNotEmpty) return normalized;
    }
    return '';
  }

  double? _asDouble(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(_asString(raw));
  }

  void _applyInitialAnswers(Map<String, dynamic> initialAnswers) {
    _initialLatitude = _asDouble(initialAnswers['latitude']);
    _initialLongitude = _asDouble(initialAnswers['longitude']);
    _captureHouse = _fileFromPath(initialAnswers['capture_house']);
    _remarksController.text = _asString(initialAnswers['remarks']);
    _currentSelectedBarangay = _asNullableString(initialAnswers['barangay']);
    _houseUnitBlockLotNoController.text = _asString(
      initialAnswers['house_unit_block_lot_no'],
    );
    _streetNameController.text = _asString(initialAnswers['street_name']);
    _subdivisionVillageController.text = _asString(
      initialAnswers['subdivision_village'],
    );
    _purokSitioController.text = _asString(initialAnswers['purok_sitio']);
    _currentSurveyStatus = _asNullableString(initialAnswers['survey_status']);
    _surveyStatusOthersController.text = _asString(
      initialAnswers['survey_status_others'],
    );
  }

  Future<void> _deleteInitialDraftIfNeeded() async {
    final draftId = refuseSubmittedDraftIdForCleanup(
      activeDraftId: _activeDraftId,
      initialDraftId: widget.initialDraftId,
    );
    if (draftId == null) return;

    try {
      final database = await AppDatabaseProvider.getInstance();
      await database.database.delete(
        'refuse_survey',
        where: 'id = ?',
        whereArgs: [draftId],
      );
      _activeDraftId = null;
      _draftAutosaveController.clearTrackedDraft();
    } catch (e, stackTrace) {
      printDebug('Failed to delete submitted refuse draft: $e\n$stackTrace');
    }
  }

  Future<void> _handleSubmitSuccess(String successMessage) async {
    await _deleteInitialDraftIfNeeded();
    if (!mounted) return;

    routes.pushAndRemoveUntilNav(
      context,
      widget: SuccessSurveyView(message: successMessage),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _canPop,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
        await _handleExitRequest();
      },
      child: BlocListener<PostBloc, PostState>(
        bloc: _postBloc,
        listener: (context, state) {
          final loadingCubit = context.read<LoadingCubit>();

          if (state is PostLoadingState) {
            loadingCubit.emitSetValue(true);
            return;
          }

          // Any non-loading state should dismiss the global loading overlay.
          loadingCubit.emitSetValue(false);

          if (state is PostNoConnectionSubmitRefuseState) {
            // showSnackBarError(context, message: Common.noInternet);
            routes.pushAndRemoveUntilNav(
              context,
              widget: SuccessSurveyView(
                message:
                    'OFFLINE MODE: Survey data stored on your device. \nPlease sync when you\'re back online.',
              ),
            );
          } else if (state is PostSeverErrorState) {
            showSnackBarError(context, message: "Server error.");
          } else if (state is PostSubmitRefuseErrorState) {
            final errorMessage = "Failed to submit form!";
            showSnackBarError(context, message: errorMessage);
          } else if (state is PostSubmitRefuseSuccessState) {
            final successMessage = "Unable to Interview recorded successfully.";
            _handleSubmitSuccess(successMessage);
          }
        },
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Scaffold(
            backgroundColor: premiumSurface,
            appBar: appBarWidget(
              context,
              onTap: _handleExitRequest,
              title: 'Unable to Interview',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              textColor: premiumTextPrimary,
              iconColor: premiumTextPrimary,
              backgroundColor: Colors.white,
            ),
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SurveySectionCard(
                              margin: EdgeInsets.only(top: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CustomText(
                                    title: 'CATEGORY',
                                    fontSize: 15,
                                    textColor: Colors.black,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  const Gap(10),
                                  DynamicRadioGroup(
                                    title: 'Type of Survey Status',
                                    options: healthRefuseStatusOptions,
                                    initialValue: _currentSurveyStatus,
                                    backgroundColor: Colors.grey.shade50,
                                    borderColor: Colors.grey.shade300,
                                    onChanged: (value) {
                                      setState(() {
                                        _currentSurveyStatus = value;
                                        if (value != 'Others') {
                                          _surveyStatusOthersController.clear();
                                        }
                                      });
                                    },
                                    bottomWidget: _showSurveyStatusOthersField
                                        ? CustomTextField(
                                            controller:
                                                _surveyStatusOthersController,
                                            hintText: 'Please specify',
                                            formLabel: 'Survey Status Others',
                                            margin: EdgeInsets.only(top: 10),
                                          )
                                        : null,
                                  ),
                                ],
                              ),
                            ),

                            SurveySectionCard(
                              margin: EdgeInsets.only(top: 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Center(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        CustomText(
                                          title: 'ATTACHMENT',
                                          fontSize: 15,
                                          textColor: Colors.black,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        const Gap(10),
                                        AttachImageWidget(
                                          title: 'CAPTURE HOUSE',
                                          iconData: Icons.perm_identity,
                                          file: _captureHouse,
                                          onTap: () async {
                                            final ImagePicker picker =
                                                ImagePicker();
                                            final XFile? photo = await picker
                                                .pickImage(
                                                  source: ImageSource.camera,
                                                );

                                            if (photo != null) {
                                              setState(() {
                                                _captureHouse = File(
                                                  photo.path,
                                                ); // Convert String path to File
                                              });
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            SurveySectionCard(
                              margin: EdgeInsets.only(top: 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CustomText(
                                    title: 'REMARKS',
                                    fontSize: 15,
                                    textColor: Colors.black,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  CustomTextField(
                                    controller: _remarksController,
                                    hintText: 'Remarks',
                                    formLabel: 'Remarks',
                                    margin: EdgeInsets.only(top: 10),
                                    maxLines: 3,
                                  ),
                                ],
                              ),
                            ),

                            SurveySectionCard(
                              margin: EdgeInsets.only(top: 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CustomText(
                                    title: 'ADDRESS',
                                    fontSize: 15,
                                    textColor: Colors.black,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  BlocBuilder<
                                    BarangayListCubit,
                                    BarangayListState
                                  >(
                                    builder: (context, state) {
                                      final hasItems = state.hasItems;
                                      final isLoading =
                                          state.status ==
                                              BarangayLoadStatus.initial ||
                                          state.status ==
                                              BarangayLoadStatus.loading;
                                      final isError =
                                          state.status ==
                                          BarangayLoadStatus.failure;
                                      final hint = hasItems
                                          ? 'Select Barangay'
                                          : (isLoading
                                                ? 'Loading barangays...'
                                                : (isError
                                                      ? 'Failed to load barangays'
                                                      : 'No barangay data available'));

                                      return FormDefaultPicker(
                                        formLabel: 'Barangay',
                                        item: hasItems
                                            ? state.items
                                            : const <String>[],
                                        value: hasItems
                                            ? _currentSelectedBarangay
                                            : null,
                                        hint: hint,
                                        isHideDropdownSearchData: true,
                                        isEnabled: hasItems,
                                        buttonStylePadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 3,
                                            ),
                                        margin: EdgeInsets.only(top: 10),
                                        onChanged: hasItems
                                            ? (value) {
                                                setState(
                                                  () =>
                                                      _currentSelectedBarangay =
                                                          value,
                                                );
                                              }
                                            : null,
                                      );
                                    },
                                  ),
                                  CustomTextField(
                                    controller: _houseUnitBlockLotNoController,
                                    hintText: 'House / Unit / Block / Lot No.',
                                    formLabel: 'House / Unit / Block / Lot No.',
                                    margin: EdgeInsets.only(top: 10),
                                  ),
                                  CustomTextField(
                                    controller: _streetNameController,
                                    hintText: 'Street Name',
                                    formLabel: 'Street Name',
                                    margin: EdgeInsets.only(top: 10),
                                  ),
                                  CustomTextField(
                                    controller: _subdivisionVillageController,
                                    hintText: 'Subdivision / Village',
                                    formLabel:
                                        'Subdivision / Village (Optional)',
                                    margin: EdgeInsets.only(top: 10),
                                  ),
                                  CustomTextField(
                                    controller: _purokSitioController,
                                    hintText: 'Purok / Sitio',
                                    formLabel: 'Purok / Sitio (Optional)',
                                    margin: EdgeInsets.only(top: 10),
                                  ),
                                ],
                              ),
                            ),

                            Gap(20),

                            Row(
                              children: [
                                Expanded(
                                  child: CustomButton(
                                    title: widget.initialDraftId != null
                                        ? 'Update Draft'
                                        : 'Save Draft',
                                    borderRadius: 10,
                                    fontSize: 16,
                                    textColor: Colors.white,
                                    buttonColor: Colors.grey,
                                    fontWeight: FontWeight.w600,
                                    paddingButton: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    onTap: _saveDraftLocally,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: CustomButton(
                                    title: 'Submit',
                                    borderRadius: 10,
                                    fontSize: 16,
                                    textColor: Colors.white,
                                    buttonColor: primaryColor,
                                    fontWeight: FontWeight.w600,
                                    paddingButton: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    onTap: () {
                                      _submit();
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Gap(20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<Map<String, String>> _resolveDeviceMetadata() async {
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        return {
          'device_id': _firstNonEmptyText([
            android.id,
            android.name,
            android.fingerprint,
            '${android.brand}_${android.model}',
          ]),
          'device_name': _firstNonEmptyText([
            '${android.brand} ${android.model}',
            android.model,
            android.device,
            android.name,
          ]),
        };
      }

      if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        return {
          'device_id': _firstNonEmptyText([
            ios.identifierForVendor,
            ios.utsname.machine,
          ]),
          'device_name': _firstNonEmptyText([
            ios.name,
            ios.model,
            ios.utsname.machine,
          ]),
        };
      }
    } catch (e) {
      printDebug(
        'Failed to resolve refuse survey device metadata: $e',
        title: 'RefuseSurveyView',
      );
    }

    return const {'device_id': '', 'device_name': ''};
  }

  Future<Map<String, dynamic>> _buildRefuseFormData(String nowIso) async {
    final String credentialUserName =
        context.read<UserCredentialCubit>().state?.username ?? '';
    final String credentialId =
        context.read<UserCredentialCubit>().state?.id.toString() ?? '';
    final Map<String, String> deviceMetadata = await _resolveDeviceMetadata();

    return {
      "survey_status": _currentSurveyStatus,
      "survey_status_others": _showSurveyStatusOthersField
          ? _surveyStatusOthersController.text.trim()
          : '',
      "latitude": _currentPosition?.latitude ?? _initialLatitude,
      "longitude": _currentPosition?.longitude ?? _initialLongitude,
      "capture_house": _captureHouse?.path,
      "remarks": _remarksController.text.trim(),
      "region": defaultRegion,
      "province": defaultProvince,
      "municipality": defaultCity,
      "barangay": (_currentSelectedBarangay ?? '').trim(),
      "house_unit_block_lot_no": _houseUnitBlockLotNoController.text.trim(),
      "street_name": _streetNameController.text.trim(),
      "subdivision_village": _subdivisionVillageController.text.trim(),
      "purok_sitio": _purokSitioController.text.trim(),
      "credential_id": credentialId,
      "user_name": credentialUserName,
      "device_id": (deviceMetadata['device_id'] ?? '').trim(),
      "device_name": (deviceMetadata['device_name'] ?? '').trim(),
      "created_at": nowIso,
    };
  }

  Map<String, dynamic> _buildComparableRefuseFormData() {
    return <String, dynamic>{
      "survey_status": _currentSurveyStatus,
      "survey_status_others": _showSurveyStatusOthersField
          ? _surveyStatusOthersController.text.trim()
          : '',
      "capture_house": _captureHouse?.path,
      "remarks": _remarksController.text.trim(),
      "region": defaultRegion,
      "province": defaultProvince,
      "municipality": defaultCity,
      "barangay": (_currentSelectedBarangay ?? '').trim(),
      "house_unit_block_lot_no": _houseUnitBlockLotNoController.text.trim(),
      "street_name": _streetNameController.text.trim(),
      "subdivision_village": _subdivisionVillageController.text.trim(),
      "purok_sitio": _purokSitioController.text.trim(),
      "latitude": _currentPosition?.latitude ?? _initialLatitude,
      "longitude": _currentPosition?.longitude ?? _initialLongitude,
      "created_at": _asString(widget.initialAnswers?['created_at']),
    };
  }

  Future<Map<String, dynamic>> _buildAutosavePersistedRefuseFormData() async {
    return _buildRefuseFormData(DateTime.now().toIso8601String());
  }

  Future<void> _saveDraftLocally() async {
    await _saveDraftLocallyInternal();
  }

  Future<bool> _saveDraftLocallyInternal({
    bool confirmBeforeSave = true,
    bool navigateToDashboard = true,
    bool showSavedMessage = true,
  }) async {
    FocusScope.of(context).unfocus();

    if (!_hasMeaningfulDraftDataForLocalSave()) {
      if (showSavedMessage && mounted) {
        showSnackBarNormal(
          context,
          message: 'No survey data has been entered yet.',
        );
      }
      return false;
    }

    final isUpdateMode =
        _activeDraftId != null || widget.initialDraftId != null;

    if (confirmBeforeSave) {
      final shouldSave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(isUpdateMode ? 'Update Draft' : 'Save Draft'),
            content: Text(
              isUpdateMode
                  ? 'Do you want to update changes to this draft?'
                  : 'Do you want to save changes to this draft?',
            ),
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

      if (shouldSave != true || !mounted) return false;
    }

    try {
      final database = await AppDatabaseProvider.getInstance();
      final dao = database.refuseSurveyDao;
      final nowIso = DateTime.now().toIso8601String();
      final formData = await _buildRefuseFormData(nowIso);
      printDebug(formData, title: 'Refuse Save');
      final draftId =
          _activeDraftId ??
          widget.initialDraftId ??
          DateTime.now().millisecondsSinceEpoch;
      final existing = await dao.findFormById(draftId);

      final localDraft = RefuseSurvey(
        id: draftId,
        formJson: jsonEncode(formData),
        createdAt: nowIso,
      );

      if (existing == null) {
        await dao.insertForm(localDraft);
      } else {
        await dao.updateForm(localDraft);
      }

      _activeDraftId = draftId;
      _draftAutosaveController.markCurrentStateAsSaved();

      if (!mounted) return true;
      if (showSavedMessage) {
        showSnackBarNormal(
          context,
          message: existing != null || isUpdateMode
              ? 'Updated locally.'
              : 'Saved locally.',
        );
      }
      if (navigateToDashboard) {
        routes.pushAndRemoveUntilNav(context, widget: const DashboardView());
      }
      return true;
    } catch (e, stackTrace) {
      printDebug('Failed to save refuse draft locally: $e\n$stackTrace');
      if (!mounted) return false;
      showSnackBarError(context, message: 'Failed to save draft locally.');
      return false;
    }
  }

  bool _hasMeaningfulDraftDataForLocalSave() {
    return canPersistDraftPayload(
      _buildComparableRefuseFormData(),
      ignoredKeys: _autosaveIgnoredKeys,
    );
  }

  bool _hasDraftDataForExit() {
    return _hasMeaningfulDraftDataForLocalSave();
  }

  Future<_RefuseExitAction?> _showExitDialog() {
    final hasDraftData = _hasDraftDataForExit();
    final isUpdateMode =
        _activeDraftId != null || widget.initialDraftId != null;

    return showDialog<_RefuseExitAction>(
      context: context,
      builder: (dialogContext) {
        if (!hasDraftData) {
          return AlertDialog(
            title: const Text('Go Back'),
            content: const Text(
              'No survey data has been entered yet. Do you want to go back?',
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(_RefuseExitAction.cancel),
                child: const Text('NO'),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(_RefuseExitAction.leave),
                child: const Text('YES'),
              ),
            ],
          );
        }

        return AlertDialog(
          title: Text(isUpdateMode ? 'Update Draft' : 'Save Draft'),
          content: Text(
            isUpdateMode
                ? 'This survey has data. Would you like to update the local draft before going back?'
                : 'This survey has data. Would you like to save a local draft before going back?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_RefuseExitAction.cancel),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_RefuseExitAction.leave),
              child: const Text('NO'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_RefuseExitAction.saveDraft),
              child: const Text('YES'),
            ),
          ],
        );
      },
    );
  }

  void _leaveView() {
    if (!mounted) return;
    setState(() => _canPop = true);
    Navigator.of(context).pop(true);
  }

  Future<void> _handleExitRequest() async {
    final action = await _showExitDialog();
    if (!mounted || action == null || action == _RefuseExitAction.cancel) {
      return;
    }

    if (action == _RefuseExitAction.leave) {
      _leaveView();
      return;
    }

    final didSave = await _saveDraftLocallyInternal(
      confirmBeforeSave: false,
      navigateToDashboard: false,
      showSavedMessage: false,
    );
    if (didSave && mounted) {
      _leaveView();
    }
  }

  bool _validateForSubmit() {
    if ((_currentSurveyStatus ?? '').trim().isEmpty) {
      showSnackBarError(
        context,
        message: 'Please select the type of survey status.',
      );
      return false;
    }

    if (_showSurveyStatusOthersField &&
        _surveyStatusOthersController.text.trim().isEmpty) {
      showSnackBarError(
        context,
        message: 'Please specify the other survey status.',
      );
      return false;
    }

    if (_captureHouse == null) {
      showSnackBarError(
        context,
        message: 'Please capture the house picture.',
      );
      return false;
    }

    if (_remarksController.text.trim().isEmpty) {
      showSnackBarError(context, message: 'Please enter remarks.');
      return false;
    }

    if ((_currentSelectedBarangay ?? '').trim().isEmpty) {
      showSnackBarError(context, message: 'Please select the barangay.');
      return false;
    }

    if (_houseUnitBlockLotNoController.text.trim().isEmpty) {
      showSnackBarError(
        context,
        message: 'Please enter the house / unit / block / lot no.',
      );
      return false;
    }

    if (_streetNameController.text.trim().isEmpty) {
      showSnackBarError(context, message: 'Please enter the street name.');
      return false;
    }

    return true;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validateForSubmit()) return;

    final nowIso = DateTime.now().toIso8601String();

    final Map<String, dynamic> formData = await _buildRefuseFormData(nowIso);
    if (!mounted) return;

    final String userName = (formData['user_name'] ?? '').toString().trim();
    final String deviceId = (formData['device_id'] ?? '').toString().trim();
    final String deviceName = (formData['device_name'] ?? '').toString().trim();

    if (userName.isEmpty) {
      showSnackBarError(
        context,
        message:
            'Missing logged-in device user. Please re-login using your PIN.',
      );
      return;
    }

    if (deviceId.isEmpty) {
      showSnackBarError(
        context,
        message:
            'Unable to read device ID. Please restart the app and try again.',
      );
      return;
    }

    if (deviceName.isEmpty) {
      showSnackBarError(
        context,
        message:
            'Unable to read device name. Please restart the app and try again.',
      );
      return;
    }

    final shouldSubmit = await _confirmSubmit();
    if (!shouldSubmit || !mounted) return;

    printDebug(formData, title: 'Refuse FormData');

    final loadingCubit = context.read<LoadingCubit>();
    _postBloc.add(
      PostSubmitRefuseSurveyEvent(
        formData: formData,
        localDraftId: _activeDraftId ?? widget.initialDraftId,
        onProgress: (double progress) {
          if (!mounted) return;
          loadingCubit.emitSubmissionProgress(progress);
        },
      ),
    );
  }

  Future<bool> _confirmSubmit() async {
    final shouldSubmit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Submit Form'),
          content: const Text(
            'Do you want to proceed with submitting this form?',
          ),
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

    return shouldSubmit == true;
  }
}
