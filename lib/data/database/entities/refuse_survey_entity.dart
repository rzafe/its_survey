import 'package:floor/floor.dart';

@Entity(tableName: 'refuse_survey')
class RefuseSurvey {
  @primaryKey
  final int id;

  final String formJson;
  final String createdAt;

  RefuseSurvey({
    required this.id,
    required this.formJson,
    required this.createdAt,
  });

  @override
  String toString() {
    return 'RefuseSurvey{id: $id, formJson: $formJson, createdAt: $createdAt}';
  }
}
