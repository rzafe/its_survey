class Maintenance {
  final int? id;
  final String? title;
  final String? description;
  final String? image;
  final bool? isActive;
  final String? dateCreated;
  final String? dateModified;

  Maintenance({
    this.id,
    this.title,
    this.description,
    this.image,
    this.isActive,
    this.dateCreated,
    this.dateModified,
  });

  factory Maintenance.fromJson(Map<String, dynamic> json) {
    return Maintenance(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      image: json['image'],
      isActive: json['is_active'] != null
          ? json['is_active'] == 1
          : null,
      dateCreated: json['date_created'],
      dateModified: json['date_modified'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'image': image,
      'is_active': isActive != null ? (isActive! ? 1 : 0) : null,
      'date_created': dateCreated,
      'date_modified': dateModified,
    };
  }

  @override
  String toString() {
    return 'Maintenance{id: $id, title: $title, description: $description, image: $image, isActive: $isActive, dateCreated: $dateCreated, dateModified: $dateModified}';
  }
}