class UserCredential {
  final int? id;
  final String? username;
  final String? pinCode;
  final String? name;
  final String? referenceNumber;
  final String? email;
  final String? tabletAssigned;

  UserCredential({
    this.id,
    this.username,
    this.pinCode,
    this.name,
    this.referenceNumber,
    this.email,
    this.tabletAssigned,
  });

  factory UserCredential.fromJson(Map<String, dynamic> json) {
    return UserCredential(
      id: json['id'],
      username: json['username'],
      pinCode: json['pin_code'],
      name: json['name'],
      referenceNumber: json['reference_number'],
      email: json['email'],
      tabletAssigned: json['tablet_assigned'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'pin_code': pinCode,
      'name': name,
      'reference_number': referenceNumber,
      'email': email,
      'tablet_assigned': tabletAssigned,
    };
  }

  @override
  String toString() {
    return 'UserCredential{id: $id, username: $username, pinCode: $pinCode, name: $name, referenceNumber: $referenceNumber, email: $email, tabletAssigned: $tabletAssigned}';
  }

  UserCredential copyWith({
    int? id,
    String? username,
    String? pinCode,
    String? name,
    String? referenceNumber,
    String? email,
    String? tabletAssigned,
  }) {
    return UserCredential(
      id: id ?? this.id,
      username: username ?? this.username,
      pinCode: pinCode ?? this.pinCode,
      name: name ?? this.name,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      email: email ?? this.email,
      tabletAssigned: tabletAssigned ?? this.tabletAssigned,
    );
  }
}