// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// **************************************************************************
// FloorGenerator
// **************************************************************************

abstract class $AppDatabaseBuilderContract {
  /// Adds migrations to the builder.
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations);

  /// Adds a database [Callback] to the builder.
  $AppDatabaseBuilderContract addCallback(Callback callback);

  /// Creates the database and initializes it.
  Future<AppDatabase> build();
}

// ignore: avoid_classes_with_only_static_members
class $FloorAppDatabase {
  /// Creates a database builder for a persistent database.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract databaseBuilder(String name) =>
      _$AppDatabaseBuilder(name);

  /// Creates a database builder for an in memory database.
  /// Information stored in an in memory database disappears when the process is killed.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract inMemoryDatabaseBuilder() =>
      _$AppDatabaseBuilder(null);
}

class _$AppDatabaseBuilder implements $AppDatabaseBuilderContract {
  _$AppDatabaseBuilder(this.name);

  final String? name;

  final List<Migration> _migrations = [];

  Callback? _callback;

  @override
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations) {
    _migrations.addAll(migrations);
    return this;
  }

  @override
  $AppDatabaseBuilderContract addCallback(Callback callback) {
    _callback = callback;
    return this;
  }

  @override
  Future<AppDatabase> build() async {
    final path = name != null
        ? await sqfliteDatabaseFactory.getDatabasePath(name!)
        : ':memory:';
    final database = _$AppDatabase();
    database.database = await database.open(
      path,
      _migrations,
      _callback,
    );
    return database;
  }
}

class _$AppDatabase extends AppDatabase {
  _$AppDatabase([StreamController<String>? listener]) {
    changeListener = listener ?? StreamController<String>.broadcast();
  }

  AppLocationsDao? _appLocationsDaoInstance;

  RefuseSurveyDao? _refuseSurveyDaoInstance;

  SurveyCredentialDao? _surveyCredentialDaoInstance;

  SurveyFormDao? _surveyFormDaoInstance;

  Future<sqflite.Database> open(
    String path,
    List<Migration> migrations, [
    Callback? callback,
  ]) async {
    final databaseOptions = sqflite.OpenDatabaseOptions(
      version: 1,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
        await callback?.onConfigure?.call(database);
      },
      onOpen: (database) async {
        await callback?.onOpen?.call(database);
      },
      onUpgrade: (database, startVersion, endVersion) async {
        await MigrationAdapter.runMigrations(
            database, startVersion, endVersion, migrations);

        await callback?.onUpgrade?.call(database, startVersion, endVersion);
      },
      onCreate: (database, version) async {
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `refuse_survey` (`id` INTEGER NOT NULL, `formJson` TEXT NOT NULL, `createdAt` TEXT NOT NULL, PRIMARY KEY (`id`))');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `app_locations` (`id` INTEGER, `region` TEXT, `province` TEXT, `city_municipality` TEXT, `barangay` TEXT, PRIMARY KEY (`id`))');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `analytics_app_surveycredential` (`id` INTEGER NOT NULL, `username` TEXT, `pin_code` TEXT, `pin_hash` TEXT, `is_assigned` INTEGER, `assigned_at` TEXT, `created_at` TEXT, `updated_at` TEXT, `assigned_signup_id` INTEGER, PRIMARY KEY (`id`))');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `survey_form` (`id` INTEGER NOT NULL, `formJson` TEXT NOT NULL, `createdAt` TEXT NOT NULL, PRIMARY KEY (`id`))');

        await callback?.onCreate?.call(database, version);
      },
    );
    return sqfliteDatabaseFactory.openDatabase(path, options: databaseOptions);
  }

  @override
  AppLocationsDao get appLocationsDao {
    return _appLocationsDaoInstance ??=
        _$AppLocationsDao(database, changeListener);
  }

  @override
  RefuseSurveyDao get refuseSurveyDao {
    return _refuseSurveyDaoInstance ??=
        _$RefuseSurveyDao(database, changeListener);
  }

  @override
  SurveyCredentialDao get surveyCredentialDao {
    return _surveyCredentialDaoInstance ??=
        _$SurveyCredentialDao(database, changeListener);
  }

  @override
  SurveyFormDao get surveyFormDao {
    return _surveyFormDaoInstance ??= _$SurveyFormDao(database, changeListener);
  }
}

