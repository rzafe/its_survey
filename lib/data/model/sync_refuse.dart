class SyncRefuse {
  int? id;
  int? refuseId;
  int? credentialId;
  String? userName;
  String? deviceId;
  String? deviceName;
  String? dateCreated;
  String? dateModified;
  Refuse? refuse;

  SyncRefuse({
    this.id,
    this.refuseId,
    this.credentialId,
    this.userName,
    this.deviceId,
    this.deviceName,
    this.dateCreated,
    this.dateModified,
    this.refuse,
  });

  factory SyncRefuse.fromJson(Map<String, dynamic> json) {
    return SyncRefuse(
      id: json['id'],
      refuseId: json['refuse_id'],
      credentialId: json['credential_id'],
      userName: json['user_name'],
      deviceId: json['device_id'],
      deviceName: json['device_name'],
      dateCreated: json['date_created'],
      dateModified: json['date_modified'],
      refuse: json['refuse'] != null
          ? Refuse.fromJson(json['refuse'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'refuse_id': refuseId,
      'credential_id': credentialId,
      'user_name': userName,
      'device_id': deviceId,
      'device_name': deviceName,
      'date_created': dateCreated,
      'date_modified': dateModified,
      'refuse': refuse?.toJson(),
    };
  }

  @override
  String toString() {
    return 'SyncRefuse{id: $id, refuseId: $refuseId, credentialId: $credentialId, userName: $userName, deviceId: $deviceId, deviceName: $deviceName, dateCreated: $dateCreated, dateModified: $dateModified, refuse: $refuse}';
  }
}

/// ----------------------------------------------------------------------------
class Refuse {
  int? id;
  String? surveyStatus;
  String? surveyStatusOthers;
  double? latitude;
  double? longitude;
  String? captureHouse;
  String? remarks;
  String? region;
  String? province;
  String? municipality;
  String? barangay;
  String? houseUnitBlockLotNo;
  String? streetName;
  String? subdivisionVillage;
  String? purokSitio;
  String? dateCreated;
  String? dateModified;

  Refuse({
    this.id,
    this.surveyStatus,
    this.surveyStatusOthers,
    this.latitude,
    this.longitude,
    this.captureHouse,
    this.remarks,
    this.region,
    this.province,
    this.municipality,
    this.barangay,
    this.houseUnitBlockLotNo,
    this.streetName,
    this.subdivisionVillage,
    this.purokSitio,
    this.dateCreated,
    this.dateModified,
  });

  factory Refuse.fromJson(Map<String, dynamic> json) {
    return Refuse(
      id: json['id'],
      surveyStatus: json['survey_status'],
      surveyStatusOthers: json['survey_status_others'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      captureHouse: json['capture_house'],
      remarks: json['remarks'],
      region: json['region'],
      province: json['province'],
      municipality: json['municipality'],
      barangay: json['barangay'],
      houseUnitBlockLotNo: json['house_unit_block_lot_no'],
      streetName: json['street_name'],
      subdivisionVillage: json['subdivision_village'],
      purokSitio: json['purok_sitio'],
      dateCreated: json['date_created'],
      dateModified: json['date_modified'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'survey_status': surveyStatus,
      'survey_status_others': surveyStatusOthers,
      'latitude': latitude,
      'longitude': longitude,
      'capture_house': captureHouse,
      'remarks': remarks,
      'region': region,
      'province': province,
      'municipality': municipality,
      'barangay': barangay,
      'house_unit_block_lot_no': houseUnitBlockLotNo,
      'street_name': streetName,
      'subdivision_village': subdivisionVillage,
      'purok_sitio': purokSitio,
      'date_created': dateCreated,
      'date_modified': dateModified,
    };
  }

  @override
  String toString() {
    return 'Refuse{id: $id, surveyStatus: $surveyStatus, surveyStatusOthers: $surveyStatusOthers, latitude: $latitude, longitude: $longitude, captureHouse: $captureHouse, remarks: $remarks, region: $region, province: $province, municipality: $municipality, barangay: $barangay, houseUnitBlockLotNo: $houseUnitBlockLotNo, streetName: $streetName, subdivisionVillage: $subdivisionVillage, purokSitio: $purokSitio, dateCreated: $dateCreated, dateModified: $dateModified}';
  }
}