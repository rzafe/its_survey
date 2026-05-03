import 'dart:async';
import 'package:floor/floor.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'dao/app_location_dao.dart';
import 'dao/refuse_survey_dao.dart';
import 'dao/survey_credential_dao.dart';
import 'dao/survey_form_dao.dart';
import 'entities/app_location_entity.dart';
import 'entities/refuse_survey_entity.dart';
import 'entities/survey_credential_entity.dart';
import 'entities/survey_form_entity.dart';

part 'app_database.g.dart';


@Database(version: 1,
  entities: [
    RefuseSurvey,
    AppLocation,
    SurveyCredential,
    SurveyForm,
  ],
)
abstract class AppDatabase extends FloorDatabase {
  AppLocationsDao get appLocationsDao;
  RefuseSurveyDao get refuseSurveyDao;
  SurveyCredentialDao get surveyCredentialDao;
  SurveyFormDao get surveyFormDao;
}
