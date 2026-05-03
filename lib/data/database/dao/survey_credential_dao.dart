import 'package:floor/floor.dart';

import '../entities/survey_credential_entity.dart';

@dao
abstract class SurveyCredentialDao {
  @Query('SELECT * FROM analytics_app_surveycredential ORDER BY id ASC')
  Future<List<SurveyCredential>> findAll();

  @Query('SELECT * FROM analytics_app_surveycredential WHERE pin_code = :pinCode LIMIT 1')
  Future<SurveyCredential?> findByPinCode(String pinCode);

  @Query('SELECT * FROM analytics_app_surveycredential WHERE username = :username LIMIT 1')
  Future<SurveyCredential?> findByUsername(String username);

  @Query('SELECT COUNT(*) FROM analytics_app_surveycredential')
  Future<int?> countAll();

  @Query('DELETE FROM analytics_app_surveycredential')
  Future<void> clearAll();

  @insert
  Future<void> insertCredential(SurveyCredential credential);

  @insert
  Future<void> insertAll(List<SurveyCredential> items);
}
