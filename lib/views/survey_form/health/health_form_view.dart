import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart'
    show ImagePicker, ImageSource, XFile;
import 'package:signature/signature.dart';

import '../../../bloc/common/_common.dart';
import '../../../bloc/location/location_cubit.dart';
import '../../../bloc/post_bloc/post_bloc.dart';
import '../../../data/database/app_database_instance.dart';
import '../../../data/database/entities/survey_form_entity.dart';
import '../../../utilities/_utils.dart';
import '../../dashboard/_dashboard.dart';
import '../../widgets/_widget.dart';
import '../../widgets/appbar/_appbar.dart';
import '../_survey.dart';
import '../helper/_helper.dart';
import 'components/_components.dart';

enum _HealthExitAction { cancel, leave, saveDraft }

int? healthSubmittedDraftIdForCleanup({
  required int? activeDraftId,
  required int? initialDraftId,
}) {
  return activeDraftId ?? initialDraftId;
}

bool canSaveHealthExitDraft(
  Map<String, dynamic> payload, {
  Set<String> ignoredKeys = const <String>{},
  Set<String> requiredKeys = const <String>{'first_name', 'last_name'},
}) {
  return canPersistDraftPayload(payload, ignoredKeys: ignoredKeys) &&
      hasRequiredDraftFieldValues(payload, requiredKeys);
}

class HealthFormView extends StatefulWidget {
  const HealthFormView({
    super.key,
    this.initialAnswers,
    this.initialDraftId,
  });

  final Map<String, dynamic>? initialAnswers;
  final int? initialDraftId;

  @override
  State<HealthFormView> createState() => _HealthFormViewState();
}

class _HealthFormViewState extends State<HealthFormView> {
  final PostBloc _postBloc = PostBloc();
  static const Set<String> _autosaveIgnoredKeys = <String>{
    'latitude',
    'longitude',
    'credential_id',
    'user_name',
    'device_id',
    'device_name',
    'created_at',
    'last_updated',
    'privacy_policy_consent',
    'privacy_policy_consent_at',
  };
  static const Set<String> _autosaveRequiredKeys = <String>{
    'first_name',
    'last_name',
  };

  static const List<String> _stepTitles = <String>[
    'Pangunahing Impormasyon',
    'Tungkol sa Tirahan',
    'Tungkol sa Pinansyal at Kabuhayan',
    'Tungkol sa Pamilya',
    'Review ng Sagot',
  ];
  Position? _currentPosition;
  int? _activeDraftId;
  bool _canPop = false;

  final ScrollController _scrollController = ScrollController();

  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _middleNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _householdHeadNameController =
      TextEditingController();
  final TextEditingController _birthdateController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _contactNumberController =
      TextEditingController();
  final TextEditingController _purokSitioController = TextEditingController();
  final TextEditingController _completeAddressController =
      TextEditingController();
  final TextEditingController _religionOtherController =
      TextEditingController();
  String? _selectedValidGovId;
  final TextEditingController _validGovernmentIdOtherController =
      TextEditingController();
  final TextEditingController _governmentIdNumberController =
      TextEditingController();
  final TextEditingController _elementarySchoolController =
      TextEditingController();
  final TextEditingController _alsElementarySchoolController =
      TextEditingController();
  final TextEditingController _highSchoolController = TextEditingController();
  final TextEditingController _alsSecondarySchoolController =
      TextEditingController();
  final TextEditingController _collegeCourseController =
      TextEditingController();
  final TextEditingController _collegeSchoolController =
      TextEditingController();
  final TextEditingController _spouseNameController = TextEditingController();
  final TextEditingController _children0To3Controller = TextEditingController();
  final TextEditingController _children4To12Controller =
      TextEditingController();
  final TextEditingController _children13To17Controller =
      TextEditingController();
  final TextEditingController _children18UpController = TextEditingController();
  final TextEditingController _housingTenureOtherController =
      TextEditingController();
  final TextEditingController _numberOfRoomsController =
      TextEditingController();
  final TextEditingController _numberOfFireExtinguishersController =
      TextEditingController();
  final TextEditingController _waterSourceOtherController =
      TextEditingController();
  final TextEditingController _illnessOtherController = TextEditingController();
  final TextEditingController _needsOtherController = TextEditingController();
  final TextEditingController _positionController = TextEditingController();
  final TextEditingController _employerNameController = TextEditingController();
  final TextEditingController _employerAddressController =
      TextEditingController();
  final TextEditingController _skilledWorkerOtherController =
      TextEditingController();
  final TextEditingController _primarySectorOtherController =
      TextEditingController();
  final TextEditingController _sectorIdNumberController =
      TextEditingController();
  final TextEditingController _governmentAidOtherController =
      TextEditingController();
  final TextEditingController _organizationOtherController =
      TextEditingController();
  File? _captureSelfieWithIdFile;
  File? _captureIdFile;
  File? _captureHouseFile;
  List<Map<String, dynamic>> _familyMembers = <Map<String, dynamic>>[];

  int _currentStep = 0;

  String? _selectedGender;
  String? _selectedIsLgbtqia;
  String? _selectedBarangay;
  String? _selectedEthnicity;
  String? _selectedCivilStatus;
  String? _selectedReligion;
  String? _selectedHighestEducation;
  String? _selectedIsRegisteredVoter;
  String? _selectedWhereRegisteredVoter;
  final _whereOutsideMarilaoVoterController = TextEditingController();
  String? _selectedSchoolingStatus;

  String? _selectedYearsInMarilao;
  String? _selectedHousingTenure;
  String? _selectedHouseType;
  List<String> _selectedHazards = <String>[];
  String? _selectedOwnToilet;
  String? _selectedHouseMaterial;
  String? _selectedHaveElectricity;
  String? _selectedElectricityMeterType;
  String? _selectedHaveWaterSupply;
  String? _selectedWaterSource;
  String? _selectedHaveInternet;

  String? _selectedHouseholdHead;
  String? _selectedFamilyHead;
  String? _selectedHasSpouse;
  String? _selectedSpouseStatus;
  String? _selectedIsPregnant;
  String? _selectedHaveOfw;
  String? _selectedHaveSeriousIllness;
  List<String> _selectedIllnessTypes = <String>[];
  List<String> _selectedHouseholdNeeds = <String>[];

  String? _selectedEmploymentStatus;
  String? _selectedWorkStatus;
  String? _selectedWorkLocation;
  List<String> _selectedSkilledWorkerTypes = <String>[];
  String? _selectedPrimarySector;
  String? _selectedSectorRegistered;
  List<String> _selectedGovernmentAidTypes = <String>[];
  List<String> _selectedOrganizations = <String>[];
  String? _selectedMonthlyIncomeRange;

  File? _signatureFile;
  bool _isPrivacyPolicyAccepted = false;
  late final DraftAutosaveController<SurveyForm> _draftAutosaveController;

  List<TextEditingController> get _allControllers => <TextEditingController>[
    _remarksController,
    _firstNameController,
    _middleNameController,
    _lastNameController,
    _householdHeadNameController,
    _birthdateController,
    _ageController,
    _emailController,
    _contactNumberController,
    _purokSitioController,
    _completeAddressController,
    _religionOtherController,
    _validGovernmentIdOtherController,
    _governmentIdNumberController,
    _whereOutsideMarilaoVoterController,
    _elementarySchoolController,
    _alsElementarySchoolController,
    _highSchoolController,
    _alsSecondarySchoolController,
    _collegeCourseController,
    _collegeSchoolController,
    _spouseNameController,
    _children0To3Controller,
    _children4To12Controller,
    _children13To17Controller,
    _children18UpController,
    _housingTenureOtherController,
    _numberOfRoomsController,
    _numberOfFireExtinguishersController,
    _waterSourceOtherController,
    _illnessOtherController,
    _needsOtherController,
    _positionController,
    _employerNameController,
    _employerAddressController,
    _skilledWorkerOtherController,
    _primarySectorOtherController,
    _sectorIdNumberController,
    _governmentAidOtherController,
    _organizationOtherController,
  ];

  bool get _isLastStep => _currentStep == _stepTitles.length - 1;
  bool get _showSpouseFields => _selectedHasSpouse == 'Meron';
  bool get _showPregnancyQuestion => _selectedGender == 'FEMALE' ||
      _selectedGender == 'LGBTQIA+';
  int get _educationFieldLevel {
    switch (_selectedHighestEducation) {
      case 'ELEMENTARY LEVEL':
      case 'ELEMENTARY GRADUATE':
        return 1;
      case 'ALS ELEMENTARY LEVEL':
      case 'ALS ELEMENTARY PASSER':
        return 2;
      case 'HIGH SCHOOL LEVEL':
      case 'HIGH SCHOOL GRADUATE':
        return 3;
      case 'ALS SECONDARY LEVEL':
      case 'ALS SECONDARY PASSER':
        return 4;
      case 'VOCATIONAL GRADUATE':
      case 'COLLEGE LEVEL':
      case 'COLLEGE GRADUATE':
      case 'MASTERS LEVEL':
      case 'MASTERS GRADUATE':
      case 'DOCTORATE LEVEL':
      case 'DOCTORATE GRADUATE':
        return 5;
      default:
        return 0;
    }
  }

  bool get _showElementarySchoolField => _showCollegeEducationFields
      ? _educationFieldLevel == 1
      : _educationFieldLevel >= 1;
  bool get _showALSElementarySchoolField => _showCollegeEducationFields
      ? _educationFieldLevel == 2
      : _educationFieldLevel >= 2;
  bool get _showHighSchoolField => _showCollegeEducationFields
      ? _educationFieldLevel == 3
      : _educationFieldLevel >= 3;
  bool get _showALSSecondarySchoolField => _showCollegeEducationFields
      ? _educationFieldLevel == 4
      : _educationFieldLevel >= 4;
  bool get _showCollegeEducationFields => _educationFieldLevel == 5;
  bool get _showWhereRegisteredVoter => _selectedIsRegisteredVoter == 'Oo';
  bool get _showWhereOutsideMarilaoVoter =>
      _selectedWhereRegisteredVoter == 'Outside Marilao';
  bool get _showHousingTenureOtherField => _selectedHousingTenure == 'Iba pa';
  bool get _showWaterSourceOtherField => _selectedWaterSource == 'Iba pa';
  bool get _showIllnessChecklist => _selectedHaveSeriousIllness == 'Meron';
  bool get _showIllnessOtherField => _selectedIllnessTypes.contains('Iba pa');
  bool get _showNeedsOtherField => _selectedHouseholdNeeds.contains('Iba pa');
  bool get _showSkilledWorkerOtherField =>
      _selectedSkilledWorkerTypes.contains('Iba pa');
  bool get _showGovernmentAidOtherField =>
      _selectedGovernmentAidTypes.contains('Iba pa');
  bool get _showOrganizationOtherField =>
      _selectedOrganizations.contains('OTHERS') ||
      _selectedOrganizations.contains('Others');
  bool get _showPrimarySectorOtherField =>
      _selectedPrimarySector == 'Iba pa' || _selectedPrimarySector == 'Others';
  bool get _showElectricityMeterType => _selectedHaveElectricity == 'Meron';
  bool get _showWaterSource => _selectedHaveWaterSupply == 'Meron';
  bool get _showEmploymentDetails =>
      _selectedEmploymentStatus != null &&
      _selectedEmploymentStatus != 'Walang trabaho' &&
      _selectedEmploymentStatus != 'Naghahanap ng trabaho' &&
      _selectedEmploymentStatus != 'Sariling hanapbuhay' &&
      _selectedEmploymentStatus != 'Pagsasaka' &&
      _selectedEmploymentStatus != 'Pangingisda' &&
      _selectedEmploymentStatus != 'Barangay Volunteer';
  bool get _showSectorRegistration =>
      healthSectorRequiresRegistration(_selectedPrimarySector);
  bool get _showSectorIdNumber =>
      _showSectorRegistration && _selectedSectorRegistered == 'Oo';
  bool get _showGovernmentIdNumberField => _selectedValidGovId != null;
  bool get _showValidGovernmentIdOtherField => _selectedValidGovId == 'Others';
  bool get _showReligionOtherField =>
      _selectedReligion == 'OTHERS' || _selectedReligion == 'Iba pa';

