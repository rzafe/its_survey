class SyncSurvey {
  int? id;
  int? surveyId;
  int? credentialId;
  String? userName;
  String? deviceId;
  String? deviceName;
  String? dateCreated;
  String? dateModified;
  Household? household;

  SyncSurvey({
    this.id,
    this.surveyId,
    this.credentialId,
    this.userName,
    this.deviceId,
    this.deviceName,
    this.dateCreated,
    this.dateModified,
    this.household,
  });

  factory SyncSurvey.fromJson(Map<String, dynamic> json) {
    return SyncSurvey(
      id: json['id'],
      surveyId: json['survey_id'],
      credentialId: json['credential_id'],
      userName: json['user_name'],
      deviceId: json['device_id'],
      deviceName: json['device_name'],
      dateCreated: json['date_created'],
      dateModified: json['date_modified'],
      household: json['household'] != null
          ? Household.fromJson(json['household'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'survey_id': surveyId,
      'credential_id': credentialId,
      'user_name': userName,
      'device_id': deviceId,
      'device_name': deviceName,
      'date_created': dateCreated,
      'date_modified': dateModified,
      'household': household?.toJson(),
    };
  }

  @override
  String toString() {
    return 'SyncSurvey{id: $id, surveyId: $surveyId, credentialId: $credentialId, userName: $userName, deviceId: $deviceId, deviceName: $deviceName, dateCreated: $dateCreated, dateModified: $dateModified, household: $household}';
  }
}

/// ----------------------------------------------------------------------------
class Household {
  int? id;
  String? householdCode;
  String? respondentName;
  String? firstName;
  String? middleName;
  String? lastName;
  String? suffix;
  String? householdHeadName;
  String? gender;
  String? birthdate;
  int? age;
  String? emailAddress;
  String? mobileNumber;
  String? remarks;
  String? dateCreated;
  String? dateModified;

  Household({
    this.id,
    this.householdCode,
    this.respondentName,
    this.firstName,
    this.middleName,
    this.lastName,
    this.suffix,
    this.householdHeadName,
    this.gender,
    this.birthdate,
    this.age,
    this.emailAddress,
    this.mobileNumber,
    this.remarks,
    this.dateCreated,
    this.dateModified,
  });

  factory Household.fromJson(Map<String, dynamic> json) {
    return Household(
      id: json['id'],
      householdCode: json['household_code'],
      respondentName: json['respondent_name'],
      firstName: json['first_name'],
      middleName: json['middle_name'],
      lastName: json['last_name'],
      suffix: json['suffix'],
      householdHeadName: json['household_head_name'],
      gender: json['gender'],
      birthdate: json['birthdate'],
      age: json['age'],
      emailAddress: json['email_address'],
      mobileNumber: json['mobile_number'],
      remarks: json['remarks'],
      dateCreated: json['date_created'],
      dateModified: json['date_modified'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'household_code': householdCode,
      'respondent_name': respondentName,
      'first_name': firstName,
      'middle_name': middleName,
      'last_name': lastName,
      'suffix': suffix,
      'household_head_name': householdHeadName,
      'gender': gender,
      'birthdate': birthdate,
      'age': age,
      'email_address': emailAddress,
      'mobile_number': mobileNumber,
      'remarks': remarks,
      'date_created': dateCreated,
      'date_modified': dateModified,
    };
  }

  @override
  String toString() {
    return 'Household{id: $id, householdCode: $householdCode, respondentName: $respondentName, firstName: $firstName, middleName: $middleName, lastName: $lastName, suffix: $suffix, householdHeadName: $householdHeadName, gender: $gender, birthdate: $birthdate, age: $age, emailAddress: $emailAddress, mobileNumber: $mobileNumber, remarks: $remarks, dateCreated: $dateCreated, dateModified: $dateModified}';
  }
}