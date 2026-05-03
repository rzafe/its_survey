import 'package:floor/floor.dart';

import '../entities/refuse_survey_entity.dart';

@dao
abstract class RefuseSurveyDao {
  @Query('SELECT * FROM refuse_survey ORDER BY id DESC')
  Future<List<RefuseSurvey>> findAllForms();

  @Query('SELECT * FROM refuse_survey WHERE id = :id')
  Future<RefuseSurvey?> findFormById(int id);

  @Query('SELECT COUNT(*) FROM refuse_survey')
  Future<int?> countAll();

  @insert
  Future<void> insertForm(RefuseSurvey form);

  @update
  Future<void> updateForm(RefuseSurvey form);

  @Query('DELETE FROM refuse_survey')
  Future<void> clearAll();
}