class _$AppLocationsDao extends AppLocationsDao {
  _$AppLocationsDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _appLocationInsertionAdapter = InsertionAdapter(
            database,
            'app_locations',
            (AppLocation item) => <String, Object?>{
                  'id': item.id,
                  'region': item.region,
                  'province': item.province,
                  'city_municipality': item.cityMunicipality,
                  'barangay': item.barangay
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<AppLocation> _appLocationInsertionAdapter;

  @override
  Future<List<AppLocation>> findAll() async {
    return _queryAdapter.queryList(
        'SELECT * FROM app_locations ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => AppLocation(
            id: row['id'] as int?,
            region: row['region'] as String?,
            province: row['province'] as String?,
            cityMunicipality: row['city_municipality'] as String?,
            barangay: row['barangay'] as String?));
  }

  @override
  Future<List<String?>> getAllRegions() async {
    return _queryAdapter.queryList(
        'SELECT DISTINCT region FROM app_locations ORDER BY region ASC',
        mapper: (Map<String, Object?> row) => row.values.first as String);
  }

  @override
  Future<List<String?>> getProvincesByRegion(String region) async {
    return _queryAdapter.queryList(
        'SELECT DISTINCT province FROM app_locations WHERE region = ?1 ORDER BY province ASC',
        mapper: (Map<String, Object?> row) => row.values.first as String,
        arguments: [region]);
  }

  @override
  Future<List<String?>> getCitiesByProvince(String province) async {
    return _queryAdapter.queryList(
        'SELECT DISTINCT city_municipality FROM app_locations WHERE province = ?1 ORDER BY city_municipality ASC',
        mapper: (Map<String, Object?> row) => row.values.first as String,
        arguments: [province]);
  }

  @override
  Future<List<String?>> getBarangaysByCity(String city) async {
    return _queryAdapter.queryList(
        'SELECT DISTINCT barangay FROM app_locations WHERE city_municipality = ?1 ORDER BY barangay ASC',
        mapper: (Map<String, Object?> row) => row.values.first as String,
        arguments: [city]);
  }

  @override
  Future<int?> countAll() async {
    return _queryAdapter.query('SELECT COUNT(*) FROM app_locations',
        mapper: (Map<String, Object?> row) => row.values.first as int);
  }

  @override
  Future<void> clearAll() async {
    await _queryAdapter.queryNoReturn('DELETE FROM app_locations');
  }

  @override
  Future<void> insertLocation(AppLocation location) async {
    await _appLocationInsertionAdapter.insert(
        location, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertAll(List<AppLocation> list) async {
    await _appLocationInsertionAdapter.insertList(
        list, OnConflictStrategy.abort);
  }
}

class _$RefuseSurveyDao extends RefuseSurveyDao {
  _$RefuseSurveyDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _refuseSurveyInsertionAdapter = InsertionAdapter(
            database,
            'refuse_survey',
            (RefuseSurvey item) => <String, Object?>{
                  'id': item.id,
                  'formJson': item.formJson,
                  'createdAt': item.createdAt
                }),
        _refuseSurveyUpdateAdapter = UpdateAdapter(
            database,
            'refuse_survey',
            ['id'],
            (RefuseSurvey item) => <String, Object?>{
                  'id': item.id,
                  'formJson': item.formJson,
                  'createdAt': item.createdAt
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<RefuseSurvey> _refuseSurveyInsertionAdapter;

  final UpdateAdapter<RefuseSurvey> _refuseSurveyUpdateAdapter;

  @override
  Future<List<RefuseSurvey>> findAllForms() async {
    return _queryAdapter.queryList(
        'SELECT * FROM refuse_survey ORDER BY id DESC',
        mapper: (Map<String, Object?> row) => RefuseSurvey(
            id: row['id'] as int,
            formJson: row['formJson'] as String,
            createdAt: row['createdAt'] as String));
  }

  @override
  Future<RefuseSurvey?> findFormById(int id) async {
    return _queryAdapter.query('SELECT * FROM refuse_survey WHERE id = ?1',
        mapper: (Map<String, Object?> row) => RefuseSurvey(
            id: row['id'] as int,
            formJson: row['formJson'] as String,
            createdAt: row['createdAt'] as String),
        arguments: [id]);
  }

  @override
  Future<int?> countAll() async {
    return _queryAdapter.query('SELECT COUNT(*) FROM refuse_survey',
        mapper: (Map<String, Object?> row) => row.values.first as int);
  }

  @override
  Future<void> clearAll() async {
    await _queryAdapter.queryNoReturn('DELETE FROM refuse_survey');
  }

  @override
  Future<void> insertForm(RefuseSurvey form) async {
    await _refuseSurveyInsertionAdapter.insert(form, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateForm(RefuseSurvey form) async {
    await _refuseSurveyUpdateAdapter.update(form, OnConflictStrategy.abort);
  }
}

class _$SurveyCredentialDao extends SurveyCredentialDao {
  _$SurveyCredentialDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _surveyCredentialInsertionAdapter = InsertionAdapter(
            database,
            'analytics_app_surveycredential',
            (SurveyCredential item) => <String, Object?>{
                  'id': item.id,
                  'username': item.username,
                  'pin_code': item.pinCode,
                  'pin_hash': item.pinHash,
                  'is_assigned': item.isAssigned,
                  'assigned_at': item.assignedAt,
                  'created_at': item.createdAt,
                  'updated_at': item.updatedAt,
                  'assigned_signup_id': item.assignedSignupId
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<SurveyCredential> _surveyCredentialInsertionAdapter;

  @override
  Future<List<SurveyCredential>> findAll() async {
    return _queryAdapter.queryList(
        'SELECT * FROM analytics_app_surveycredential ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => SurveyCredential(
            id: row['id'] as int,
            username: row['username'] as String?,
            pinCode: row['pin_code'] as String?,
            pinHash: row['pin_hash'] as String?,
            isAssigned: row['is_assigned'] as int?,
            assignedAt: row['assigned_at'] as String?,
            createdAt: row['created_at'] as String?,
            updatedAt: row['updated_at'] as String?,
            assignedSignupId: row['assigned_signup_id'] as int?));
  }

  @override
  Future<SurveyCredential?> findByPinCode(String pinCode) async {
    return _queryAdapter.query(
        'SELECT * FROM analytics_app_surveycredential WHERE pin_code = ?1 LIMIT 1',
        mapper: (Map<String, Object?> row) => SurveyCredential(id: row['id'] as int, username: row['username'] as String?, pinCode: row['pin_code'] as String?, pinHash: row['pin_hash'] as String?, isAssigned: row['is_assigned'] as int?, assignedAt: row['assigned_at'] as String?, createdAt: row['created_at'] as String?, updatedAt: row['updated_at'] as String?, assignedSignupId: row['assigned_signup_id'] as int?),
        arguments: [pinCode]);
  }

  @override
  Future<SurveyCredential?> findByUsername(String username) async {
    return _queryAdapter.query(
        'SELECT * FROM analytics_app_surveycredential WHERE username = ?1 LIMIT 1',
        mapper: (Map<String, Object?> row) => SurveyCredential(id: row['id'] as int, username: row['username'] as String?, pinCode: row['pin_code'] as String?, pinHash: row['pin_hash'] as String?, isAssigned: row['is_assigned'] as int?, assignedAt: row['assigned_at'] as String?, createdAt: row['created_at'] as String?, updatedAt: row['updated_at'] as String?, assignedSignupId: row['assigned_signup_id'] as int?),
        arguments: [username]);
  }

  @override
  Future<int?> countAll() async {
    return _queryAdapter.query(
        'SELECT COUNT(*) FROM analytics_app_surveycredential',
        mapper: (Map<String, Object?> row) => row.values.first as int);
  }

  @override
  Future<void> clearAll() async {
    await _queryAdapter
        .queryNoReturn('DELETE FROM analytics_app_surveycredential');
  }

  @override
  Future<void> insertCredential(SurveyCredential credential) async {
    await _surveyCredentialInsertionAdapter.insert(
        credential, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertAll(List<SurveyCredential> items) async {
    await _surveyCredentialInsertionAdapter.insertList(
        items, OnConflictStrategy.abort);
  }
}

class _$SurveyFormDao extends SurveyFormDao {
  _$SurveyFormDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _surveyFormInsertionAdapter = InsertionAdapter(
            database,
            'survey_form',
            (SurveyForm item) => <String, Object?>{
                  'id': item.id,
                  'formJson': item.formJson,
                  'createdAt': item.createdAt
                }),
        _surveyFormUpdateAdapter = UpdateAdapter(
            database,
            'survey_form',
            ['id'],
            (SurveyForm item) => <String, Object?>{
                  'id': item.id,
                  'formJson': item.formJson,
                  'createdAt': item.createdAt
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<SurveyForm> _surveyFormInsertionAdapter;

  final UpdateAdapter<SurveyForm> _surveyFormUpdateAdapter;

  @override
  Future<List<SurveyForm>> findAllForms() async {
    return _queryAdapter.queryList('SELECT * FROM survey_form ORDER BY id DESC',
        mapper: (Map<String, Object?> row) => SurveyForm(
            id: row['id'] as int,
            formJson: row['formJson'] as String,
            createdAt: row['createdAt'] as String));
  }

  @override
  Future<SurveyForm?> findFormById(int id) async {
    return _queryAdapter.query('SELECT * FROM survey_form WHERE id = ?1',
        mapper: (Map<String, Object?> row) => SurveyForm(
            id: row['id'] as int,
            formJson: row['formJson'] as String,
            createdAt: row['createdAt'] as String),
        arguments: [id]);
  }

  @override
  Future<int?> countAll() async {
    return _queryAdapter.query('SELECT COUNT(*) FROM survey_form',
        mapper: (Map<String, Object?> row) => row.values.first as int);
  }

  @override
  Future<void> clearAll() async {
    await _queryAdapter.queryNoReturn('DELETE FROM survey_form');
  }

  @override
  Future<void> insertForm(SurveyForm form) async {
    await _surveyFormInsertionAdapter.insert(form, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateForm(SurveyForm form) async {
    await _surveyFormUpdateAdapter.update(form, OnConflictStrategy.abort);
  }
}
