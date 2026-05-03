import 'package:floor/floor.dart';

@Entity(tableName: 'analytics_app_surveycredential')
class SurveyCredential {
  @primaryKey
  final int id;

  final String? username;

  @ColumnInfo(name: 'pin_code')
  final String? pinCode;

  @ColumnInfo(name: 'pin_hash')
  final String? pinHash;

  @ColumnInfo(name: 'is_assigned')
  final int? isAssigned;

  @ColumnInfo(name: 'assigned_at')
  final String? assignedAt;

  @ColumnInfo(name: 'created_at')
  final String? createdAt;

  @ColumnInfo(name: 'updated_at')
  final String? updatedAt;

  @ColumnInfo(name: 'assigned_signup_id')
  final int? assignedSignupId;

  SurveyCredential({
    required this.id,
    this.username,
    this.pinCode,
    this.pinHash,
    this.isAssigned,
    this.assignedAt,
    this.createdAt,
    this.updatedAt,
    this.assignedSignupId,
  });
}
