import 'package:floor/floor.dart';

import '../entities/survey_form_entity.dart';

@dao
abstract class SurveyFormDao {
  @Query('SELECT * FROM survey_form ORDER BY id DESC')
  Future<List<SurveyForm>> findAllForms();

  @Query('SELECT * FROM survey_form WHERE id = :id')
  Future<SurveyForm?> findFormById(int id);

  @Query('SELECT COUNT(*) FROM survey_form')
  Future<int?> countAll();

  @insert
  Future<void> insertForm(SurveyForm form);

  @update
  Future<void> updateForm(SurveyForm form);

  @Query('DELETE FROM survey_form')
  Future<void> clearAll();
}
