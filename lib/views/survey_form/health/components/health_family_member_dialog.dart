import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';

import '../../../../utilities/_utils.dart';
import '../../../widgets/_widget.dart';
import '_components.dart';

Future<Map<String, dynamic>?> showHealthFamilyMemberDialog(
  BuildContext context, {
  Map<String, dynamic>? initialData,
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _HealthFamilyMemberDialog(initialData: initialData),
  );
}

/// ----------------------------------------------------------------------------
class _HealthFamilyMemberDialog extends StatefulWidget {
  const _HealthFamilyMemberDialog({required this.initialData});

  final Map<String, dynamic>? initialData;

  @override
  State<_HealthFamilyMemberDialog> createState() =>
      _HealthFamilyMemberDialogState();
}

class _HealthFamilyMemberDialogState
    extends State<_HealthFamilyMemberDialog> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _middleNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _birthdateController;
  late final TextEditingController _ageController;
  late final TextEditingController _relationshipWithHHOtherController;
  late final TextEditingController _occupationController;
  late final TextEditingController _emailController;
  late final TextEditingController _mobileNumberController;
  late final TextEditingController _birthPlaceController;
  late final TextEditingController _elemSchoolNameController;
  late final TextEditingController _alsElemSchoolNameController;
  late final TextEditingController _highSchoolNameController;
  late final TextEditingController _alsSecondarySchoolNameController;
  late final TextEditingController _collegeCourseController;
  late final TextEditingController _collegeSchoolNameController;
  late final TextEditingController _validGovernmentIdOtherController;
  late final TextEditingController _governmentIdNumberController;
  late final TextEditingController _primarySectorOtherController;
  late final TextEditingController _sectorIdNumberController;
  late final TextEditingController _organizationOtherController;
  late final TextEditingController _religionOtherController;

  String? _selectedGender;
  String? _selectedIsLgbtqia;
  String? _selectedCivilStatus;
  String? _selectedRelationshipWithHH;
  String? _selectedIsHouseholdHead;
  String? _selectedIsFamilyHead;
  String? _selectedEthnicity;
  String? _selectedReligion;
  String? _selectedValidGovId;
  String? _selectedHighestEducAttain;
  String? _selectedSchoolingStatus;
  String? _selectedEmploymentStatus;
  String? _selectedPrimarySector;
  String? _selectedSectorRegistered;

  String? _selectedIsRegisteredVoter;
  String? _selectedWhereRegisteredVoter;
  String? _selectedMonthlyIncomeRange;
  List<String> _selectedOrganizations = <String>[];
  late final TextEditingController _whereOutsideMarilaoVoterController;

  bool get _showWhereRegisteredVoter => _selectedIsRegisteredVoter == 'Oo';
  bool get _showWhereOutsideMarilaoVoter => _selectedWhereRegisteredVoter == 'Outside Marilao';
  bool get _showGovernmentIdNumberField => _selectedValidGovId != null;
  bool get _showValidGovernmentIdOtherField => _selectedValidGovId == 'Others';
  bool get _showSectorRegistration =>
      healthSectorRequiresRegistration(_selectedPrimarySector);
  bool get _showSectorIdNumber =>
      _showSectorRegistration && _selectedSectorRegistered == 'Oo';
  bool get _showPrimarySectorOtherField =>
      _selectedPrimarySector == 'Iba pa' || _selectedPrimarySector == 'Others';
  bool get _showReligionOtherField =>
      _selectedReligion == 'OTHERS' || _selectedReligion == 'Iba pa';

  bool get _isEditing => widget.initialData != null;
  bool get _showRelationshipWithHHOtherField =>
      _selectedRelationshipWithHH == 'OTHERS';
  bool get _showOrganizationOtherField =>
      _selectedOrganizations.contains('OTHERS') ||
      _selectedOrganizations.contains('Others') ||
      _selectedOrganizations.contains('Iba pa');

  @override
  void initState() {
    super.initState();

    final Map<String, dynamic> initial =
        widget.initialData ?? <String, dynamic>{};
    final String existingRelationship = _readString(
      initial['relationship_with_hh'],
    );
    final String? matchedRelationship = _matchOption(
      healthRelationshipToHouseholdHeadOptions,
      existingRelationship,
    );

    _firstNameController = TextEditingController(
      text: _readString(initial['first_name']),
    );
    _middleNameController = TextEditingController(
      text: _readString(initial['middle_name']),
    );
    _lastNameController = TextEditingController(
      text: _readString(initial['last_name']),
    );
    _birthdateController = TextEditingController(
      text: _readString(initial['birthdate']),
    );
    _ageController = TextEditingController(text: _readString(initial['age']));
    _selectedGender = _matchOption(healthGenderOptions, initial['gender']);
    _selectedIsLgbtqia = _normalizeYesNo(initial['is_lgbtqia']);
    _selectedCivilStatus = _matchOption(
      healthCivilStatusOptions,
      initial['civil_status'],
    );
    _occupationController = TextEditingController(
      text: _readString(initial['occupation']),
    );
    _emailController = TextEditingController(
      text: _readString(initial['email_address']),
    );
    _mobileNumberController = TextEditingController(
      text: _readString(initial['mobile_number']),
    );
    _birthPlaceController = TextEditingController(
      text: _readString(initial['birth_place']),
    );
    _selectedValidGovId = _matchOption(
      healthValidIDOptions,
      initial['valid_gov_id'],
    );
    _validGovernmentIdOtherController = TextEditingController(
      text: _readString(initial['valid_government_id_other']),
    );
    _governmentIdNumberController = TextEditingController(
      text: _readString(initial['government_id_number']),
    );
    _primarySectorOtherController = TextEditingController(
      text: _readString(initial['primary_sector_other']),
    );
    _sectorIdNumberController = TextEditingController(
      text: _readString(initial['sector_id_number']),
    );
    _selectedIsRegisteredVoter = _matchOption(
      healthYesNoOptions,
      initial['is_registered_voter'],
    );
    _selectedWhereRegisteredVoter = _matchOption(
      healthWhereRegisVoterOptions,
      initial['where_registered_voter'],
    );
    _whereOutsideMarilaoVoterController = TextEditingController(
      text: _readString(initial['where_outside_marilao_voter']),
    );
    _selectedHighestEducAttain = _matchOption(
      healthEducationOptions,
      initial['highest_educ_attain'],
    );
    _selectedSchoolingStatus = _matchOption(
      healthSchoolingStatusOptions,
      initial['schooling_status'],
    );
    _selectedEmploymentStatus = _matchOption(
      healthEmploymentStatusOptions,
      initial['employment_status'],
    );
    _selectedPrimarySector = _matchOption(
      healthPrimarySectorOptions,
      initial['primary_sector'],
    );
    _selectedSectorRegistered = _normalizeYesNo(
      initial['sector_registered'],
    );
    _selectedMonthlyIncomeRange = _matchOption(
      healthIncomeRangeOptions,
      initial['monthly_income_range'],
    );
    _elemSchoolNameController = TextEditingController(
      text: _readString(initial['elementary_school_name']),
    );
    _alsElemSchoolNameController = TextEditingController(
      text: _readString(initial['als_elementary_school_name']),
    );
    _highSchoolNameController = TextEditingController(
      text: _readString(initial['highschool_school_name']),
    );
    _alsSecondarySchoolNameController = TextEditingController(
      text: _readString(initial['als_secondary_school_name']),
    );
    _collegeCourseController = TextEditingController(
      text: _readString(initial['college_course']),
    );
    _collegeSchoolNameController = TextEditingController(
      text: _readString(initial['college_school_name']),
    );
    _selectedEthnicity = _matchOption(
      healthEthnicityOptions,
      initial['ethnicity'],
    );
    _selectedReligion = _matchOption(
      healthReligionOptions,
      initial['religion'],
    );
    _religionOtherController = TextEditingController(
      text: _readString(initial['religion_other']),
    );

    _selectedRelationshipWithHH =
        matchedRelationship ??
        (existingRelationship.isNotEmpty ? 'OTHERS' : null);
    _relationshipWithHHOtherController = TextEditingController(
      text: (() {
        final String explicitOther = _readString(
          initial['relationship_with_hh_other'],
        );
        if (explicitOther.isNotEmpty) return explicitOther;
        if (existingRelationship.isNotEmpty && matchedRelationship == null) {
          return existingRelationship;
        }
        return '';
      })(),
    );

    _organizationOtherController = TextEditingController(
      text: _readString(initial['organization_other']),
    );
    _selectedOrganizations = _asStringList(initial['organizations']);

    _selectedIsHouseholdHead = (_normalizeYesNo(initial['is_household_head']));
    _selectedIsFamilyHead = (_normalizeYesNo(initial['is_family_head']));
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _birthdateController.dispose();
    _ageController.dispose();
    _occupationController.dispose();
    _relationshipWithHHOtherController.dispose();
    _emailController.dispose();
    _mobileNumberController.dispose();
    _birthPlaceController.dispose();
    _elemSchoolNameController.dispose();
    _alsElemSchoolNameController.dispose();
    _highSchoolNameController.dispose();
    _alsSecondarySchoolNameController.dispose();
    _collegeCourseController.dispose();
    _collegeSchoolNameController.dispose();
    _validGovernmentIdOtherController.dispose();
    _governmentIdNumberController.dispose();
    _primarySectorOtherController.dispose();
    _sectorIdNumberController.dispose();
    _organizationOtherController.dispose();
    _religionOtherController.dispose();
    super.dispose();
  }

  List<String> _asStringList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((dynamic item) => item.toString().trim())
          .where((String item) => item.isNotEmpty)
          .toList();
    }
    final String value = _readString(raw);
    return value.isEmpty ? <String>[] : <String>[value];
  }

  String _readString(dynamic value) {
    return (value ?? '').toString().trim();
  }

  String? _matchOption(List<String> options, dynamic rawValue) {
    final String raw = _readString(rawValue);
    if (raw.isEmpty) return null;

    for (final String option in options) {
      if (option.toLowerCase() == raw.toLowerCase()) {
        return option;
      }
    }
    return null;
  }

  String? _normalizeYesNo(dynamic rawValue) {
    final String raw = _readString(rawValue).toLowerCase();
    if (raw.isEmpty) return null;
    if (<String>{'1', 'true', 'yes', 'oo', 'y'}.contains(raw)) return 'Oo';
    if (<String>{'0', 'false', 'no', 'hindi', 'n'}.contains(raw)) {
      return 'Hindi';
    }
    return null;
  }

  Future<void> _pickBirthdate() async {
    final DateTime? selectedDate = await callCalendar(context);
    if (selectedDate == null || !mounted) return;

    setState(() {
      _birthdateController.text = formatDate3(selectedDate);
      _ageController.text = calculateAge(selectedDate);
    });
  }

  void _saveMember() {
    final String firstName = _firstNameController.text.trim();
    final String lastName = _lastNameController.text.trim();
    final String dob = _birthdateController.text.trim();
    final String age = _ageController.text.trim();
    final String relationshipWithHHOther = _showRelationshipWithHHOtherField
        ? _relationshipWithHHOtherController.text.trim()
        : (_selectedRelationshipWithHH ?? '');

    if (firstName.isEmpty) {
      showToastError(message: 'Please enter the first name.');
      return;
    }
    if (lastName.isEmpty) {
      showToastError(message: 'Please enter the last name.');
      return;
    }
    if (dob.isEmpty) {
      showToastError(message: 'Please enter the birthdate.');
      return;
    }
    if (age.isEmpty) {
      showToastError(message: 'Please enter the age.');
      return;
    }
    if (_selectedGender == null) {
      showToastError(message: 'Please select the gender.');
      return;
    }
    if (_selectedIsHouseholdHead == null) {
      showToastError(message: 'Please select are you household head.');
      return;
    }
    if (_selectedIsFamilyHead == null) {
      showToastError(message: 'Please select are you family head.');
      return;
    }
    if (_selectedRelationshipWithHH == null) {
      showToastError(
        message: 'Please select the relationship to household head.',
      );
      return;
    }
    if (_showRelationshipWithHHOtherField && relationshipWithHHOther.isEmpty) {
      showToastError(
        message: 'Please specify the relationship to household head.',
      );
      return;
    }

    final String memberId =
        _readString(
          widget.initialData?['id'] ?? widget.initialData?['member_id'],
        ).isNotEmpty
        ? _readString(
            widget.initialData?['id'] ?? widget.initialData?['member_id'],
          )
        : 'member_${DateTime.now().microsecondsSinceEpoch}';

    Navigator.of(context).pop(<String, dynamic>{
      'id': memberId,
      'member_id': memberId,
      'first_name': firstName,
      'middle_name': _middleNameController.text.trim(),
      'last_name': lastName,
      'birthdate': _birthdateController.text.trim(),
      'age': age,
      'gender': _selectedGender,
      'is_lgbtqia': _selectedIsLgbtqia,
      'is_household_head': _selectedIsHouseholdHead,
      'is_family_head': _selectedIsFamilyHead,
      'relationship_with_hh': _selectedRelationshipWithHH,
      'relationship_with_hh_other': _relationshipWithHHOtherController.text
          .trim(),
      'email_address': _emailController.text.trim(),
      'mobile_number': _mobileNumberController.text.trim(),
      'civil_status': _selectedCivilStatus,
      'birth_place': _birthPlaceController.text.trim(),
      'citizenship': '',
      'ethnicity': _selectedEthnicity,
      'religion': _selectedReligion,
      'religion_other': _religionOtherController.text.trim(),
      'valid_gov_id': _selectedValidGovId,
      'valid_government_id_other': _validGovernmentIdOtherController.text.trim(),
      'government_id_number': _governmentIdNumberController.text.trim(),
      'occupation': _occupationController.text.trim(),
      'employment_status': _selectedEmploymentStatus,
      'primary_sector': _selectedPrimarySector,
      'primary_sector_other': _primarySectorOtherController.text.trim(),
      'sector_registered': _selectedSectorRegistered,
      'sector_id_number': _sectorIdNumberController.text.trim(),
      'organizations': _selectedOrganizations,
      'organization_other': _organizationOtherController.text.trim(),
      'monthly_income_range': _selectedMonthlyIncomeRange,
      'is_registered_voter': _selectedIsRegisteredVoter,
      'where_registered_voter': _selectedWhereRegisteredVoter,
      'where_outside_marilao_voter': _whereOutsideMarilaoVoterController.text
          .trim(),
      'highest_educ_attain': _selectedHighestEducAttain,
      'schooling_status': _selectedSchoolingStatus,
      'elementary_school_name': _elemSchoolNameController.text.trim(),
      'als_elementary_school_name': _alsElemSchoolNameController.text.trim(),
      'highschool_school_name': _highSchoolNameController.text.trim(),
      'als_secondary_school_name': _alsSecondarySchoolNameController.text.trim(),
      'college_course': _collegeCourseController.text.trim(),
      'college_school_name': _collegeSchoolNameController.text.trim(),
    });
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hintText,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.words,
    bool readOnly = false,
    bool enabled = true,
    int? maxLength,
    EdgeInsets? margin,
    VoidCallback? onTap,
  }) {
    return CustomTextField(
      controller: controller,
      formLabel: label,
      formFontSize: 13,
      formTextColor: premiumTextPrimary,
      formFontWeight: FontWeight.w600,
      hintText: hintText ?? label,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textCapitalization: textCapitalization,
      readOnly: readOnly,
      enabled: enabled,
      maxLength: maxLength,
      margin: margin ?? EdgeInsets.zero,
      suffixIcon: onTap == null ? null : const SuffixDateIcon(),
      onTap: onTap,
    );
  }

  Widget _buildDropdownField({
    required String label,
    required List<String> items,
    required String? value,
    required ValueChanged<String?> onChanged,
    String? hint,
    EdgeInsets? margin,
  }) {
    return FormDefaultPicker(
      formLabel: label,
      formFontSize: 13,
      formTextColor: premiumTextPrimary,
      formFontWeight: FontWeight.w600,
      item: items,
      value: value,
      hint: hint ?? 'Select $label',
      isHideDropdownSearchData: true,
      buttonStylePadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 3,
      ),
      margin: margin ?? EdgeInsets.zero,
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final int selectedEducIndex = _selectedHighestEducAttain != null
        ? healthEducationOptions.indexOf(_selectedHighestEducAttain!)
        : -1;

    final bool showElementary = selectedEducIndex >= 9
        ? false
        : selectedEducIndex >= 1;
    final bool showALSElementary = selectedEducIndex >= 9
        ? false
        : selectedEducIndex >= 3;
    final bool showHighSchool = selectedEducIndex >= 9
        ? false
        : selectedEducIndex >= 5;
    final bool showALSSecondary = selectedEducIndex >= 9
        ? false
        : selectedEducIndex >= 7;
    final bool showCollege = selectedEducIndex >= 9;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CustomText(
                        title: _isEditing
                            ? 'Edit Family Member'
                            : 'Add Family Member',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        textColor: premiumTextPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      splashRadius: 20,
                    ),
                  ],
                ),
                CustomText(
                  title:
                      'Save one family member at a time. Entries stay temporary until you save the draft or submit the form.',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  textColor: premiumTextSecondary,
                ),
                _buildTextField(
                  controller: _firstNameController,
                  label: 'First Name',
                  margin: EdgeInsets.only(top: 16),
                ),
                _buildTextField(
                  controller: _middleNameController,
                  label: 'Middle Name (Optional)',
                  margin: EdgeInsets.only(top: 12),
                ),
                _buildTextField(
                  controller: _lastNameController,
                  label: 'Last Name',
                  margin: EdgeInsets.only(top: 12),
                ),
                _buildTextField(
                  controller: _birthdateController,
                  label: 'Birthdate',
                  hintText: 'Select birthdate',
                  readOnly: true,
                  margin: EdgeInsets.only(top: 12),
                  onTap: _pickBirthdate,
                ),
                _buildTextField(
                  controller: _ageController,
                  label: 'Age',
                  hintText: 'Enter age',
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  textCapitalization: TextCapitalization.none,
                  maxLength: 3,
                  readOnly: true,
                  enabled: false,
                  margin: EdgeInsets.only(top: 12),
                ),
                _buildDropdownField(
                  label: 'Sex',
                  items: healthGenderOptions,
                  value: _selectedGender,
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedGender = value);
                  },
                ),
                DynamicRadioGroup(
                  title: 'Kabilang ka ba sa LGBTQIA+?',
                  options: healthYesNoOptions,
                  initialValue: _selectedIsLgbtqia,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedIsLgbtqia = value);
                  },
                ),

                CustomDivider(margin: EdgeInsets.symmetric(vertical: 10)),

                DynamicRadioGroup(
                  title: 'Ikaw ba ang household head?',
                  options: healthYesNoOptions,
                  initialValue: _selectedIsHouseholdHead,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 0),
                  onChanged: (String? value) {
                    setState(() => _selectedIsHouseholdHead = value);
                  },
                ),
                DynamicRadioGroup(
                  title: 'Ikaw ba ang family head?',
                  options: healthYesNoOptions,
                  initialValue: _selectedIsFamilyHead,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedIsFamilyHead = value);
                  },
                ),
                _buildDropdownField(
                  label: 'Relationship to Household Head',
                  hint: '',
                  items: healthRelationshipToHouseholdHeadOptions,
                  value: _selectedRelationshipWithHH,
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() {
                      _selectedRelationshipWithHH = value;
                      if (value != 'OTHERS') {
                        _relationshipWithHHOtherController.clear();
                      }
                    });
                  },
                ),
                if (_showRelationshipWithHHOtherField) ...<Widget>[
                  _buildTextField(
                    controller: _relationshipWithHHOtherController,
                    label: 'Specify Relationship to Household Head',
                    hintText: '',
                    margin: EdgeInsets.only(top: 12),
                  ),
                ],

                CustomDivider(margin: EdgeInsets.symmetric(vertical: 10)),

                _buildTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  hintText: 'example@email.com',
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  margin: EdgeInsets.only(top: 0),
                ),
                _buildTextField(
                  controller: _mobileNumberController,
                  label: 'Mobile Number',
                  hintText: '09XXXXXXXXX',
                  keyboardType: TextInputType.number,
                  maxLength: 11,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  margin: EdgeInsets.only(top: 12),
                ),
                _buildDropdownField(
                  label: 'Civil Status',
                  items: healthCivilStatusOptions,
                  value: _selectedCivilStatus,
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedCivilStatus = value);
                  },
                  hint: 'Select Civil Status',
                ),
                _buildTextField(
                  controller: _birthPlaceController,
                  label: 'Birth Place',
                  margin: EdgeInsets.only(top: 12),
                ),
                _buildDropdownField(
                  label: 'Ethnicity',
                  items: healthEthnicityOptions,
                  value: _selectedEthnicity,
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedEthnicity = value);
                  },
                  hint: 'Select Ethnicity',
                ),
                _buildDropdownField(
                  label: 'Religion',
                  items: healthReligionOptions,
                  value: _selectedReligion,
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() {
                      _selectedReligion = value;
                      if (value != 'OTHERS' && value != 'Iba pa') {
                        _religionOtherController.clear();
                      }
                    });
                  },
                  hint: 'Select Religion',
                ),
                if (_showReligionOtherField)
                  _buildTextField(
                    controller: _religionOtherController,
                    label: 'Other Religion',
                    hintText: 'Please specify',
                    textCapitalization: TextCapitalization.sentences,
                    margin: const EdgeInsets.only(top: 12),
                  ),
                _buildDropdownField(
                  label: 'Valid Government ID',
                  items: healthValidIDOptions,
                  value: _selectedValidGovId,
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() {
                      _selectedValidGovId = value;
                      _governmentIdNumberController.clear();
                      if (value != 'Others') {
                        _validGovernmentIdOtherController.clear();
                      }
                    });
                  },
                  hint: 'Select Valid Government ID',
                ),
                if (_showValidGovernmentIdOtherField)
                  _buildTextField(
                    controller: _validGovernmentIdOtherController,
                    label: 'Other Valid Government ID',
                    hintText: 'Please specify',
                    textCapitalization: TextCapitalization.sentences,
                    margin: const EdgeInsets.only(top: 12),
                  ),
                if (_showGovernmentIdNumberField)
                  _buildTextField(
                    controller: _governmentIdNumberController,
                    label: 'Government ID Number',
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    margin: const EdgeInsets.only(top: 12),
                  ),

                CustomDivider(margin: EdgeInsets.symmetric(vertical: 10)),

                CustomText(
                  title: 'VOTER REGISTRATION STATUS & DETAILS',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  textColor: premiumTextPrimary,
                ),
                DynamicRadioGroup(
                  title: 'Ikaw ba ay isang rehistradong botante?',
                  options: healthYesNoOptions,
                  initialValue: _selectedIsRegisteredVoter,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() {
                      _selectedIsRegisteredVoter = value;
                      _selectedWhereRegisteredVoter = null;
                      _whereOutsideMarilaoVoterController.clear();
                    });
                  },
                ),
                if (_showWhereRegisteredVoter) ...[
                  DynamicRadioGroup(
                    title: 'Kung oo, saan ka rehistrado bilang botante?',
                    options: healthWhereRegisVoterOptions,
                    initialValue: _selectedWhereRegisteredVoter,
                    backgroundColor: Colors.grey.shade50,
                    borderColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    margin: EdgeInsets.only(top: 12),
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
                      margin: EdgeInsets.only(top: 12),
                    ),
                ],

                CustomDivider(margin: EdgeInsets.symmetric(vertical: 10)),

                /// Education --------------------------------------------------
                CustomText(
                  title: 'EDUCATIONAL BACKGROUND',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  textColor: premiumTextPrimary,
                ),
                _buildDropdownField(
                  label: 'Highest Educational Background',
                  items: healthEducationOptions,
                  value: _selectedHighestEducAttain,
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() {
                      _selectedHighestEducAttain = value;
                      final int index = value == null
                          ? -1
                          : healthEducationOptions.indexOf(value);
                      if (index >= 9) {
                        _collegeCourseController.clear();
                        _collegeSchoolNameController.clear();
                        _alsSecondarySchoolNameController.clear();
                        _highSchoolNameController.clear();
                        _alsElemSchoolNameController.clear();
                        _elemSchoolNameController.clear();
                      }
                      if (index <= 6) {
                        _alsSecondarySchoolNameController.clear();
                      }
                      if (index <= 4) {
                        _highSchoolNameController.clear();
                      }
                      if (index <= 2) {
                        _alsElemSchoolNameController.clear();
                      }
                      if (index <= 0) {
                        _elemSchoolNameController.clear();
                      }
                    });
                  },
                  hint: '',
                ),
                DynamicRadioGroup(
                  title: '',
                  options: healthSchoolingStatusOptions,
                  initialValue: _selectedSchoolingStatus,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedSchoolingStatus = value);
                  },
                ),
                if (showElementary)
                  _buildTextField(
                    controller: _elemSchoolNameController,
                    label: 'Elementary School Name',
                    hintText: 'Elementary School Name',
                    margin: EdgeInsets.only(top: 12),
                  ),
                if (showALSElementary)
                  _buildTextField(
                    controller: _alsElemSchoolNameController,
                    label: 'ALS Elementary School Name',
                    hintText: 'ALS Elementary School Name',
                    margin: EdgeInsets.only(top: 12),
                  ),
                if (showHighSchool)
                  _buildTextField(
                    controller: _highSchoolNameController,
                    label: 'Highschool School Name',
                    hintText: 'Highschool School Name',
                    margin: EdgeInsets.only(top: 12),
                  ),
                if (showALSSecondary)
                  _buildTextField(
                    controller: _alsSecondarySchoolNameController,
                    label: 'ALS Secondary School Name',
                    hintText: 'ALS Secondary School Name',
                    margin: EdgeInsets.only(top: 12),
                  ),
                if (showCollege) ...[
                  _buildTextField(
                    controller: _collegeCourseController,
                    label: 'College/Course',
                    hintText: 'College/Course',
                    margin: EdgeInsets.only(top: 12),
                  ),
                  _buildTextField(
                    controller: _collegeSchoolNameController,
                    label: 'College School Name',
                    hintText: 'College School Name',
                    margin: EdgeInsets.only(top: 12),
                  ),
                ],

                CustomDivider(margin: EdgeInsets.symmetric(vertical: 10)),

                /// Financial and Livelihood -----------------------------------
                CustomText(
                  title: 'FINANCIAL AND LIVELIHOOD',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  textColor: premiumTextPrimary,
                ),

                _buildTextField(
                  controller: _occupationController,
                  label: 'Occupation',
                  hintText: 'Occupation',
                  margin: EdgeInsets.only(top: 12),
                ),

                DynamicRadioGroup(
                  title: 'Ikaw ba ay may trabaho?',
                  options: healthEmploymentStatusOptions,
                  initialValue: _selectedEmploymentStatus,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedEmploymentStatus = value);
                  },
                ),

                DynamicRadioGroup(
                  title: 'Pangunahing sektor na kinabibilangan',
                  options: healthPrimarySectorOptions,
                  initialValue: _selectedPrimarySector,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 12),
                  bottomWidget: _showPrimarySectorOtherField
                      ? _buildTextField(
                          controller: _primarySectorOtherController,
                          label: 'Iba pa, pakilagay',
                          textCapitalization: TextCapitalization.sentences,
                          margin: const EdgeInsets.only(top: 12),
                        )
                      : null,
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
                ),
                if (_showSectorRegistration) ...[
                  DynamicRadioGroup(
                    title: 'Rehistrado ba sa napiling sektor?',
                    options: healthYesNoOptions,
                    initialValue: _selectedSectorRegistered,
                    backgroundColor: Colors.grey.shade50,
                    borderColor: Colors.grey.shade300,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    margin: EdgeInsets.only(top: 12),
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
                    _buildTextField(
                      controller: _sectorIdNumberController,
                      label: 'ID number',
                      hintText: 'Enter ID number',
                      margin: const EdgeInsets.only(top: 12),
                      keyboardType: TextInputType.number,
                    ),
                ],

                _buildBottomSheetChecklistCard(
                  title: 'Kasapi ba sa mga sumusunod na organisasyon?',
                  items: healthOrganizationOptions,
                  selectedItems: _selectedOrganizations,
                  onChanged: (dynamic values) {
                    setState(() {
                      _selectedOrganizations = values as List<String>;
                      if (!_showOrganizationOtherField) {
                        _organizationOtherController.clear();
                      }
                    });
                  },
                  trailing: _showOrganizationOtherField
                      ? _buildTextField(
                          controller: _organizationOtherController,
                          label: 'Iba pang organisasyon',
                          margin: EdgeInsets.zero,
                        )
                      : null,
                ),

                DynamicRadioGroup(
                  title: 'Kabuuang kita kada buwan:',
                  options: healthIncomeRangeOptions,
                  initialValue: _selectedMonthlyIncomeRange,
                  backgroundColor: Colors.grey.shade50,
                  borderColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  margin: EdgeInsets.only(top: 12),
                  onChanged: (String? value) {
                    setState(() => _selectedMonthlyIncomeRange = value);
                  },
                ),

                CustomDivider(margin: EdgeInsets.symmetric(vertical: 10)),

                const Gap(30),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CustomButton(
                        title: 'Cancel',
                        buttonColor: Colors.white,
                        textColor: primaryColor,
                        borderColor: primaryColor,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: CustomButton(
                        title: _isEditing ? 'Update' : 'Save',
                        buttonColor: primaryColor,
                        onTap: _saveMember,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
class _buildChecklistCard extends StatelessWidget {
  const _buildChecklistCard({
    required this.title,
    required this.items,
    required this.selectedItems,
    required this.onChanged,
    this.subtitle,
    this.trailing,
});

  final String title;
  final List<String> items;
  final List<String> selectedItems;
  final ValueChanged<List<String>> onChanged;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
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
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...<Widget>[
            const Gap(4),
            CustomText(
              title: subtitle ?? '',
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
          if (trailing != null) ...<Widget>[const Gap(8), trailing!],
        ],
      ),
    );
  }
}

class _buildBottomSheetChecklistCard extends StatelessWidget {
  const _buildBottomSheetChecklistCard({
    required this.title,
    required this.items,
    required this.selectedItems,
    required this.onChanged,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final List<String> items;
  final List<String> selectedItems;
  final ValueChanged<List<String>> onChanged;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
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
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...<Widget>[
            const Gap(4),
            CustomText(
              title: subtitle!,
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
                          .where((String item) => item
                              .toLowerCase()
                              .contains(searchQuery.toLowerCase()))
                          .toList();

                      return Container(
                        height: MediaQuery.of(context).size.height * 0.75,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                    onPressed: () => Navigator.of(context).pop(),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0),
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Search...',
                                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: Colors.grey.shade400),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: Colors.grey.shade300),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(color: primaryColor),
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
                                  final isSelected = tempSelectedItems.contains(item);
                                  return CheckboxListTile(
                                    title: CustomText(
                                      title: item,
                                      fontSize: 14,
                                      textColor: Colors.grey.shade800,
                                    ),
                                    value: isSelected,
                                    activeColor: primaryColor,
                                    controlAffinity: ListTileControlAffinity.leading,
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
                                onTap: () => Navigator.of(context).pop(tempSelectedItems),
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
                      textColor: selectedItems.isEmpty ? Colors.grey : Colors.black,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                ],
              ),
            ),
          ),
          if (trailing != null) ...<Widget>[const Gap(8), trailing!],
        ],
      ),
    );
  }
}

