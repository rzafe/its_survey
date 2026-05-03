class AppVersion {
  final int? id;
  final String? osType;
  final String? version;
  final String? url;
  final String? dateCreated;
  final String? dateModified;

  AppVersion({
    this.id,
    this.osType,
    this.version,
    this.url,
    this.dateCreated,
    this.dateModified,
  });

  factory AppVersion.fromJson(Map<String, dynamic> json) {
    return AppVersion(
      id: json['id'] as int?,
      osType: json['os_type'] as String?,
      version: json['version'] as String?,
      url: json['url'] as String?,
      dateCreated: json['date_created'] as String?,
      dateModified: json['date_modified'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'os_type': osType,
      'version': version,
      'url': url,
      'date_created': dateCreated,
      'date_modified': dateModified,
    };
  }

  @override
  String toString() {
    return 'AppVersion{id: $id, osType: $osType, version: $version, url: $url, dateCreated: $dateCreated, dateModified: $dateModified}';
  }

  AppVersion copyWith({
    int? id,
    String? osType,
    String? version,
    String? url,
    String? dateCreated,
    String? dateModified,
  }) {
    return AppVersion(
      id: id ?? this.id,
      osType: osType ?? this.osType,
      version: version ?? this.version,
      url: url ?? this.url,
      dateCreated: dateCreated ?? this.dateCreated,
      dateModified: dateModified ?? this.dateModified,
    );
  }
}