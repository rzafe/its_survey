
import 'app_database.dart';

/// Singleton provider for the AppDatabase.
/// Ensures only one instance of the database is ever created and reused.
class AppDatabaseProvider {
  static AppDatabase? _instance;

  static Future<AppDatabase> getInstance() async {
    if (_instance != null) return _instance!;

    const dbName = 'health_forms.db';
    _instance = await $FloorAppDatabase
        .databaseBuilder(dbName)
        .addMigrations([])
        .build();
    return _instance!;
  }

  /// Optional: clear the instance (only if needed for testing)
  static void reset() {
    _instance = null;
  }
}