  @override
  void initState() {
    super.initState();
    _activeDraftId = widget.initialDraftId;
    _hydrateInitialAnswers();
    _draftAutosaveController = DraftAutosaveController<SurveyForm>(
      initialDraftId: widget.initialDraftId,
      initialComparablePayload: widget.initialAnswers,
      ignoredComparableKeys: _autosaveIgnoredKeys,
      buildComparablePayload: _buildAutosaveComparableFormData,
      buildPersistedPayload: _buildAutosavePersistedFormData,
      findExisting: (int draftId) async {
        final database = await AppDatabaseProvider.getInstance();
        return database.surveyFormDao.findFormById(draftId);
      },
      insertDraft: (SurveyForm draft) async {
        final database = await AppDatabaseProvider.getInstance();
        await database.surveyFormDao.insertForm(draft);
      },
      updateDraft: (SurveyForm draft) async {
        final database = await AppDatabaseProvider.getInstance();
        await database.surveyFormDao.updateForm(draft);
      },
      createDraft:
          ({
            required int draftId,
            required String createdAtIso,
            required String formJson,
          }) => SurveyForm(
            id: draftId,
            formJson: formJson,
            createdAt: createdAtIso,
          ),
      onError: (Object error, StackTrace stackTrace) {
        printDebug(
          'Failed to autosave survey draft locally: $error\n$stackTrace',
        );
      },
      onDraftSaved: (int draftId) {
        _activeDraftId = draftId;
      },
    );
    for (final TextEditingController controller in _allControllers) {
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

  @override
  void setState(VoidCallback fn) {
    if (!mounted) return;
    super.setState(fn);
    _scheduleAutosave();
  }

  @override
  void dispose() {
    _draftAutosaveController.dispose();
    _scrollController.dispose();
    for (final TextEditingController controller in _allControllers) {
      controller.removeListener(_scheduleAutosave);
      controller.dispose();
    }
    super.dispose();
  }

  void _scheduleAutosave() {
    _draftAutosaveController.schedule();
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

  void _hydrateInitialAnswers() {
    final Map<String, dynamic>? data = widget.initialAnswers;
    if (data == null || data.isEmpty) return;

    _captureSelfieWithIdFile = _fileFromPath(data['capture_selfie_with_id']);
    _captureIdFile = _fileFromPath(data['capture_id']);
    _captureHouseFile = _fileFromPath(data['capture_house']);
    _signatureFile = _fileFromPath(data['signature']);

    _remarksController.text = _asString(data['remarks']);
    _firstNameController.text = _asString(data['first_name']);
    _middleNameController.text = _asString(data['middle_name']);
    _lastNameController.text = _asString(data['last_name']);
    _householdHeadNameController.text = _asString(data['household_head_name']);
    _birthdateController.text = _asString(data['birthdate']);
    _ageController.text = _asString(data['age']);
    _emailController.text = _asString(data['email_address']);
    _contactNumberController.text = _asString(data['contact_number']);
    _purokSitioController.text = _asString(data['purok_sitio']);
    _selectedBarangay = _asNullableString(data['barangay']);
    _completeAddressController.text = _asString(data['complete_address']);
    _selectedValidGovId = _asNullableString(data['valid_government_id']);
    _validGovernmentIdOtherController.text = _asString(
      data['valid_government_id_other'],
    );
    _governmentIdNumberController.text = _asString(
      data['government_id_number'],
    );
    _elementarySchoolController.text = _asString(
      data['elementary_school_name'],
    );
    _alsElementarySchoolController.text = _asString(
      data['als_elementary_school_name'],
    );
    _highSchoolController.text = _asString(data['highschool_school_name']);
    _alsSecondarySchoolController.text = _asString(
      data['als_secondary_school_name'],
    );
    _collegeCourseController.text = _asString(data['college_course']);
    _collegeSchoolController.text = _asString(data['college_school_name']);
    _spouseNameController.text = _asString(data['spouse_name']);
    _children0To3Controller.text = _asString(data['children_0_3']);
    _children4To12Controller.text = _asString(data['children_4_12']);
    _children13To17Controller.text = _asString(data['children_13_17']);
    _children18UpController.text = _asString(data['children_18_up']);
    _housingTenureOtherController.text = _asString(
      data['housing_tenure_other'],
    );
    _numberOfRoomsController.text = _asString(data['number_of_rooms']);
    _numberOfFireExtinguishersController.text = _asString(
      data['number_of_fire_extinguishers'],
    );
    _waterSourceOtherController.text = _asString(data['water_source_other']);
    _illnessOtherController.text = _asString(data['serious_illness_other']);
    _needsOtherController.text = _asString(
      data['household_primary_needs_other'],
    );
    _positionController.text = _asString(data['work_position']);
    _employerNameController.text = _asString(data['employer_name']);
    _employerAddressController.text = _asString(data['employer_address']);
    _skilledWorkerOtherController.text = _asString(
      data['skilled_worker_other'],
    );
    _primarySectorOtherController.text = _asString(
      data['primary_sector_other'],
    );
    _sectorIdNumberController.text = _asString(data['sector_id_number']);
    _governmentAidOtherController.text = _asString(
      data['government_aid_other'],
    );
    _organizationOtherController.text = _asString(data['organization_other']);

    _selectedGender = _asNullableString(data['gender']);
    _selectedIsLgbtqia = _asNullableString(data['is_lgbtqia']);
    _selectedEthnicity = _asNullableString(data['ethnicity']);
    _selectedCivilStatus = _asNullableString(data['civil_status']);
    _selectedReligion = _asNullableString(data['religion']);
    _religionOtherController.text = _asString(data['religion_other']);
    _selectedIsRegisteredVoter = _asNullableString(data['is_registered_voter']);
    _selectedWhereRegisteredVoter = _asNullableString(
      data['where_registered_voter'],
    );
    _whereOutsideMarilaoVoterController.text = _asString(
      data['where_outside_marilao_voter'],
    );
    _selectedHighestEducation = _asNullableString(data['highest_educ_attain']);
    _syncEducationFields();

    _selectedSchoolingStatus = _asNullableString(data['schooling_status']);

    _selectedYearsInMarilao = _asNullableString(data['years_in_marilao']);
    final String? rawHousingTenure = _asNullableString(data['housing_tenure']);
    if (rawHousingTenure != null &&
        !healthHousingTenureOptions.contains(rawHousingTenure) &&
        _housingTenureOtherController.text.trim().isEmpty) {
      _selectedHousingTenure = 'Iba pa';
      _housingTenureOtherController.text = rawHousingTenure;
    } else {
      _selectedHousingTenure = rawHousingTenure;
    }
    _selectedHouseType = _asNullableString(data['house_type']);
    _selectedHazards = _asStringList(data['hazard_prone']);
    _selectedOwnToilet = _asNullableString(data['own_toilet']);
    _selectedHouseMaterial = _asNullableString(data['house_material']);
    _selectedHaveElectricity = _asNullableString(data['have_electricity']);
    _selectedElectricityMeterType = _asNullableString(
      data['electricity_meter_type'],
    );
    _selectedHaveWaterSupply = _asNullableString(data['have_water_supply']);
    final String? rawWaterSource = _asNullableString(data['water_source']);
    if (rawWaterSource != null &&
        !healthWaterSourceOptions.contains(rawWaterSource) &&
        _waterSourceOtherController.text.trim().isEmpty) {
      _selectedWaterSource = 'Iba pa';
      _waterSourceOtherController.text = rawWaterSource;
    } else {
      _selectedWaterSource = rawWaterSource;
    }
    _selectedHaveInternet = _asNullableString(data['have_internet']);

    _selectedHouseholdHead = _asNullableString(data['is_household_head']);
    _selectedFamilyHead = _asNullableString(data['is_family_head']);
    _selectedHasSpouse = _asNullableString(data['has_spouse']);
    _selectedSpouseStatus = _asNullableString(data['spouse_status']);
    _selectedIsPregnant = _selectedGender == 'FEMALE'
        ? _asNullableString(data['is_pregnant'])
        : null;
    _selectedHaveOfw = _asNullableString(data['have_ofw']);
    _selectedHaveSeriousIllness = _asNullableString(
      data['have_serious_illness'],
    );
    _selectedIllnessTypes = _asStringList(data['serious_illness_types']);
    _selectedHouseholdNeeds = _asStringList(data['household_primary_needs']);

    _selectedEmploymentStatus = _asNullableString(data['employment_status']);
    _selectedWorkStatus = _asNullableString(data['work_status']);
    _selectedWorkLocation = _asNullableString(data['work_location']);
    if (!_showEmploymentDetails) {
      _selectedWorkStatus = null;
      _selectedWorkLocation = null;
      _positionController.clear();
      _employerNameController.clear();
      _employerAddressController.clear();
    }
    _selectedSkilledWorkerTypes = _asStringList(data['skilled_worker_types']);
    _selectedPrimarySector = _asNullableString(data['primary_sector']);
    _selectedSectorRegistered = _asNullableString(data['sector_registered']);
    _selectedGovernmentAidTypes = _asStringList(data['government_aid_types']);
    _selectedOrganizations = _asStringList(data['organizations']);
    _selectedMonthlyIncomeRange = _asNullableString(
      data['monthly_income_range'],
    );
    _familyMembers = _asFamilyMemberList(data['family_members']);

    _isPrivacyPolicyAccepted = _isTrueLike(data['privacy_policy_consent']);
  }

  String get _genderLabel {
    final gender = _selectedGender?.toUpperCase() ?? '';
    if (gender == 'MALE') return 'LALAKI';
    if (gender == 'FEMALE') return 'BABAE';
    return gender;
  }

  String _asString(dynamic raw) {
    return (raw ?? '').toString().trim();
  }

  File? _fileFromPath(dynamic rawPath) {
    final String path = (rawPath ?? '').toString().trim();
    if (path.isEmpty) return null;
    return File(path);
  }

  String? _asNullableString(dynamic raw) {
    final String value = _asString(raw);
    return value.isEmpty ? null : value;
  }

  bool _isTrueLike(dynamic raw) {
    if (raw is bool) return raw;
    final value = (raw ?? '').toString().trim().toLowerCase();
    return value == 'true' || value == '1' || value == 'yes' || value == 'oo';
  }

  List<String> _asStringList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((dynamic item) => item.toString().trim())
          .where((String item) => item.isNotEmpty)
          .toList();
    }

    final String value = _asString(raw);
    return value.isEmpty ? <String>[] : <String>[value];
  }

  List<Map<String, dynamic>> _asFamilyMemberList(dynamic raw) {
    if (raw is String) {
      final String value = raw.trim();
      if (value.isEmpty) return <Map<String, dynamic>>[];

      try {
        return _asFamilyMemberList(jsonDecode(value));
      } catch (_) {
        return <Map<String, dynamic>>[];
      }
    }

    if (raw is! List) return <Map<String, dynamic>>[];

    return raw.whereType<Map>().map((Map item) {
      return _normalizeFamilyMemberMap(Map<String, dynamic>.from(item));
    }).toList();
  }

  Map<String, dynamic> _normalizeFamilyMemberMap(Map<String, dynamic> raw) {
    final dynamic rawFormData = raw['form_data'];
    final Map<String, dynamic> formData = rawFormData is Map
        ? Map<String, dynamic>.from(rawFormData)
        : <String, dynamic>{};

    final Map<String, dynamic> normalized = <String, dynamic>{
      ...raw,
      ...formData,
    };

    final String existingId = _firstNonEmptyString(<dynamic>[
      raw['id'],
      raw['member_id'],
      formData['id'],
      formData['member_id'],
    ]);
    final String memberId = existingId.isEmpty
        ? 'member_${DateTime.now().microsecondsSinceEpoch}'
        : existingId;
    final String relationshipWithHH = _firstNonEmptyString(<dynamic>[
      raw['relationship_with_hh'],
      formData['relationship_with_hh'],
    ]);
    final String gender = _firstNonEmptyString(<dynamic>[
      raw['gender'],
      raw['sex'],
      formData['gender'],
      formData['sex'],
    ]);

    normalized['id'] = memberId;
    normalized['member_id'] = memberId;
    normalized['relationship_with_hh'] = relationshipWithHH;
    normalized['gender'] = gender;
    normalized['sex'] = gender;

    return normalized;
  }

  String _firstNonEmptyString(List<dynamic> values) {
    for (final dynamic value in values) {
      final String text = _asString(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  bool _isYesLike(dynamic value) {
    final String normalized = _asString(value).toLowerCase();
    return normalized == 'oo' ||
        normalized == 'yes' ||
        normalized == 'true' ||
        normalized == '1';
  }

  String _resolveFamilyMemberName(Map<String, dynamic> member) {
    return getFullName(
      firstname: _asString(member['first_name']),
      middlename: _asString(member['middle_name']),
      lastname: _asString(member['last_name']),
    );
  }

  String _resolveFamilyMemberRelationship(Map<String, dynamic> member) {
    return _firstNonEmptyString(<dynamic>[member['relationship_with_hh']]);
  }

  String _resolveFamilyMemberGender(Map<String, dynamic> member) {
    return _firstNonEmptyString(<dynamic>[member['gender'], member['sex']]);
  }

  String _resolveFamilyMemberAge(Map<String, dynamic> member) {
    return _firstNonEmptyString(<dynamic>[member['age']]);
  }

  List<Map<String, dynamic>> _buildFamilyMembersPayload() {
    return _familyMembers.map((Map<String, dynamic> member) {
      final Map<String, dynamic> normalized = _normalizeFamilyMemberMap(
        Map<String, dynamic>.from(member),
      );

      return normalized;
    }).toList();
  }

  Future<void> _openFamilyMemberDialog({int? index}) async {
    final Map<String, dynamic>? existingMember =
        index != null && index >= 0 && index < _familyMembers.length
        ? Map<String, dynamic>.from(_familyMembers[index])
        : null;

    final Map<String, dynamic>? savedMember =
        await showHealthFamilyMemberDialog(
          context,
          initialData: existingMember,
        );

    if (savedMember == null || !mounted) return;

    final Map<String, dynamic> normalizedMember = _normalizeFamilyMemberMap(
      savedMember,
    );

    setState(() {
      if (index != null && index >= 0 && index < _familyMembers.length) {
        _familyMembers[index] = normalizedMember;
      } else {
        _familyMembers.add(normalizedMember);
      }
    });
  }

  Future<void> _confirmDeleteFamilyMemberAt(int index) async {
    if (index < 0 || index >= _familyMembers.length) return;

    final String memberName = _resolveFamilyMemberName(_familyMembers[index]);
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete family member?'),
          content: Text(
            memberName.isEmpty
                ? 'Remove this temporary family member entry?'
                : 'Remove $memberName from the temporary family member list?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;

    setState(() {
      _familyMembers.removeAt(index);
    });
  }

  Future<void> _selectBirthdate() async {
    final DateTime? dateTime = await callCalendar(context);
    if (dateTime == null) return;

    setState(() {
      _birthdateController.text = formatDate3(dateTime);
      _ageController.text = calculateAge(dateTime);
    });
  }

  Future<void> _captureImage({required int index}) async {
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera);

    if (photo == null) return;

    setState(() {
      final File file = File(photo.path);
      if (index == 0) {
        _captureSelfieWithIdFile = file;
      } else if (index == 1) {
        _captureIdFile = file;
      } else {
        _captureHouseFile = file;
      }
    });
  }

  void _onBarangayChanged(String? value) {
    setState(() {
      _selectedBarangay = value;
    });
  }

  Future<void> _scrollToTop() async {
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _goToNextStep() {
    if (!_validateForSubmit()) return;

    if (_isLastStep) return;
    setState(() => _currentStep += 1);
    _scrollToTop();
  }

  void _goToPreviousStep() {
    if (_currentStep == 0) return;
    setState(() => _currentStep -= 1);
    _scrollToTop();
  }

  void _goToStep(int stepIndex) {
    if (_currentStep == stepIndex) return;
    setState(() => _currentStep = stepIndex);
    _scrollToTop();
  }

  bool _showValidationError(String message, {int? stepIndex}) {
    if (stepIndex != null) {
      _goToStep(stepIndex);
    }
    showSnackBarError(context, message: message);
    return false;
  }

  String _firstNonEmptyText(Iterable<String?> values) {
    for (final value in values) {
      final normalized = (value ?? '').trim();
      if (normalized.isNotEmpty) return normalized;
    }
    return '';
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
        'Failed to resolve survey device metadata: $e',
        title: 'HealthFormSurvey',
      );
    }

    return const {'device_id': '', 'device_name': ''};
  }

  bool _validateForSubmit() {
    /// Step 1
    if (_currentStep == 0) {
      if (_firstNameController.text.trim().isEmpty) {
        return _showValidationError(
          'Please enter the respondent first name.',
          stepIndex: 0,
        );
      }
      if (_lastNameController.text.trim().isEmpty) {
        return _showValidationError(
          'Please enter the respondent last name.',
          stepIndex: 0,
        );
      }
      if (_selectedGender == null) {
        return _showValidationError(
          'Please select the respondent gender.',
          stepIndex: 0,
        );
      }
      if (_householdHeadNameController.text.trim().isEmpty) {
        return _showValidationError(
          'Please enter the household head name.',
          stepIndex: 0,
        );
      }
      if (_birthdateController.text.trim().isEmpty) {
        return _showValidationError(
          'Please provide the birthdate.',
          stepIndex: 0,
        );
      }
    }

    /// Step 2

    /// Step 3

    /// Step 4
    if (_currentStep == 3) {
      if (_selectedHouseholdHead == null) {
        return _showValidationError(
          'Please answer if the respondent is the household head.',
          stepIndex: 3,
        );
      }
      if (_selectedFamilyHead == null) {
        return _showValidationError(
          'Please answer if the respondent is the family head.',
          stepIndex: 3,
        );
      }
    }

    /// Step 5
    if (_currentStep == 4) {
      if (_signatureFile == null) {
        return _showValidationError(
          'Please add your signature before submitting.',
        );
      }
      if (!_isPrivacyPolicyAccepted) {
        return _showValidationError('Please check the Privacy Policy consent.');
      }
    }

    return true;
  }

  Future<void> _saveDraftLocally() async {
    await _saveDraftLocallyInternal();
  }

  Future<bool> _saveDraftLocallyInternal({
    bool confirmBeforeSave = true,
    bool navigateToDashboard = true,
    bool validateBeforeSave = true,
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

    if (validateBeforeSave && !_validateForSubmit()) return false;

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
                  ? 'Do you want to update this survey draft?'
                  : 'Do you want to save this survey draft locally?',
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

    if (validateBeforeSave && !_validateForSubmit()) return false;

    try {
      final database = await AppDatabaseProvider.getInstance();
      final dao = database.surveyFormDao;
      final Map<String, String> deviceMetadata = await _resolveDeviceMetadata();
      final nowIso = DateTime.now().toIso8601String();
      final formData = _buildFormData(deviceMetadata: deviceMetadata);
      printDebug(formData, title: 'SaveFormData');

      final draftId =
          _activeDraftId ??
          widget.initialDraftId ??
          DateTime.now().millisecondsSinceEpoch;
      final existing = await dao.findFormById(draftId);

      final localDraft = SurveyForm(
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
              ? 'Survey draft updated locally.'
              : 'Survey draft saved locally.',
        );
      }
      if (navigateToDashboard) {
        routes.pushAndRemoveUntilNav(context, widget: const DashboardView());
      }
      return true;
    } catch (e, stackTrace) {
      printDebug('Failed to save survey draft locally: $e\n$stackTrace');
      if (!mounted) return false;
      showSnackBarError(
        context,
        message: 'Failed to save survey draft locally.',
      );
      return false;
    }
  }

  Future<void> _deleteDraftLocally() async {
    FocusScope.of(context).unfocus();

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Delete Draft'),
          content: Text('Do you want to delete this survey draft?'),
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

    final draftId = _activeDraftId ?? widget.initialDraftId;
    if (draftId == null) return;

    try {
      final database = await AppDatabaseProvider.getInstance();
      await database.database.delete(
        'survey_form',
        where: 'id = ?',
        whereArgs: [draftId],
      );

      _activeDraftId = null;
      _draftAutosaveController.clearTrackedDraft();

      if (!mounted) return;
      showSnackBarNormal(context, message: 'Survey draft delete locally.');

      routes.pushAndRemoveUntilNav(context, widget: const DashboardView());
    } catch (e, stackTrace) {
      printDebug('Failed to delete survey draft locally: $e\n$stackTrace');
      if (!mounted) return;
      showSnackBarError(
        context,
        message: 'Failed to delete survey draft locally.',
      );
    }
  }

  Future<void> _submit() async {
    final Map<String, String> deviceMetadata = await _resolveDeviceMetadata();

    if (!_validateForSubmit()) return;

    final shouldSubmit = await _confirmSubmit();
    if (!shouldSubmit || !mounted) return;

    final Map<String, dynamic> formData = _buildFormData(
      deviceMetadata: deviceMetadata,
    );
    printDebug(formData, title: 'SubmitFormData');

    if (!mounted) return;
    final loadingCubit = context.read<LoadingCubit>();
    _postBloc.add(
      PostSurveyEvent(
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

  Map<String, dynamic> _buildFormData({
    required Map<String, String> deviceMetadata,
  }) {
    final String nowIso = DateTime.now().toIso8601String();
    final String credentialUserName =
        context.read<UserCredentialCubit>().state?.username ?? '';
    final String credentialId =
        context.read<UserCredentialCubit>().state?.id.toString() ?? '';

    return <String, dynamic>{
      /// Step 1
      "latitude": _currentPosition?.latitude,
      "longitude": _currentPosition?.longitude,
      "credential_id": credentialId,
      "user_name": credentialUserName,
      "device_id": (deviceMetadata['device_id'] ?? '').trim(),
      "device_name": (deviceMetadata['device_name'] ?? '').trim(),

      'capture_selfie_with_id': _captureSelfieWithIdFile?.path,
      'capture_id': _captureIdFile?.path,
      'capture_house': _captureHouseFile?.path,
      'first_name': _firstNameController.text.trim(),
      'middle_name': _middleNameController.text.trim(),
      'last_name': _lastNameController.text.trim(),
      'gender': _selectedGender,
      'is_lgbtqia': _selectedIsLgbtqia,
      'household_head_name': _householdHeadNameController.text.trim(),
      'birthdate': _birthdateController.text.trim(),
      'age': _ageController.text.trim(),
      'email_address': _emailController.text.trim(),
      'contact_number': _contactNumberController.text.trim(),
      'purok_sitio': _purokSitioController.text.trim(),
      'barangay': _selectedBarangay,
      'complete_address': _completeAddressController.text.trim(),
      'ethnicity': _selectedEthnicity,
      'civil_status': _selectedCivilStatus,
      'religion': _selectedReligion,
      'religion_other': _religionOtherController.text.trim(),
      'valid_government_id': _selectedValidGovId,
      'valid_government_id_other': _validGovernmentIdOtherController.text
          .trim(),
      'government_id_number': _governmentIdNumberController.text.trim(),
      'is_registered_voter': _selectedIsRegisteredVoter,
      'where_registered_voter': _selectedWhereRegisteredVoter,
      'where_outside_marilao_voter': _whereOutsideMarilaoVoterController.text
          .trim(),
      'highest_educ_attain': _selectedHighestEducation,
      'schooling_status': _selectedSchoolingStatus,
      'elementary_school_name': _showElementarySchoolField
          ? _elementarySchoolController.text.trim()
          : '',
      'als_elementary_school_name': _showALSElementarySchoolField
          ? _alsElementarySchoolController.text.trim()
          : '',
      'highschool_school_name': _showHighSchoolField
          ? _highSchoolController.text.trim()
          : '',
      'als_secondary_school_name': _showALSSecondarySchoolField
          ? _alsSecondarySchoolController.text.trim()
          : '',
      'college_course': _showCollegeEducationFields
          ? _collegeCourseController.text.trim()
          : '',
      'college_school_name': _showCollegeEducationFields
          ? _collegeSchoolController.text.trim()
          : '',

      /// Step 2
      'years_in_marilao': _selectedYearsInMarilao,
      'housing_tenure': _selectedHousingTenure,
      'housing_tenure_other': _housingTenureOtherController.text.trim(),
      'house_type': _selectedHouseType,
      'number_of_rooms': _numberOfRoomsController.text.trim(),
      'number_of_fire_extinguishers': _numberOfFireExtinguishersController.text
          .trim(),
      'hazard_prone': _selectedHazards,
      'own_toilet': _selectedOwnToilet,
      'house_material': _selectedHouseMaterial,
      'have_electricity': _selectedHaveElectricity,
      'electricity_meter_type': _selectedElectricityMeterType,
      'have_water_supply': _selectedHaveWaterSupply,
      'water_source': _selectedWaterSource,
      'water_source_other': _waterSourceOtherController.text.trim(),
      'have_internet': _selectedHaveInternet,

      /// Step 3
      'is_household_head': _selectedHouseholdHead,
      'is_family_head': _selectedFamilyHead,
      'has_spouse': _selectedHasSpouse,
      'spouse_name': _spouseNameController.text.trim(),
      'spouse_status': _selectedSpouseStatus,
      'children_0_3': _children0To3Controller.text.trim(),
      'children_4_12': _children4To12Controller.text.trim(),
      'children_13_17': _children13To17Controller.text.trim(),
      'children_18_up': _children18UpController.text.trim(),
      'is_pregnant': _showPregnancyQuestion ? _selectedIsPregnant : null,
      'have_ofw': _selectedHaveOfw,
      'family_members': _buildFamilyMembersPayload(),
      'have_serious_illness': _selectedHaveSeriousIllness,
      'serious_illness_types': _selectedIllnessTypes,
      'serious_illness_other': _illnessOtherController.text.trim(),
      'household_primary_needs': _selectedHouseholdNeeds,
      'household_primary_needs_other': _needsOtherController.text.trim(),

      /// Step 4
      'employment_status': _selectedEmploymentStatus,
      'work_status': _showEmploymentDetails ? _selectedWorkStatus : null,
      'work_location': _showEmploymentDetails ? _selectedWorkLocation : null,
      'work_position': _showEmploymentDetails
          ? _positionController.text.trim()
          : '',
      'employer_name': _showEmploymentDetails
          ? _employerNameController.text.trim()
          : '',
      'employer_address': _showEmploymentDetails
          ? _employerAddressController.text.trim()
          : '',
      'skilled_worker_types': _selectedSkilledWorkerTypes,
      'skilled_worker_other': _skilledWorkerOtherController.text.trim(),
      'primary_sector': _selectedPrimarySector,
      'primary_sector_other': _primarySectorOtherController.text.trim(),
      'sector_registered': _selectedSectorRegistered,
      'sector_id_number': _sectorIdNumberController.text.trim(),
      'government_aid_types': _selectedGovernmentAidTypes,
      'government_aid_other': _governmentAidOtherController.text.trim(),
      'organizations': _selectedOrganizations,
      'organization_other': _organizationOtherController.text.trim(),
      'monthly_income_range': _selectedMonthlyIncomeRange,

      'remarks': _remarksController.text.trim(),
      'signature': _signatureFile?.path,
      "privacy_policy_consent": _isPrivacyPolicyAccepted,
      "privacy_policy_consent_at": _isPrivacyPolicyAccepted ? nowIso : null,

      'created_at': _asString(widget.initialAnswers?['created_at']).isEmpty
          ? nowIso
          : _asString(widget.initialAnswers?['created_at']),
      'last_updated': nowIso,
    };
  }

  Map<String, dynamic> _buildComparableFormData() {
    return _buildFormData(deviceMetadata: const <String, String>{});
  }

  Map<String, dynamic> _buildAutosaveComparableFormData() {
    final comparablePayload = _buildComparableFormData();
    if (!hasRequiredDraftFieldValues(comparablePayload, _autosaveRequiredKeys)) {
      return const <String, dynamic>{};
    }

    return comparablePayload;
  }

  Future<Map<String, dynamic>> _buildAutosavePersistedFormData() async {
    final deviceMetadata = await _resolveDeviceMetadata();
    return _buildFormData(deviceMetadata: deviceMetadata);
  }

  void _updateHazards(List<String> values) {
    setState(() {
      _selectedHazards = _normalizeNoneOption(values, noneLabel: 'Wala');
    });
  }

  void _syncEducationFields() {
    if (!_showElementarySchoolField) {
      _elementarySchoolController.clear();
    }
    if (!_showALSElementarySchoolField) {
      _alsElementarySchoolController.clear();
    }
    if (!_showHighSchoolField) {
      _highSchoolController.clear();
    }
    if (!_showALSSecondarySchoolField) {
      _alsSecondarySchoolController.clear();
    }
    if (!_showCollegeEducationFields) {
      _collegeCourseController.clear();
      _collegeSchoolController.clear();
    }
  }

  void _updateIllnessTypes(List<String> values) {
    setState(() {
      _selectedIllnessTypes = values;
      if (!_selectedIllnessTypes.contains('Iba pa')) {
        _illnessOtherController.clear();
      }
    });
  }

  void _updateHouseholdNeeds(List<String> values) {
    if (values.length > 3) {
      showSnackBarError(
        context,
        message: 'Please select up to 3 household needs only.',
      );
      return;
    }

    setState(() {
      _selectedHouseholdNeeds = values;
      if (!_selectedHouseholdNeeds.contains('Iba pa')) {
        _needsOtherController.clear();
      }
    });
  }

  void _updateSkilledWorkerTypes(List<String> values) {
    setState(() {
      _selectedSkilledWorkerTypes = values;
      if (!_selectedSkilledWorkerTypes.contains('Iba pa')) {
        _skilledWorkerOtherController.clear();
      }
    });
  }

  void _updateGovernmentAidTypes(List<String> values) {
    setState(() {
      _selectedGovernmentAidTypes = _normalizeNoneOption(
        values,
        noneLabel: 'Wala',
      );
      if (!_selectedGovernmentAidTypes.contains('Iba pa')) {
        _governmentAidOtherController.clear();
      }
    });
  }

  void _updateOrganizations(List<String> values) {
    setState(() {
      _selectedOrganizations = values;
      if (!_selectedOrganizations.contains('OTHERS') &&
          !_selectedOrganizations.contains('Others')) {
        _organizationOtherController.clear();
      }
    });
  }

  List<String> _normalizeNoneOption(
    List<String> values, {
    required String noneLabel,
  }) {
    if (!values.contains(noneLabel) || values.length == 1) {
      return values;
    }
    return values.where((String item) => item != noneLabel).toList();
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hintText,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.words,
    int? maxLength,
    int maxLines = 1,
    bool readOnly = false,
    bool enabled = true,
    double? formFontSize,
    Color? formTextColor,
    FontWeight? formFontWeight,
    EdgeInsets margin = const EdgeInsets.only(top: 12),
    VoidCallback? onTap,
  }) {
    return CustomTextField(
      controller: controller,
      formLabel: label,
      formFontSize: formFontSize,
      formTextColor: formTextColor,
      formFontWeight: formFontWeight,
      hintText: hintText ?? label,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textCapitalization: textCapitalization,
      maxLength: maxLength,
      maxLines: maxLines,
      readOnly: readOnly,
      enabled: enabled,
      margin: margin,
      suffixIcon: onTap == null ? null : const SuffixDateIcon(),
      onTap: onTap,
    );
  }

  Widget _buildFieldCard({
    required Widget child,
    EdgeInsets margin = const EdgeInsets.only(top: 12),
  }) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: child,
    );
  }

  Widget _buildDropdownField({
    required String label,
    required List<String> items,
    required String? value,
    required ValueChanged<String?> onChanged,
    String? hint,
    EdgeInsets margin = const EdgeInsets.only(top: 12),
  }) {
    return FormDefaultPicker(
      formLabel: label,
      item: items,
      value: value,
      hint: hint ?? 'Select $label',
      isHideDropdownSearchData: true,
      buttonStylePadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 3,
      ),
      margin: margin,
      onChanged: onChanged,
    );
  }

  Widget _buildRadioGroup({
    required String title,
    required List<String> options,
    required String? value,
    required ValueChanged<String?> onChanged,
    EdgeInsets margin = const EdgeInsets.only(top: 12),
    bool showTextField = false,
    TextEditingController? textFieldController,
    String? textFieldLabel,
    String? textFieldHint,
    TextCapitalization textFieldCapitalization = TextCapitalization.words,
  }) {
    return DynamicRadioGroup(
      title: title,
      options: options,
      initialValue: value,
      backgroundColor: Colors.grey.shade50,
      borderColor: Colors.grey.shade300,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      margin: margin,
      bottomWidget:
          showTextField && textFieldController != null && textFieldLabel != null
          ? _buildTextField(
              controller: textFieldController,
              label: textFieldLabel,
              hintText: textFieldHint,
              textCapitalization: textFieldCapitalization,
            )
          : null,
      onChanged: onChanged,
    );
  }

  Widget _buildChecklistCard({
    required String title,
    required List<String> items,
    required List<String> selectedItems,
    required ValueChanged<List<String>> onChanged,
    String? subtitle,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CustomText(
            title: title,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            textColor: Colors.grey.shade700,
          ),
          if (subtitle != null && subtitle.trim().isNotEmpty) ...<Widget>[
            const Gap(4),
            CustomText(
              title: subtitle,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              textColor: premiumTextSecondary,
            ),
          ],
          const Gap(8),
          DynamicCheckboxList(
            items: items,
            selectedItems: selectedItems,
            tileColor: Colors.transparent,
            activeColor: primaryColor,
            borderColor: Colors.grey.shade400,
            onChanged: onChanged,
          ),
          if (trailing != null) ...<Widget>[const Gap(8), trailing],
        ],
      ),
    );
  }

