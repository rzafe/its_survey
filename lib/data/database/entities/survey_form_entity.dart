import 'package:floor/floor.dart';

@Entity(tableName: 'survey_form')
class SurveyForm {
  @primaryKey
  final int id;

  final String formJson;
  final String createdAt;

  SurveyForm({
    required this.id,
    required this.formJson,
    required this.createdAt,
  });

  @override
  String toString() {
    return 'SurveyForm{id: $id, formJson: $formJson, createdAt: $createdAt}';
  }
}