  Widget _buildBottomSheetChecklistCard({
    required String title,
    required List<String> items,
    required List<String> selectedItems,
    required ValueChanged<List<String>> onChanged,
    String? subtitle,
    Widget? trailing,
  }) {
    final List<String> regularItems = selectedItems.where((String e) {
      final String lower = e.toLowerCase();
      return lower != 'others' && lower != 'iba pa';
    }).toList();
    final List<String> otherItems = selectedItems.where((String e) {
      final String lower = e.toLowerCase();
      return lower == 'others' || lower == 'iba pa';
    }).toList();

    final List<String> sortedItems = <String>[...regularItems, ...otherItems];

    final String display = sortedItems.isEmpty
        ? 'Select option/s'
        : sortedItems.map((String e) => '• $e').join('\n');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CustomText(
            title: title,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            textColor: Colors.grey.shade700,
          ),
          if (subtitle != null && subtitle.trim().isNotEmpty) ...<Widget>[
            const Gap(4),
            CustomText(
              title: subtitle,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              textColor: premiumTextSecondary,
            ),
          ],
          const Gap(8),
          InkWell(
            onTap: () async {
              List<String> tempSelectedItems = List.from(selectedItems);
              final result = await showModalBottomSheet<List<String>>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (BuildContext context) {
                  String searchQuery = '';
                  return StatefulBuilder(
                    builder: (BuildContext context, StateSetter setModalState) {
                      final List<String> filteredItems = items
                          .where(
                            (String item) => item.toLowerCase().contains(
                              searchQuery.toLowerCase(),
                            ),
                          )
                          .toList();

                      return Container(
                        height: MediaQuery.of(context).size.height * 0.75,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: CustomText(
                                      title: title,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                              ),
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Search...',
                                  prefixIcon: const Icon(
                                    Icons.search,
                                    color: Colors.grey,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 0,
                                    horizontal: 16,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade400,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                                onChanged: (value) {
                                  setModalState(() {
                                    searchQuery = value;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(height: 1),
                            Expanded(
                              child: ListView.builder(
                                itemCount: filteredItems.length,
                                itemBuilder: (context, index) {
                                  final item = filteredItems[index];
                                  final isSelected = tempSelectedItems.contains(
                                    item,
                                  );
                                  return CheckboxListTile(
                                    title: CustomText(
                                      title: item,
                                      fontSize: 14,
                                      textColor: Colors.grey.shade800,
                                    ),
                                    value: isSelected,
                                    activeColor: primaryColor,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    onChanged: (bool? value) {
                                      setModalState(() {
                                        if (value == true) {
                                          tempSelectedItems.add(item);
                                        } else {
                                          tempSelectedItems.remove(item);
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                            ),
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: CustomButton(
                                title: 'Done',
                                buttonWidth: double.infinity,
                                buttonColor: primaryColor,
                                onTap: () => Navigator.of(
                                  context,
                                ).pop(tempSelectedItems),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
              if (result != null) {
                onChanged(result);
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: CustomText(
                      title: display,
                      fontSize: 15,
                      textColor: selectedItems.isEmpty
                          ? Colors.grey
                          : Colors.black,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                ],
              ),
            ),
          ),
          if (trailing != null) ...<Widget>[const Gap(8), trailing],
        ],
      ),
    );
  }

  Widget _buildFamilyMemberTile(Map<String, dynamic> member, int index) {
    final String memberName = _resolveFamilyMemberName(member);
    final String relationship = _resolveFamilyMemberRelationship(member);
    final String age = _resolveFamilyMemberAge(member);
    final String gender = _resolveFamilyMemberGender(member);
    final bool isFamilyHead = _isYesLike(member['is_family_head']);
    final String memberSummary = <String>[
      if (age.isNotEmpty) 'Age: $age',
      if (gender.isNotEmpty) gender,
    ].join(' | ');

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openFamilyMemberDialog(index: index),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: premiumBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: primaryColor,
              ),
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: CustomText(
                          title: memberName.isEmpty
                              ? 'Unnamed family member'
                              : memberName,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          textColor: premiumTextPrimary,
                        ),
                      ),
                      if (isFamilyHead)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: premiumMint.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: CustomText(
                            title: 'Family Head',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            textColor: premiumTextPrimary,
                          ),
                        ),
                    ],
                  ),
                  if (relationship.isNotEmpty) ...<Widget>[
                    const Gap(2),
                    CustomText(
                      title: 'Relationship to household head: $relationship',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      textColor: premiumTextSecondary,
                    ),
                  ],
                  if (memberSummary.isNotEmpty) ...<Widget>[
                    const Gap(4),
                    CustomText(
                      title: memberSummary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      textColor: premiumTextSecondary,
                    ),
                  ],
                ],
              ),
            ),
            Column(
              children: <Widget>[
                IconButton(
                  onPressed: () => _openFamilyMemberDialog(index: index),
                  icon: const Icon(Icons.edit_outlined),
                  color: primaryColor,
                  tooltip: 'Edit member',
                ),
                IconButton(
                  onPressed: () => _confirmDeleteFamilyMemberAt(index),
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: Colors.red.shade600,
                  tooltip: 'Delete member',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFamilyMembersSection() {
    return HealthSection(
      title: 'Family Members',
      subtitle:
          'Add household family members, keep them temporary for now, and tap any saved entry to edit it.',
      icon: Icons.groups_2_outlined,
      margin: const EdgeInsets.only(top: 12),
      child: Column(
        children: <Widget>[
          CustomButton(
            title: 'Add Family Members',
            buttonWidth: double.infinity,
            buttonColor: primaryColor,
            prefixIcon: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 18,
            ),
            onTap: () => _openFamilyMemberDialog(),
          ),
          const Gap(12),
          if (_familyMembers.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: CustomText(
                title:
                    'No family members added yet. Use the button above to save a temporary entry.',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                textColor: premiumTextSecondary,
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _familyMembers.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const Gap(10),
              itemBuilder: (BuildContext context, int index) {
                return _buildFamilyMemberTile(_familyMembers[index], index);
              },
            ),
        ],
      ),
    );
  }

  String _displayValue(dynamic value, {String emptyLabel = 'Walang sagot'}) {
    if (value == null) return emptyLabel;

    if (value is List) {
      final List<String> cleaned = value
          .map((dynamic item) => item.toString().trim())
          .where((String item) => item.isNotEmpty)
          .toList();

      if (cleaned.isEmpty) return emptyLabel;
      return cleaned.join(', ');
    }

    final String text = value.toString().trim();
    return text.isEmpty ? emptyLabel : text;
  }

  Widget _buildReviewImage({required String label, required File? file}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CustomText(
            title: label,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            textColor: premiumTextPrimary,
          ),
          const Gap(8),

          /// IMAGE OR PLACEHOLDER
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              height: 180,
              color: Colors.grey.shade200,
              child: file != null
                  ? Image.file(file, fit: BoxFit.cover)
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const <Widget>[
                          Icon(Icons.image_not_supported_outlined, size: 28),
                          SizedBox(height: 6),
                          Text('Walang larawan'),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem({
    required String label,
    required dynamic value,
    String? otherValue,
    IconData? icon,
  }) {
    final String display = _displayValue(value);
    final String otherDisplay = otherValue ?? '';
    final bool isEmpty = display == 'Walang sagot';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 18, color: premiumTextSecondary),
            const Gap(10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CustomText(
                  title: label,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  textColor: premiumTextPrimary,
                ),
                const Gap(4),
                CustomText(
                  title: otherDisplay.isNotEmpty
                      ? '$display ($otherDisplay)'
                      : display,
                  fontSize: 13,
                  fontWeight: isEmpty ? FontWeight.w500 : FontWeight.w600,
                  textColor: isEmpty
                      ? premiumTextSecondary
                      : Colors.grey.shade800,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyMembersReview() {
    final bool isEmpty = _familyMembers.isEmpty;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TITLE
          CustomText(
            title: 'Family Members',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            textColor: premiumTextPrimary,
          ),

          const Gap(6),

          /// EMPTY STATE
          if (isEmpty)
            CustomText(
              title: 'Walang sagot',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              textColor: premiumTextSecondary,
            )
          /// BULLET LIST
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _familyMembers.map<Widget>((member) {
                final String name = _resolveFamilyMemberName(member);
                final String relationship = _resolveFamilyMemberRelationship(
                  member,
                );
                final String age = _resolveFamilyMemberAge(member);

                final String text = <String>[
                  if (name.isNotEmpty) name,
                  if (relationship.isNotEmpty) '($relationship)',
                  if (age.isNotEmpty) '- Age: $age',
                ].join(' ');

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("• "),
                      Expanded(
                        child: CustomText(
                          title: text.isEmpty ? 'Walang sagot' : text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          textColor: Colors.grey.shade800,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _openSignaturePad(BuildContext context) async {
    final controller = SignatureController(
      penStrokeWidth: 2,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.draw_rounded,
                        color: primaryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CustomText(
                            title: 'Add Signature',
                            fontSize: 17,
                            textColor: Colors.black,
                            fontWeight: FontWeight.w700,
                          ),
                          CustomText(
                            title: 'Sign clearly inside the box below.',
                            fontSize: 12,
                            textColor: Colors.grey.shade700,
                            margin: const EdgeInsets.only(top: 2),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        child: const Icon(Icons.close, size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 180,
                      color: Colors.white,
                      child: Signature(
                        controller: controller,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: controller.clear,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('CLEAR'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade800,
                          side: BorderSide(color: Colors.grey.shade400),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        child: const Text('CANCEL'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (controller.isEmpty) {
                            showSnackBarError(
                              context,
                              message: 'Please provide your signature first.',
                            );
                            return;
                          }

                          final bytes = await controller.toPngBytes();
                          if (bytes == null) {
                            showSnackBarError(
                              context,
                              message:
                                  'Unable to save signature. Please try again.',
                            );
                            return;
                          }

                          final file = await saveSignatureImage(bytes);
                          if (!mounted) return;
                          setState(() {
                            _signatureFile = file;
                          });
                          Navigator.of(dialogContext).pop();
                        },
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('SAVE'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    controller.dispose();
  }

  void _showPrivacyPolicyDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Privacy Policy'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  CustomText(
                    title:
                        'This survey collects personal, household, and community information for official profiling, program planning, and public service delivery. We are committed to protecting your personal data in accordance with applicable laws and regulations.',
                    fontSize: 13,
                  ),

                  Gap(10),

                  CustomText(
                    title:
                        'What we collect\nWe may collect the following information:',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  CustomBulletText(
                    title:
                        'Basic identity details (e.g., name, age, sex, civil status)',
                  ),
                  CustomBulletText(
                    title:
                        'Contact information (e.g., address, phone number, email)',
                  ),
                  CustomBulletText(
                    title: 'Household composition and socio-economic data',
                  ),
                  CustomBulletText(
                    title:
                        'Health, nutrition, and community-related information',
                  ),
                  CustomBulletText(
                    title:
                        'Government-issued identifiers (if necessary for verification)',
                  ),
                  CustomBulletText(
                    title:
                        'Required photographs, supporting documents, and digital signature',
                  ),

                  Gap(10),

                  CustomText(
                    title:
                        'How We Use Your Data\nYour information will be used for:',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  CustomBulletText(
                    title:
                        'Planning, implementation, and improvement of government programs and services',
                  ),
                  CustomBulletText(
                    title:
                        'Statistical reporting, research, and policy development',
                  ),
                  CustomBulletText(
                    title: 'Verification, validation, and follow-up activities',
                  ),
                  CustomBulletText(
                    title:
                        'Coordination with authorized agencies for public service delivery',
                  ),
                  CustomBulletText(title: 'Legal Basis for Processing'),

                  Gap(10),
                  CustomText(
                    title:
                        'All personal data collected will be processed in compliance with the Data Privacy Act of 2012 (RA 10173), its Implementing Rules and Regulations, and issuances of the National Privacy Commission.',
                  ),

                  Gap(10),

                  CustomText(
                    title:
                        'Data Protection and Security\nWe implement appropriate organizational, physical, and technical security measures to protect your data, including:',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  CustomBulletText(
                    title: 'Secure data storage and encrypted systems',
                  ),
                  CustomBulletText(
                    title: 'Restricted access to authorized personnel only',
                  ),
                  CustomBulletText(
                    title: 'Regular monitoring and risk assessment procedures',
                  ),
                  CustomBulletText(title: 'Data Sharing and Disclosure'),

                  Gap(10),

                  CustomText(
                    title: 'Your personal information may be shared only with:',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  CustomBulletText(
                    title:
                        'Authorized government agencies and partners involved in service delivery',
                  ),
                  CustomBulletText(
                    title: 'Entities required by law or regulation',
                  ),
                  CustomBulletText(
                    title:
                        'Third parties under strict confidentiality agreements',
                  ),

                  Gap(10),
                  CustomText(
                    title:
                        'We do not sell, trade, or use your data for unauthorized purposes.',
                  ),

                  Gap(10),

                  CustomText(
                    title: 'Data Retention',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  CustomText(
                    title:
                        'Your personal data will be retained only for as long as necessary to fulfill its intended purpose, or as required by law and government regulations. After this period, data will be securely disposed of or anonymized.',
                  ),

                  Gap(10),

                  CustomText(
                    title:
                        'Your Rights as a Data Subject\nUnder the Data Privacy Act, you have the right to:',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  CustomBulletText(
                    title:
                        'Be informed about how your data is collected and used',
                  ),
                  CustomBulletText(title: 'Access your personal data'),
                  CustomBulletText(
                    title: 'Correct or update inaccurate or incomplete data',
                  ),
                  CustomBulletText(
                    title: 'Object to processing under certain conditions',
                  ),
                  CustomBulletText(
                    title:
                        'Request deletion or blocking of your data when applicable',
                  ),
                  CustomBulletText(
                    title:
                        'File a complaint with the National Privacy Commission',
                  ),
                  CustomBulletText(title: 'Consent'),

                  Gap(10),

                  CustomText(
                    title:
                        'By proceeding with this survey and affixing your signatyre, you confirm that:',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  CustomBulletText(
                    title: 'The information you provided is true and accurate',
                  ),
                  CustomBulletText(
                    title: 'You have read and understood this Privacy Policy',
                  ),
                  CustomBulletText(
                    title:
                        'You voluntarily consent to the collection, use, and processing of your personal data in accordance with applicable laws',
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReviewSection({
    required String title,
    String? subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return HealthSection(
      title: title,
      icon: icon,
      subtitle: subtitle ?? 'I-review ang mga sagot bago isumite.',
      margin: const EdgeInsets.only(top: 12),
      child: Column(children: children),
    );
  }

  Widget _buildReviewStep() {
    return Column(
      children: <Widget>[
        HealthSection(
          title: 'Review ng Sagot',
          subtitle:
              'Pakisuri ang lahat ng impormasyon. Lalabas pa rin kahit walang sagot.',
          icon: Icons.fact_check_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.20),
                  ),
                ),
                child: CustomText(
                  title:
                      'Tip: Kapag may "Walang sagot", maaari kang bumalik sa nakaraang steps para kumpletuhin ito.',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  textColor: premiumTextPrimary,
                ),
              ),
            ],
          ),
        ),
        _buildReviewSection(
          title: 'Step 1 - Pangunahing Impormasyon',
          icon: Icons.badge_outlined,
          children: <Widget>[
            _buildReviewItem(
              label: 'First Name',
              value: _firstNameController.text,
            ),
            _buildReviewItem(
              label: 'Middle Name',
              value: _middleNameController.text,
            ),
            _buildReviewItem(
              label: 'Last Name',
              value: _lastNameController.text,
            ),
            _buildReviewItem(
              label: 'Gender',
              value: _selectedGender,
            ),
            _buildReviewItem(
              label: 'Kabilang ka ba sa LGBTQIA+?',
              value: _selectedIsLgbtqia,
            ),
            _buildReviewItem(
              label: 'Pangalan ng Punong Sambahayan',
              value: _householdHeadNameController.text,
            ),
            _buildReviewItem(
              label: 'Birthdate',
              value: _birthdateController.text,
            ),
            _buildReviewItem(label: 'Age', value: _ageController.text),
            _buildReviewItem(
              label: 'Email Address',
              value: _emailController.text,
            ),
            _buildReviewItem(
              label: 'Contact Number',
              value: _contactNumberController.text,
            ),
            _buildReviewItem(
              label: 'Purok / Sitio',
              value: _purokSitioController.text,
            ),
            _buildReviewItem(label: 'Barangay', value: _selectedBarangay),
            _buildReviewItem(
              label: 'Complete Address',
              value: _completeAddressController.text,
            ),
            _buildReviewItem(label: 'Ethnicity', value: _selectedEthnicity),
            _buildReviewItem(
              label: 'Civil Status',
              value: _selectedCivilStatus,
            ),
            _buildReviewItem(
              label: 'Religion',
              value: _selectedReligion,
              otherValue: _religionOtherController.text,
            ),
            _buildReviewItem(
              label: 'Valid Government ID',
              value: _selectedValidGovId,
            ),
            _buildReviewItem(
              label: 'Other Valid Government ID',
              value: _validGovernmentIdOtherController.text,
            ),
            _buildReviewItem(
              label: 'Government ID Number',
              value: _governmentIdNumberController.text,
            ),
            _buildReviewItem(
              label: 'Ikaw ba ay isang rehistradong botante?',
              value: _selectedIsRegisteredVoter,
            ),
            _buildReviewItem(
              label: 'Kung oo, saan ka rehistrado bilang botante?',
              value: _selectedWhereRegisteredVoter,
            ),
            _buildReviewItem(
              label: 'Where Outside Marilao',
              value: _whereOutsideMarilaoVoterController.text.trim(),
            ),
            _buildReviewItem(
              label: 'Highest Educational Attainment',
              value: _selectedHighestEducation,
            ),
            _buildReviewItem(
              label: 'Schooling Status',
              value: _selectedSchoolingStatus,
            ),
            _buildReviewItem(
              label: 'Elementary School Name',
              value: _elementarySchoolController.text,
            ),
            _buildReviewItem(
              label: 'ALS Elementary School Name',
              value: _alsElementarySchoolController.text,
            ),
            _buildReviewItem(
              label: 'Highschool School Name',
              value: _highSchoolController.text,
            ),
            _buildReviewItem(
              label: 'ALS Secondary School Name',
              value: _alsSecondarySchoolController.text,
            ),
            _buildReviewItem(
              label: 'College / Course',
              value: _collegeCourseController.text,
            ),
            _buildReviewItem(
              label: 'College School Name',
              value: _collegeSchoolController.text,
            ),
          ],
        ),
        _buildReviewSection(
          title: 'Step 2 - Tungkol sa Tirahan',
          icon: Icons.home_work_outlined,
          children: <Widget>[
            _buildReviewItem(
              label:
                  '1. Ilang taon na kayong naninirahan ng inyong pamilya dito sa Bayan ng Marilao?',
              value: _selectedYearsInMarilao,
            ),
            _buildReviewItem(
              label: '2. Ang bahay na inyong tinitirhan ay:',
              value: _selectedHousingTenure,
              otherValue: _housingTenureOtherController.text,
            ),
            _buildReviewItem(
              label: '3. Uri ng bahay',
              value: _selectedHouseType,
            ),
            _buildReviewItem(
              label: '4. Ilan ang kwarto?',
              value: _numberOfRoomsController.text,
            ),
            _buildReviewItem(
              label: '5. Ilan ang fire extinguisher sa bahay?',
              value: _numberOfFireExtinguishersController.text,
            ),
            _buildReviewItem(
              label: '6. Ang inyong tirahan ba ay nasa delikadong lugar?',
              value: _selectedHazards,
            ),
            _buildReviewItem(
              label: '7. Mayroon bang sariling palikuran?',
              value: _selectedOwnToilet,
            ),
            _buildReviewItem(
              label: '8. Saan gawa ang bahay na tinitirahan?',
              value: _selectedHouseMaterial,
            ),
            _buildReviewItem(
              label: '9. Mayroon bang kuryente sa iyong bahay?',
              value: _selectedHaveElectricity,
            ),
            _buildReviewItem(
              label: '9.1 Kung meron, kayo ba ay may sariling:',
              value: _selectedElectricityMeterType,
            ),
            _buildReviewItem(
              label:
                  '10. Mayroon bang sariling suplay ng tubig sa iyong tinitirahan?',
              value: _selectedHaveWaterSupply,
            ),
            _buildReviewItem(
              label: '10.1 Kung meron, saan nagmumula ang tubig?',
              value: _selectedWaterSource,
              otherValue: _waterSourceOtherController.text,
            ),
            _buildReviewItem(
              label: '11. Mayroon bang internet sa bahay?',
              value: _selectedHaveInternet,
            ),
          ],
        ),
        _buildReviewSection(
          title: 'Step 3 - Tungkol sa Pinansyal at Kabuhayan',
          icon: Icons.account_balance_wallet_outlined,
          children: <Widget>[
            _buildReviewItem(
              label: '1. Ikaw ba ay may trabaho?',
              value: _selectedEmploymentStatus,
            ),
            _buildReviewItem(
              label: '1.1 Ano ang katayuan ng iyong trabaho?',
              value: _selectedWorkStatus,
            ),
            _buildReviewItem(
              label: '1.2 Saan ang iyong trabaho?',
              value: _selectedWorkLocation,
            ),
            _buildReviewItem(
              label: '1.3 Ano ang iyong posisyon?',
              value: _positionController.text,
            ),
            _buildReviewItem(
              label: '1.4 Pangalan ng Employer',
              value: _employerNameController.text,
            ),
            _buildReviewItem(
              label: '1.5 Address ng Employer',
              value: _employerAddressController.text,
            ),
            _buildReviewItem(
              label: '1.6 PARA SA MGA SKILLED WORKER',
              value: _selectedSkilledWorkerTypes,
              otherValue: _skilledWorkerOtherController.text,
            ),
            _buildReviewItem(
              label: '2. Pumili ng pangunahing sektor na kinabibilangan',
              value: _selectedPrimarySector,
              otherValue: _primarySectorOtherController.text,
            ),
            _buildReviewItem(
              label: '2.1 Sector Registered',
              value: _selectedSectorRegistered,
            ),
            _buildReviewItem(
              label: '2.2 Sector ID Number',
              value: _sectorIdNumberController.text,
            ),
            _buildReviewItem(
              label: '3. May natatanggap ka bang ayuda mula sa gobyerno?',
              value: _selectedGovernmentAidTypes,
              otherValue: _governmentAidOtherController.text,
            ),
            _buildReviewItem(
              label: '4. Kasapi ba sa mga sumusunod na organisasyon?',
              value: _selectedOrganizations,
              otherValue: _organizationOtherController.text,
            ),
            _buildReviewItem(
              label: '5. Kabuuang kita kada buwan:',
              value: _selectedMonthlyIncomeRange,
            ),
          ],
        ),
        _buildReviewSection(
          title: 'Step 4 - Tungkol sa Pamilya',
          icon: Icons.groups_outlined,
          children: <Widget>[
            _buildReviewItem(
              label: '1. Ikaw ba ang household head?',
              value: _selectedHouseholdHead,
            ),
            _buildReviewItem(
              label: '2. Ikaw ba ang family head?',
              value: _selectedFamilyHead,
            ),
            _buildReviewItem(
              label: '3. Ikaw ba ay may asawa?',
              value: _selectedHasSpouse,
            ),
            _buildReviewItem(
              label: '3.1 Kung meron, pangalan ng asawa',
              value: _spouseNameController.text,
            ),
            _buildReviewItem(
              label: '3.2 Kayo ba ay:',
              value: _selectedSpouseStatus,
            ),
            _buildReviewItem(
              label: 'Children 0-3',
              value: _children0To3Controller.text,
            ),
            _buildReviewItem(
              label: 'Children 4-12',
              value: _children4To12Controller.text,
            ),
            _buildReviewItem(
              label: 'Children 13-17',
              value: _children13To17Controller.text,
            ),
            _buildReviewItem(
              label: 'Children 18 Up',
              value: _children18UpController.text,
            ),
            _buildReviewItem(
              label: '5. Mayroon bang ipinagbubuntis?',
              value: _selectedIsPregnant,
            ),
            _buildReviewItem(
              label: '6. Mayroon bang OFW sa pamilya?',
              value: _selectedHaveOfw,
            ),
            _buildReviewItem(
              label:
                  '7. May miyembro ba ng sambahayan na may malubhang karamdaman?',
              value: _selectedHaveSeriousIllness,
            ),
            _buildReviewItem(
              label: '7.1 Kung meron, tukuyin:',
              value: _selectedIllnessTypes,
              otherValue: _illnessOtherController.text,
            ),
            _buildReviewItem(
              label:
                  '8. Ano ang mga pangunahing pangangailangan ng sambahayan? (pumili ng tatlo lamang)',
              value: _selectedHouseholdNeeds,
              otherValue: _needsOtherController.text,
            ),
            _buildFamilyMembersReview(),
          ],
        ),
        HealthSection(
          title: 'Remarks Details',
          subtitle:
              'A remarks field captures additional notes or observations about the household that are not covered by structured data, including special conditions, inconsistencies, or enumerator comments.',
          icon: Icons.sticky_note_2,
          margin: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField(
                controller: _remarksController,
                label: 'Remarks',
                hintText: '',
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
          ),
        ),
        HealthSection(
          title: 'Attachments',
          subtitle: 'Capture the required respondent and household photos',
          icon: Icons.add_a_photo_outlined,
          margin: EdgeInsets.only(top: 12),
          child: Column(
            children: <Widget>[
              Center(
                child: Column(
                  children: <Widget>[
                    AttachImageWidget(
                      title: 'CAPTURE SELFIE WITH ID',
                      iconData: Icons.perm_identity,
                      file: _captureSelfieWithIdFile,
                      onTap: () => _captureImage(index: 0),
                    ),
                    const Gap(12),
                    AttachImageWidget(
                      title: 'CAPTURE ID',
                      iconData: Icons.badge,
                      file: _captureIdFile,
                      onTap: () => _captureImage(index: 1),
                    ),
                    const Gap(12),
                    AttachImageWidget(
                      title: 'CAPTURE HOUSE',
                      iconData: Icons.house_outlined,
                      file: _captureHouseFile,
                      onTap: () => _captureImage(index: 2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SurveySectionCard(
          margin: EdgeInsets.only(top: 12),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.edit, color: primaryColor, size: 22),
                    ),
                    const Gap(12),
                    Expanded(
                      child: CustomText(
                        title: 'Signature',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        textColor: premiumTextPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _openSignaturePad(context);
                      },
                      child: Text(
                        _signatureFile == null ? 'ADD' : 'UPDATE',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_signatureFile == null)
                  CustomText(
                    title: 'No signature yet.',
                    fontSize: 14,
                    textColor: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  )
                else ...[
                  const Gap(6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: EdgeInsets.all(10),
                      height: 130,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Image.file(
                        _signatureFile!,
                        key: ValueKey(_signatureFile!.path),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Center(
                          child: CustomText(
                            title: 'Unable to preview signature',
                            fontSize: 14,
                            textColor: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() => _signatureFile = null);
                      },
                      child: Text(
                        'CLEAR',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        _buildReviewSection(
          title: 'Privacy Notice',
          subtitle: 'Please review the privacy policy before giving consent.',
          icon: Icons.privacy_tip_outlined,
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _isPrivacyPolicyAccepted,
                    onChanged: (value) {
                      setState(() {
                        _isPrivacyPolicyAccepted = value ?? false;
                      });
                    },
                    activeColor: primaryColor,
                  ),
                  Expanded(
                    child: InkWell(
                      // onTap: () => onPrivacyPolicyChanged(
                      //   !isPrivacyPolicyAccepted,
                      // ),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, right: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'I have read and agree to the ',
                                  style: TextStyle(
                                    color: Colors.grey.shade800,
                                    fontSize: 13,
                                  ),
                                ),
                                InkWell(
                                  onTap: () =>
                                      _showPrivacyPolicyDialog(context),
                                  child: Text(
                                    'Privacy Policy',
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                                Text(
                                  ' and consent to the processing of this survey data.',
                                  style: TextStyle(
                                    color: Colors.grey.shade800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildPrimaryInformationStep();
      case 1:
        return _buildResidenceStep();
      case 2:
        return _buildLivelihoodStep();
      case 3:
        return _buildFamilyStep();
      case 4:
        return _buildReviewStep();
      default:
        return _buildPrimaryInformationStep();
    }
  }

  Widget _buildPrimaryInformationStep() {
    return Column(
      children: <Widget>[
        HealthSection(
          title: 'Respondent Profile',
          subtitle:
              'Core respondent details from the shortened household profiling form',
          icon: Icons.badge_outlined,
          margin: const EdgeInsets.only(top: 0),
          child: Column(
            children: <Widget>[
              _buildTextField(
                controller: _firstNameController,
                label: 'First Name',
              ),
              _buildTextField(
                controller: _middleNameController,
                label: 'Middle Name',
              ),
              _buildTextField(
                controller: _lastNameController,
                label: 'Last Name',
              ),
              _buildRadioGroup(
                title: 'Kasarian',
                options: healthGenderOptions,
                value: _selectedGender,
                onChanged: (String? value) {
                  setState(() {
                    _selectedGender = value;
                    if (_selectedGender != 'FEMALE') {
                      _selectedIsPregnant = null;
                    }
                  });
                },
              ),
              _buildRadioGroup(
                title: 'Kabilang ka ba sa LGBTQIA+?',
                options: healthYesNoOptions,
                value: _selectedIsLgbtqia,
                onChanged: (String? value) {
                  setState(() => _selectedIsLgbtqia = value);
                },
              ),
              _buildTextField(
                controller: _householdHeadNameController,
                label: 'Pangalan ng Punong Sambahayan',
                hintText: '',
              ),
              _buildTextField(
                controller: _birthdateController,
                label: 'Araw ng Kapanganakan (MM/DD/YYYY)',
                hintText: 'MM/DD/YYYY',
                keyboardType: TextInputType.datetime,
                readOnly: true,
                onTap: _selectBirthdate,
                textCapitalization: TextCapitalization.none,
              ),
              _buildTextField(
                controller: _ageController,
                label: 'Edad',
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                maxLength: 3,
                readOnly: true,
                enabled: false,
                textCapitalization: TextCapitalization.none,
              ),
              CustomTextField.email(
                controller: _emailController,
                formLabel: 'Email Address',
                hintText: 'example@email.com',
                margin: const EdgeInsets.only(top: 12),
              ),
              _buildTextField(
                controller: _contactNumberController,
                label: 'Contact Number',
                hintText: '09XXXXXXXXX',
                keyboardType: TextInputType.phone,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                maxLength: 11,
                textCapitalization: TextCapitalization.none,
              ),
              _buildDropdownField(
                label: 'Ethnicity',
                items: healthEthnicityOptions,
                value: _selectedEthnicity,
                onChanged: (String? value) {
                  setState(() => _selectedEthnicity = value);
                },
              ),
              _buildDropdownField(
                label: 'Civil Status',
                items: healthCivilStatusOptions,
                value: _selectedCivilStatus,
                onChanged: (String? value) {
                  setState(() => _selectedCivilStatus = value);
                },
              ),
              _buildDropdownField(
                label: 'Relihiyon',
                items: healthReligionOptions,
                value: _selectedReligion,
                onChanged: (String? value) {
                  setState(() {
                    _selectedReligion = value;
                    if (value != 'OTHERS' && value != 'Iba pa') {
                      _religionOtherController.clear();
                    }
                  });
                },
              ),
              if (_showReligionOtherField)
                _buildTextField(
                  controller: _religionOtherController,
                  label: 'Other Religion',
                  hintText: 'Please specify',
                  textCapitalization: TextCapitalization.sentences,
                ),
              _buildDropdownField(
                label: 'Valid Government ID',
                items: healthValidIDOptions,
                value: _selectedValidGovId,
                onChanged: (String? value) {
                  setState(() {
                    _selectedValidGovId = value;
                    _governmentIdNumberController.clear();
                    if (value != 'Others') {
                      _validGovernmentIdOtherController.clear();
                    }
                  });
                },
              ),
              if (_showValidGovernmentIdOtherField)
                _buildTextField(
                  controller: _validGovernmentIdOtherController,
                  label: 'Other Valid Government ID',
                  hintText: 'Please specify',
                  textCapitalization: TextCapitalization.sentences,
                ),
              if (_showGovernmentIdNumberField)
                _buildTextField(
                  controller: _governmentIdNumberController,
                  label: 'Government ID Number',
                  // keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    // FilteringTextInputFormatter.digitsOnly,
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]')),
                  ],
                ),
            ],
          ),
        ),
        HealthSection(
          title: 'Address Details',
          subtitle:
              'Purok, barangay, and complete address in a separate container',
          icon: Icons.location_on_outlined,
          margin: const EdgeInsets.only(top: 12),
          child: Column(
            children: <Widget>[
              _buildTextField(
                controller: _purokSitioController,
                label: 'Purok / Sitio',
              ),
              BlocBuilder<BarangayListCubit, BarangayListState>(
                builder: (context, state) {
                  final bool hasItems = state.hasItems;
                  final bool isLoading =
                      state.status == BarangayLoadStatus.initial ||
                      state.status == BarangayLoadStatus.loading;
                  final bool isError =
                      state.status == BarangayLoadStatus.failure;
                  final String hint = hasItems
                      ? 'Select Barangay'
                      : (isLoading
                            ? 'Loading barangays...'
                            : (isError
                                  ? 'Failed to load barangays'
                                  : 'No barangay data available'));

                  return FormDefaultPicker(
                    formLabel: 'Barangay',
                    item: hasItems ? state.items : const <String>[],
                    value: hasItems ? _selectedBarangay : null,
                    hint: hint,
                    isHideDropdownSearchData: true,
                    isEnabled: hasItems,
                    buttonStylePadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 3,
                    ),
                    margin: const EdgeInsets.only(top: 12),
                    onChanged: hasItems ? _onBarangayChanged : null,
                  );
                },
              ),
              _buildTextField(
                controller: _completeAddressController,
                label: 'Kumpletong Address',
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
          ),
        ),
        HealthSection(
          title: 'Voter Registration Status & Details',
          subtitle: 'Details of voter registration status',
          icon: Icons.how_to_vote_sharp,
          margin: const EdgeInsets.only(top: 12),
          child: Column(
            children: <Widget>[
              _buildRadioGroup(
                title: 'Ikaw ba ay isang rehistradong botante?',
                options: healthYesNoOptions,
                value: _selectedIsRegisteredVoter,
                onChanged: (String? value) {
                  setState(() {
                    _selectedIsRegisteredVoter = value;
                    _selectedWhereRegisteredVoter = null;
                    _whereOutsideMarilaoVoterController.clear();
                  });
                },
              ),
              if (_showWhereRegisteredVoter) ...[
                _buildRadioGroup(
                  title: 'Kung oo, saan ka rehistrado bilang botante?',
                  options: healthWhereRegisVoterOptions,
                  value: _selectedWhereRegisteredVoter,
                  onChanged: (String? value) {
                    setState(() {
                      _selectedWhereRegisteredVoter = value;
                      if (value != 'Outside Marilao') {
                        _whereOutsideMarilaoVoterController.clear();
                      }
                    });
                  },
                ),
                if (_showWhereOutsideMarilaoVoter)
                  _buildTextField(
                    controller: _whereOutsideMarilaoVoterController,
                    label: 'Where Outside Marilao',
                    hintText: 'Please specify',
                  ),
              ],
            ],
          ),
        ),
        HealthSection(
          title: 'Educational Background',
          subtitle: 'Schooling details included in the proposed shortened form',
          icon: Icons.school_outlined,
          margin: const EdgeInsets.only(top: 12),
          child: Column(
            children: <Widget>[
              _buildDropdownField(
                label: 'Highest Educational Attainment',
                hint: '',
                items: healthEducationOptions,
                value: _selectedHighestEducation,
                onChanged: (String? value) {
                  setState(() {
                    _selectedHighestEducation = value;
                    _syncEducationFields();
                  });
                },
              ),
              _buildRadioGroup(
                title: '',
                options: healthSchoolingStatusOptions,
                value: _selectedSchoolingStatus,
                onChanged: (String? value) {
                  setState(() => _selectedSchoolingStatus = value);
                },
              ),
              if (_showElementarySchoolField)
                _buildTextField(
                  controller: _elementarySchoolController,
                  label: 'Elementary School Name',
                ),
              if (_showALSElementarySchoolField)
                _buildTextField(
                  controller: _alsElementarySchoolController,
                  label: 'ALS Elementary School Name',
                ),
              if (_showHighSchoolField)
                _buildTextField(
                  controller: _highSchoolController,
                  label: 'Highschool School Name',
                ),
              if (_showALSSecondarySchoolField)
                _buildTextField(
                  controller: _alsSecondarySchoolController,
                  label: 'ALS Secondary School Name',
                ),
              if (_showCollegeEducationFields)
                _buildTextField(
                  controller: _collegeCourseController,
                  label: 'College / Course',
                ),
              if (_showCollegeEducationFields)
                _buildTextField(
                  controller: _collegeSchoolController,
                  label: 'College School Name',
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResidenceStep() {
    return HealthSection(
      title: 'Tungkol sa Tirahan',
      subtitle: 'Residence and housing conditions from section I of the form',
      icon: Icons.home_work_outlined,
      child: Column(
        children: <Widget>[
          _buildRadioGroup(
            title:
                '1. Ilang taon na kayong naninirahan ng inyong pamilya dito sa Bayan ng Marilao?',
            options: healthYearsInMarilaoOptions,
            value: _selectedYearsInMarilao,
            onChanged: (String? value) {
              setState(() => _selectedYearsInMarilao = value);
            },
          ),
          _buildRadioGroup(
            title: '2. Ang bahay na inyong tinitirhan ay:',
            options: healthHousingTenureOptions,
            value: _selectedHousingTenure,
            onChanged: (String? value) {
              setState(() {
                _selectedHousingTenure = value;
                if (value != 'Iba pa') {
                  _housingTenureOtherController.clear();
                }
              });
            },
            showTextField: _showHousingTenureOtherField,
            textFieldController: _housingTenureOtherController,
            textFieldLabel: 'Iba pa, pakilagay',
            textFieldCapitalization: TextCapitalization.sentences,
          ),
          _buildRadioGroup(
            title: '3. Uri ng bahay',
            options: healthHouseTypeOptions,
            value: _selectedHouseType,
            onChanged: (String? value) {
              setState(() => _selectedHouseType = value);
            },
          ),
          _buildFieldCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomText(
                  title: '4. Ilan ang kwarto?',
                  fontSize: 15,
                  textColor: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
                _buildTextField(
                  controller: _numberOfRoomsController,
                  label: 'Bilang ng kwarto',
                  hintText: 'Ilan',
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  maxLength: 5,
                  textCapitalization: TextCapitalization.none,
                ),
              ],
            ),
          ),
          _buildFieldCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomText(
                  title: '5. Ilan ang fire extinguisher sa bahay?',
                  fontSize: 15,
                  textColor: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
                _buildTextField(
                  controller: _numberOfFireExtinguishersController,
                  label: 'Bilang ng fire extinguisher',
                  hintText: 'Ilan',
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  maxLength: 5,
                  textCapitalization: TextCapitalization.none,
                ),
              ],
            ),
          ),
          _buildChecklistCard(
            title: '6. Ang inyong tirahan ba ay nasa delikadong lugar?',
            subtitle: 'Choose all that apply.',
            items: healthHazardOptions,
            selectedItems: _selectedHazards,
            onChanged: _updateHazards,
          ),
          _buildRadioGroup(
            title: '7. Mayroon bang sariling palikuran?',
            options: healthOwnToiletOptions,
            value: _selectedOwnToilet,
            onChanged: (String? value) {
              setState(() => _selectedOwnToilet = value);
            },
          ),
          _buildRadioGroup(
            title: '8. Saan gawa ang bahay na tinitirahan?',
            options: healthHouseMaterialOptions,
            value: _selectedHouseMaterial,
            onChanged: (String? value) {
              setState(() => _selectedHouseMaterial = value);
            },
          ),
          _buildRadioGroup(
            title: '9. Mayroon bang kuryente sa bahay?',
            options: healthMeronWalaOptions,
            value: _selectedHaveElectricity,
            onChanged: (String? value) {
              setState(() {
                _selectedHaveElectricity = value;
                if (value != 'Meron') {
                  _selectedElectricityMeterType = null;
                }
              });
            },
          ),
          if (_showElectricityMeterType)
            _buildRadioGroup(
              title: '9.1 Kung meron, kayo ba ay may sariling',
              options: healthElectricityMeterOptions,
              value: _selectedElectricityMeterType,
              onChanged: (String? value) {
                setState(() => _selectedElectricityMeterType = value);
              },
            ),
          _buildRadioGroup(
            title:
                '10. Mayroon bang sariling suplay ng tubig sa iyong tinitirahan?',
            options: healthMeronWalaOptions,
            value: _selectedHaveWaterSupply,
            onChanged: (String? value) {
              setState(() {
                _selectedHaveWaterSupply = value;
                if (value != 'Meron') {
                  _selectedWaterSource = null;
                  _waterSourceOtherController.clear();
                }
              });
            },
          ),
          if (_showWaterSource)
            _buildRadioGroup(
              title: '10.1 Kung meron, saan nagmumula ang tubig?',
              options: healthWaterSourceOptions,
              value: _selectedWaterSource,
              onChanged: (String? value) {
                setState(() {
                  _selectedWaterSource = value;
                  if (value != 'Iba pa') {
                    _waterSourceOtherController.clear();
                  }
                });
              },
              showTextField: _showWaterSourceOtherField,
              textFieldController: _waterSourceOtherController,
              textFieldLabel: 'Iba pa, pakilagay',
              textFieldCapitalization: TextCapitalization.sentences,
            ),
          _buildRadioGroup(
            title: '11. Mayroon bang internet sa bahay?',
            options: healthMeronWalaOptions,
            value: _selectedHaveInternet,
            onChanged: (String? value) {
              setState(() => _selectedHaveInternet = value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyStep() {
    return Column(
      children: <Widget>[
        HealthSection(
          title: 'Household Roles',
          subtitle:
              'Head of household, spouse status, and child count questions',
          icon: Icons.groups_outlined,
          child: Column(
            children: <Widget>[
              _buildRadioGroup(
                title: '1. Ikaw ba ang household head?',
                options: healthYesNoOptions,
                value: _selectedHouseholdHead,
                onChanged: (String? value) {
                  setState(() => _selectedHouseholdHead = value);
                },
              ),
              _buildRadioGroup(
                title: '2. Ikaw ba ang family head?',
                options: healthYesNoOptions,
                value: _selectedFamilyHead,
                onChanged: (String? value) {
                  setState(() => _selectedFamilyHead = value);
                },
              ),
              _buildRadioGroup(
                title: '3. Ikaw ba ay may asawa?',
                options: healthMeronWalaOptions,
                value: _selectedHasSpouse,
                onChanged: (String? value) {
                  setState(() {
                    _selectedHasSpouse = value;
                    if (value != 'Meron') {
                      _spouseNameController.clear();
                      _selectedSpouseStatus = null;
                    }
                  });
                },
              ),
              if (_showSpouseFields) ...<Widget>[
                _buildFieldCard(
                  child: _buildTextField(
                    controller: _spouseNameController,
                    label: '3.1 Pangalan ng asawa',
                    hintText: 'Pangalan ng asawa',
                    formFontSize: 15,
                    formTextColor: Colors.grey.shade700,
                    formFontWeight: FontWeight.w600,
                    margin: EdgeInsets.zero,
                  ),
                ),
                _buildRadioGroup(
                  title: '3.2 Kayo ba ay:',
                  options: healthSpouseStatusOptions,
                  value: _selectedSpouseStatus,
                  onChanged: (String? value) {
                    setState(() => _selectedSpouseStatus = value);
                  },
                ),
              ],
              _buildFieldCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomText(
                      title: '4. Ilan ang iyong anak?',
                      fontSize: 15,
                      textColor: Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _children0To3Controller,
                            label: '0-3 YEARS OLD',
                            hintText: 'Ilan',
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 3,
                            textCapitalization: TextCapitalization.none,
                          ),
                        ),
                        Gap(10),
                        Expanded(
                          child: _buildTextField(
                            controller: _children4To12Controller,
                            label: '4-12 YEARS OLD',
                            hintText: 'Ilan',
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 3,
                            textCapitalization: TextCapitalization.none,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _children13To17Controller,
                            label: '13-17 YEARS OLD',
                            hintText: 'Ilan',
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 3,
                            textCapitalization: TextCapitalization.none,
                          ),
                        ),
                        Gap(10),
                        Expanded(
                          child: _buildTextField(
                            controller: _children18UpController,
                            label: '18 YEARS OLD PATAAS',
                            hintText: 'Ilan',
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 3,
                            textCapitalization: TextCapitalization.none,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IgnorePointer(
                ignoring: !_showPregnancyQuestion,
                child: Opacity(
                  opacity: _showPregnancyQuestion ? 1 : 0.6,
                  child: _buildRadioGroup(
                    title: '5. Mayroon bang ipinagbubuntis?',
                    options: healthMeronWalaOptions,
                    value: _showPregnancyQuestion ? _selectedIsPregnant : null,
                    onChanged: (String? value) {
                      setState(() => _selectedIsPregnant = value);
                    },
                  ),
                ),
              ),
              _buildRadioGroup(
                title: '6. Mayroon bang OFW sa pamilya?',
                options: healthMeronWalaOptions,
                value: _selectedHaveOfw,
                onChanged: (String? value) {
                  setState(() => _selectedHaveOfw = value);
                },
              ),
            ],
          ),
        ),
        _buildFamilyMembersSection(),
        HealthSection(
          title: 'Health and Needs Snapshot',
          subtitle:
              'Serious illness and top household needs from the shortened form',
          icon: Icons.volunteer_activism_outlined,
          margin: const EdgeInsets.only(top: 12),
          child: Column(
            children: <Widget>[
              _buildRadioGroup(
                title:
                    '7. May miyembro ba ng sambahayan na may malubhang karamdaman?',
                options: healthMeronWalaOptions,
                value: _selectedHaveSeriousIllness,
                onChanged: (String? value) {
                  setState(() {
                    _selectedHaveSeriousIllness = value;
                    if (value != 'Meron') {
                      _selectedIllnessTypes = <String>[];
                      _illnessOtherController.clear();
                    }
                  });
                },
              ),
              if (_showIllnessChecklist)
                _buildChecklistCard(
                  title: '7.1 Kung meron, tukuyin:',
                  items: healthIllnessOptions,
                  selectedItems: _selectedIllnessTypes,
                  onChanged: _updateIllnessTypes,
                  trailing: _showIllnessOtherField
                      ? _buildTextField(
                          controller: _illnessOtherController,
                          label: 'Iba pang karamdaman',
                          margin: EdgeInsets.zero,
                        )
                      : null,
                ),
              _buildChecklistCard(
                title:
                    '8. Ano ang mga pangunahing pangangailangan ng sambahayan?',
                subtitle: 'Pumili ng tatlo lamang.',
                items: healthPrimaryNeedOptions,
                selectedItems: _selectedHouseholdNeeds,
                onChanged: _updateHouseholdNeeds,
                trailing: _showNeedsOtherField
                    ? _buildTextField(
                        controller: _needsOtherController,
                        label: 'Iba pang pangangailangan',
                        margin: EdgeInsets.zero,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLivelihoodStep() {
    return Column(
      children: <Widget>[
        HealthSection(
          title: 'Employment Details',
          subtitle:
              'Work, employer, and skilled worker information from section III',
          icon: Icons.work_outline_rounded,
          child: Column(
            children: <Widget>[
              _buildRadioGroup(
                title: '1. Ikaw ba ay may trabaho?',
                options: healthEmploymentStatusOptions,
                value: _selectedEmploymentStatus,
                onChanged: (String? value) {
                  setState(() {
                    _selectedEmploymentStatus = value;
                    if (!_showEmploymentDetails) {
                      _selectedWorkStatus = null;
                      _selectedWorkLocation = null;
                      _positionController.clear();
                      _employerNameController.clear();
                      _employerAddressController.clear();
                    }
                  });
                },
              ),
              IgnorePointer(
                ignoring: !_showEmploymentDetails,
                child: Opacity(
                  opacity: _showEmploymentDetails ? 1 : 0.6,
                  child: Column(
                    children: <Widget>[
                      _buildRadioGroup(
                        title: '1.1 Ano ang katayuan ng iyong trabaho?',
                        options: healthWorkStatusOptions,
                        value: _showEmploymentDetails
                            ? _selectedWorkStatus
                            : null,
                        onChanged: (String? value) {
                          setState(() => _selectedWorkStatus = value);
                        },
                      ),
                      _buildRadioGroup(
                        title: '1.2 Saan ang iyong trabaho?',
                        options: healthWorkLocationOptions,
                        value: _showEmploymentDetails
                            ? _selectedWorkLocation
                            : null,
                        onChanged: (String? value) {
                          setState(() => _selectedWorkLocation = value);
                        },
                      ),
                      _buildFieldCard(
                        child: _buildTextField(
                          controller: _positionController,
                          label: '1.3 Ano ang iyong posisyon',
                          hintText: '',
                          enabled: _showEmploymentDetails,
                          formFontSize: 15,
                          formTextColor: Colors.grey.shade700,
                          formFontWeight: FontWeight.w600,
                          margin: EdgeInsets.zero,
                        ),
                      ),
                      _buildFieldCard(
                        child: _buildTextField(
                          controller: _employerNameController,
                          label: '1.4 Pangalan ng Employer',
                          hintText: '',
                          enabled: _showEmploymentDetails,
                          formFontSize: 15,
                          formTextColor: Colors.grey.shade700,
                          formFontWeight: FontWeight.w600,
                          margin: EdgeInsets.zero,
                        ),
                      ),
                      _buildFieldCard(
                        child: _buildTextField(
                          controller: _employerAddressController,
                          label: '1.5 Address ng Employer',
                          hintText: '',
                          enabled: _showEmploymentDetails,
                          formFontSize: 15,
                          formTextColor: Colors.grey.shade700,
                          formFontWeight: FontWeight.w600,
                          maxLines: 2,
                          margin: EdgeInsets.zero,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildChecklistCard(
                title: '1.6 Para sa mga skilled worker',
                items: healthSkilledWorkerOptions,
                selectedItems: _selectedSkilledWorkerTypes,
                onChanged: _updateSkilledWorkerTypes,
                trailing: _showSkilledWorkerOtherField
                    ? _buildTextField(
                        controller: _skilledWorkerOtherController,
                        label: 'Iba pang skilled worker type',
                        margin: EdgeInsets.zero,
                      )
                    : null,
              ),
            ],
          ),
        ),
        HealthSection(
          title: 'Sector, Aid, and Income',
          subtitle:
              'Primary sector, government support, and monthly income range',
          icon: Icons.account_balance_wallet_outlined,
          margin: const EdgeInsets.only(top: 12),
          child: Column(
            children: <Widget>[
              _buildRadioGroup(
                title: '2. Pangunahing sektor na kinabibilangan',
                options: healthPrimarySectorOptions,
                value: _selectedPrimarySector,
                onChanged: (String? value) {
                  setState(() {
                    _selectedPrimarySector = value;
                    if (value != 'Iba pa' && value != 'Others') {
                      _primarySectorOtherController.clear();
                    }
                    if (!healthSectorRequiresRegistration(value)) {
                      _selectedSectorRegistered = null;
                      _sectorIdNumberController.clear();
                    }
                  });
                },
                showTextField: _showPrimarySectorOtherField,
                textFieldController: _primarySectorOtherController,
                textFieldLabel: 'Iba pa, pakilagay',
                textFieldCapitalization: TextCapitalization.sentences,
              ),
              if (_showSectorRegistration) ...[
                _buildRadioGroup(
                  title: 'Rehistrado ba sa napiling sektor?',
                  options: healthYesNoOptions,
                  value: _selectedSectorRegistered,
                  onChanged: (String? value) {
                    setState(() {
                      _selectedSectorRegistered = value;
                      if (value != 'Oo') {
                        _sectorIdNumberController.clear();
                      }
                    });
                  },
                ),
                if (_showSectorIdNumber)
                  _buildFieldCard(
                    child: _buildTextField(
                      controller: _sectorIdNumberController,
                      label: 'ID number',
                      hintText: 'Enter ID number',
                      formFontSize: 15,
                      formTextColor: Colors.grey.shade700,
                      formFontWeight: FontWeight.w600,
                      margin: EdgeInsets.zero,
                      keyboardType: TextInputType.number,
                    ),
                  ),
              ],
              _buildChecklistCard(
                title: '3. May natatanggap ka bang ayuda mula sa gobyerno?',
                items: healthGovernmentAidOptions,
                selectedItems: _selectedGovernmentAidTypes,
                onChanged: _updateGovernmentAidTypes,
                trailing: _showGovernmentAidOtherField
                    ? _buildTextField(
                        controller: _governmentAidOtherController,
                        label: 'Iba pang ayuda',
                        margin: EdgeInsets.zero,
                      )
                    : null,
              ),
              _buildBottomSheetChecklistCard(
                title: '4. Kasapi ba sa mga sumusunod na organisasyon?',
                items: healthOrganizationOptions,
                selectedItems: _selectedOrganizations,
                onChanged: _updateOrganizations,
                trailing: _showOrganizationOtherField
                    ? _buildTextField(
                        controller: _organizationOtherController,
                        label: 'Iba pang organisasyon',
                        margin: EdgeInsets.zero,
                      )
                    : null,
              ),
              _buildRadioGroup(
                title: '5. Kabuuang kita kada buwan:',
                options: healthIncomeRangeOptions,
                value: _selectedMonthlyIncomeRange,
                onChanged: (String? value) {
                  setState(() => _selectedMonthlyIncomeRange = value);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _deleteInitialDraftIfNeeded() async {
    final draftId = healthSubmittedDraftIdForCleanup(
      activeDraftId: _activeDraftId,
      initialDraftId: widget.initialDraftId,
    );
    if (draftId == null) return;

    try {
      final database = await AppDatabaseProvider.getInstance();
      await database.database.delete(
        'survey_form',
        where: 'id = ?',
        whereArgs: [draftId],
      );
      _activeDraftId = null;
      _draftAutosaveController.clearTrackedDraft();
    } catch (e, stackTrace) {
      printDebug('Failed to delete submitted survey draft: $e\n$stackTrace');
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

  bool _hasMeaningfulDraftDataForLocalSave() {
    return canPersistDraftPayload(
      _buildComparableFormData(),
      ignoredKeys: _autosaveIgnoredKeys,
    );
  }

  bool _hasDraftDataForExit() {
    return canSaveHealthExitDraft(
      _buildComparableFormData(),
      ignoredKeys: _autosaveIgnoredKeys,
      requiredKeys: _autosaveRequiredKeys,
    );
  }

  Future<_HealthExitAction?> _showExitDialog() {
    final hasDraftData = _hasDraftDataForExit();
    final isUpdateMode =
        _activeDraftId != null || widget.initialDraftId != null;

    return showDialog<_HealthExitAction>(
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
                    Navigator.of(dialogContext).pop(_HealthExitAction.cancel),
                child: const Text('NO'),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(_HealthExitAction.leave),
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
                  Navigator.of(dialogContext).pop(_HealthExitAction.cancel),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_HealthExitAction.leave),
              child: const Text('NO'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_HealthExitAction.saveDraft),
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
    Navigator.of(context).pop();
  }

  Future<void> _handleExitRequest() async {
    final action = await _showExitDialog();
    if (!mounted || action == null || action == _HealthExitAction.cancel) {
      return;
    }

    if (action == _HealthExitAction.leave) {
      _leaveView();
      return;
    }

    final didSave = await _saveDraftLocallyInternal(
      confirmBeforeSave: false,
      navigateToDashboard: false,
      validateBeforeSave: false,
      showSavedMessage: false,
    );
    if (didSave && mounted) {
      _leaveView();
    }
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

          if (state is PostNoConnectionSurveyState) {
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
          } else if (state is PostSurveyErrorState) {
            final errorMessage = "Failed to submit form!";
            showSnackBarError(context, message: errorMessage);
          } else if (state is PostSurveySuccessState) {
            final successMessage = "Survey submitted successfully.";
            _handleSubmitSuccess(successMessage);
          }
        },
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Scaffold(
            backgroundColor: premiumSurface,
            appBar: appBarWidget2(
              context,
              onTap: _handleExitRequest,
              spans: [
                MyTextSpan(
                  text: 'Profiling',
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                if (_genderLabel.isNotEmpty)
                  MyTextSpan(
                    text: ' - ',
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                MyTextSpan(
                  text: _genderLabel,
                  color: Colors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ],
              iconColor: premiumTextPrimary,
              backgroundColor: Colors.white,
              actions: [
                if (widget.initialDraftId != null)
                  IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: _deleteDraftLocally,
                  ),
                // if (_currentStep == 4 || widget.initialDraftId != null)
                  IconButton(
                    icon: Icon(Icons.save, color: primaryColor),
                    onPressed: _saveDraftLocally,
                  ),
                Gap(10),
              ],
            ),
            body: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: SurveySectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CustomText(
                          title:
                              'Step ${_currentStep + 1} of ${_stepTitles.length}: ${_stepTitles[_currentStep]}',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          textColor: premiumTextPrimary,
                        ),
                        const Gap(12),
                        FormStepIndicator(
                          steps: _stepTitles.length,
                          currentIndex: _currentStep,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: _buildStepContent(),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: SafeArea(
              top: false,
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Row(
                  children: <Widget>[
                    if (_currentStep > 0)
                      Expanded(
                        child: CustomButton(
                          title: 'Back',
                          buttonColor: Colors.white,
                          textColor: primaryColor,
                          borderColor: primaryColor,
                          onTap: _goToPreviousStep,
                        ),
                      ),
                    if (_currentStep > 0) const Gap(12),
                    Expanded(
                      child: CustomButton(
                        title: _isLastStep ? 'Submit Form' : 'Next Section',
                        buttonColor: primaryColor,
                        suffixIcon: Icon(
                          _isLastStep
                              ? Icons.check_circle_outline_rounded
                              : Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        onTap: _isLastStep ? () => _submit() : _goToNextStep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
