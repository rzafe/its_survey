import 'dart:math';
import 'dart:convert' show LineSplitter;
import 'package:flutter/services.dart' show rootBundle;
import 'package:csv/csv.dart';
import 'package:survey_project/utilities/_utils.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import 'app_database.dart';
import 'entities/survey_credential_entity.dart';

Future<bool> seedLocationsCsvToDb(AppDatabase db, {bool force = false}) async {
  try {
    final sqfliteDb = _getSqfliteDb(db);
    var shouldForce = force;

    final before = (await db.appLocationsDao.countAll()) ?? 0;
    printDebug("📦 app_locations BEFORE seed: $before (force=$force)");

    if (!shouldForce && before > 0) {
      // Data can be partially seeded from previous builds/migrations.
      // Verify at least one usable barangay exists for the default city.
      final sampleCity = defaultCity.trim();
      final sampleBarangays = await db.appLocationsDao.getBarangaysByCity(sampleCity);
      final hasUsableSample = sampleBarangays.any((e) => (e ?? '').trim().isNotEmpty);

      if (hasUsableSample) {
        printDebug("✅ app_locations seed skipped (already has usable data).");
        return true;
      }

      shouldForce = true;
      printDebug(
        "⚠ app_locations has data but no barangays for '$sampleCity'. "
        "Forcing local CSV reseed for offline-safe recovery.",
      );
    }

    final csvString = await rootBundle.loadString('assets/csv/app_locations.csv');
    if (csvString.trim().isEmpty) {
      throw Exception("CSV is empty: assets/csv/app_locations.csv");
    }

    final rows = _parseLocationCsvRows(csvString);

    if (rows.length <= 1) {
      printDebug(
        "⚠ CSV parsed rows=${rows.length} only. "
        "Falling back to assets/sql/app_locations.sql",
      );

      await sqfliteDb.transaction((txn) async {
        if (shouldForce) {
          await txn.delete('app_locations');
          printDebug("🧹 app_locations cleared (force).");
        }
        await _runInsertSqlAssetLocation(
          txn,
          'assets/sql/app_locations.sql',
          tableHint: 'app_locations',
        );
      });

      final afterSql = (await db.appLocationsDao.countAll()) ?? 0;
      printDebug("📦 app_locations AFTER SQL fallback: $afterSql");
      if (afterSql <= 0) {
        throw Exception("Location seed failed from both CSV and SQL assets.");
      }
      return true;
    }

    // If your CSV has header, start at 1
    const startIndex = 1;

    await sqfliteDb.transaction((txn) async {
      if (shouldForce) {
        await txn.delete('app_locations');
        printDebug("🧹 app_locations cleared (force).");
      }

      const chunkSize = 1000;
      int inserted = 0;

      for (int i = startIndex; i < rows.length; i += chunkSize) {
        final end = min(i + chunkSize, rows.length);
        final batch = txn.batch();

        for (int r = i; r < end; r++) {
          final row = rows[r].map((e) => (e ?? '').toString()).toList();
          if (row.length < 5) continue;

          final region = row[1].trim();
          final province = row[2].trim();
          final city = row[3].trim();
          final barangay = row[4].trim();

          if (region.isEmpty && province.isEmpty && city.isEmpty && barangay.isEmpty) {
            continue;
          }

          batch.insert(
            'app_locations',
            {
              'region': region,
              'province': province,
              'city_municipality': city,
              'barangay': barangay,
            },
            conflictAlgorithm: sqflite.ConflictAlgorithm.ignore,
          );
        }

        await batch.commit(noResult: true);
        // results is empty when noResult:true; track by chunk length heuristics
        inserted += (end - i);
        printDebug("➡ Inserted chunk rows approx: ${end - i}");
      }

      printDebug("✔ Seed transaction done. approx rows processed=$inserted");
    });

    final after = (await db.appLocationsDao.countAll()) ?? 0;
    printDebug("📦 app_locations AFTER seed: $after");
    return after > 0;
  } catch (e, st) {
    printDebug("❌ seedLocationsCsvToDb error: $e\n$st");
    return false;
  }
}

Future<void> seedSurveyCredentialsCsvToDb(AppDatabase db, {bool force = false}) async {
  try {
    final sqfliteDb = _getSqfliteDb(db);
    final before = (await db.surveyCredentialDao.countAll()) ?? 0;
    printDebug("📦 analytics_app_surveycredential BEFORE seed: $before (force=$force)");

    if (!force && before > 0) {
      printDebug("✅ analytics_app_surveycredential seed skipped (already has data).");
      return;
    }

    final csvString = await rootBundle.loadString('assets/csv/analytics_app_surveycredential.csv');
    if (csvString.trim().isEmpty) {
      throw Exception("CSV is empty: assets/csv/analytics_app_surveycredential.csv");
    }

    final normalizedCsv = csvString
        .replaceFirst('\ufeff', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');

    final rows = const CsvToListConverter(
      eol: '\n',
      fieldDelimiter: ',',
      textDelimiter: '"',
      shouldParseNumbers: false,
    ).convert(normalizedCsv);

    if (rows.length <= 1) {
      throw Exception("CSV has no data rows. rows=${rows.length}");
    }

    String? toNullableString(dynamic value) {
      final raw = (value ?? '').toString().trim();
      if (raw.isEmpty || raw.toLowerCase() == 'null') return null;
      return raw;
    }

    int? toNullableInt(dynamic value) {
      final raw = (value ?? '').toString().trim();
      if (raw.isEmpty || raw.toLowerCase() == 'null') return null;
      return int.tryParse(raw);
    }

    final items = <SurveyCredential>[];
    for (int i = 1; i < rows.length; i++) {
      final row = rows[i].map((e) => (e ?? '').toString()).toList();
      if (row.length < 9) continue;

      final id = toNullableInt(row[0]);
      if (id == null) continue;

      items.add(
        SurveyCredential(
          id: id,
          username: toNullableString(row[1]),
          pinCode: toNullableString(row[2]),
          pinHash: toNullableString(row[3]),
          isAssigned: toNullableInt(row[4]),
          assignedAt: toNullableString(row[5]),
          createdAt: toNullableString(row[6]),
          updatedAt: toNullableString(row[7]),
          assignedSignupId: toNullableInt(row[8]),
        ),
      );
    }

    await sqfliteDb.transaction((txn) async {
      if (force) {
        await txn.delete('analytics_app_surveycredential');
        printDebug("🧹 analytics_app_surveycredential cleared (force).");
      }

      final batch = txn.batch();
      for (final item in items) {
        batch.insert(
          'analytics_app_surveycredential',
          {
            'id': item.id,
            'username': item.username,
            'pin_code': item.pinCode,
            'pin_hash': item.pinHash,
            'is_assigned': item.isAssigned,
            'assigned_at': item.assignedAt,
            'created_at': item.createdAt,
            'updated_at': item.updatedAt,
            'assigned_signup_id': item.assignedSignupId,
          },
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });

    final after = (await db.surveyCredentialDao.countAll()) ?? 0;
    printDebug("📦 analytics_app_surveycredential AFTER seed: $after");
  } catch (e, st) {
    printDebug("❌ seedSurveyCredentialsCsvToDb error: $e\n$st");
  }
}

List<List<dynamic>> _parseLocationCsvRows(String csvString) {
  final normalized = csvString
      .replaceFirst('\ufeff', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');

  List<List<dynamic>> parseWithDelimiter(String delimiter) {
    return CsvToListConverter(
      eol: '\n',
      fieldDelimiter: delimiter,
      textDelimiter: '"',
      shouldParseNumbers: false,
    ).convert(normalized);
  }

  final commaRows = parseWithDelimiter(',');
  if (commaRows.length > 1) return commaRows;

  // Line-by-line fallback for malformed line endings in some packaged assets.
  final lines = const LineSplitter()
      .convert(normalized)
      .where((line) => line.trim().isNotEmpty)
      .toList();
  if (lines.length > 1) {
    final rowParser = CsvToListConverter(
      eol: '\n',
      fieldDelimiter: ',',
      textDelimiter: '"',
      shouldParseNumbers: false,
    );
    final parsed = <List<dynamic>>[];
    for (final line in lines) {
      final row = rowParser.convert(line);
      if (row.isNotEmpty) {
        parsed.add(row.first);
      }
    }
    if (parsed.length > 1) return parsed;
  }

  // Last attempt: some exports use semicolon delimiter.
  final semicolonRows = parseWithDelimiter(';');
  if (semicolonRows.length > 1) return semicolonRows;

  return commaRows;
}

Future<void> _runInsertSqlAssetLocation(
    sqflite.DatabaseExecutor exec,
    String assetPath, {
      required String tableHint,
      int chunkSize = 500, // adjust 200-2000
    }) async
{
  final raw = await rootBundle.loadString(assetPath);

  printDebug("DEBUG: $assetPath length=${raw.length}");
  if (raw.trim().isEmpty) {
    printDebug("ERROR: SQL asset is empty: $assetPath");
    return;
  }

  final cleaned = _cleanMysqlDumpToSqlite(raw);
  final inserts = _extractInsertStatements(cleaned);

  printDebug("DEBUG: $assetPath INSERT statements found=${inserts.length}");
  if (inserts.isEmpty) {
    printDebug("ERROR: No INSERT statements found in $assetPath (tableHint=$tableHint)");
    return;
  }

  int ok = 0, fail = 0;

  for (int i = 0; i < inserts.length; i++) {
    var stmt = inserts[i].replaceAll('`', '');
    stmt = stmt.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    stmt = _removeNewlinesInsideSingleQuotedStrings(stmt);

    // ✅ If it's a huge multi-row VALUES insert, split it
    final split = _splitMultiRowInsert(stmt, chunkSize: chunkSize);

    for (int k = 0; k < split.length; k++) {
      final s = split[k];
      try {
        await exec.execute(s);
        ok++;
      } catch (e) {
        fail++;
        final head = s.length > 240 ? s.substring(0, 240) : s;
        printDebug("⚠ INSERT failed ($tableHint) part=$k err=$e stmt=$head...");
      }
    }
  }

  printDebug("✅ $assetPath executed. ok=$ok fail=$fail");
}

/// Splits:
/// INSERT INTO table (a,b,c) VALUES (..),(..),(..)
/// into multiple INSERTs with up to chunkSize rows each.
///
/// If it can't parse, it returns [stmt] as-is.
List<String> _splitMultiRowInsert(String stmt, {required int chunkSize}) {
  final upper = stmt.toUpperCase();
  final valuesIdx = upper.indexOf(' VALUES ');
  if (valuesIdx == -1) return [stmt];

  final prefix = stmt.substring(0, valuesIdx + ' VALUES '.length);
  final valuesPart = stmt.substring(valuesIdx + ' VALUES '.length).trim();

  // valuesPart should start with '('
  if (!valuesPart.startsWith('(')) return [stmt];

  final tuples = _extractTopLevelTuples(valuesPart);
  if (tuples.isEmpty) return [stmt];

  final out = <String>[];
  for (int i = 0; i < tuples.length; i += chunkSize) {
    final chunk = tuples.sublist(i, (i + chunkSize).clamp(0, tuples.length));
    out.add(prefix + chunk.join(','));
  }
  return out;
}

/// Extracts top-level tuples "(...)" from a VALUES part.
/// Handles commas inside single-quoted strings.
List<String> _extractTopLevelTuples(String valuesPart) {
  final tuples = <String>[];

  bool inStr = false;
  int depth = 0;
  int start = -1;

  for (int i = 0; i < valuesPart.length; i++) {
    final ch = valuesPart[i];

    if (ch == "'") {
      // handle escaped '' inside strings
      if (inStr && i + 1 < valuesPart.length && valuesPart[i + 1] == "'") {
        i++;
        continue;
      }
      inStr = !inStr;
      continue;
    }

    if (inStr) continue;

    if (ch == '(') {
      if (depth == 0) start = i;
      depth++;
    } else if (ch == ')') {
      depth--;
      if (depth == 0 && start != -1) {
        tuples.add(valuesPart.substring(start, i + 1).trim());
        start = -1;
      }
    }
  }

  return tuples;
}


/// ----------------------------------------------------------------------------
/// Helpers
/// ----------------------------------------------------------------------------

sqflite.Database _getSqfliteDb(AppDatabase db) {
  // Most Floor setups expose the underlying sqflite database via `db.database`.
  // If your Floor version uses a different name, tell me your AppDatabase class
  // and I’ll adjust it.
  final dynamic raw = db.database;
  if (raw is sqflite.Database) return raw;

  throw Exception(
    "Cannot access sqflite.Database from Floor. "
        "Expected AppDatabase.database to be a sqflite.Database.",
  );
}

/// Loads SQL text from assets, removes MySQL/phpMyAdmin parts,
/// extracts INSERT statements, executes them in SQLite.
// Future<void> _runInsertSqlAsset(
//     sqflite.DatabaseExecutor exec,
//     String assetPath, {
//       required String tableHint,
//     }) async
// {
//   final raw = await rootBundle.loadString(assetPath);
//
//   print("DEBUG: $assetPath length=${raw.length}");
//   if (raw.trim().isEmpty) {
//     print("ERROR: SQL asset is empty: $assetPath");
//     return;
//   }
//
//   // 1) remove mysql junk
//   final cleaned = _cleanMysqlDumpToSqlite(raw);
//
//   // 2) extract INSERTs (may still contain multiline quoted strings)
//   final inserts = _extractInsertStatements(cleaned);
//
//   print("DEBUG: $assetPath INSERT statements found=${inserts.length}");
//   if (inserts.isEmpty) {
//     print("ERROR: No INSERT statements found in $assetPath (tableHint=$tableHint)");
//     return;
//   }
//
//   int ok = 0, fail = 0;
//
//   for (int i = 0; i < inserts.length; i++) {
//     String stmt = inserts[i];
//
//     // ✅ SQLite prefers no backticks
//     stmt = stmt.replaceAll('`', '');
//
//     // ✅ critical: normalize line endings
//     stmt = stmt.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
//
//     // ✅ critical: remove/escape NEWLINES inside single-quoted strings
//     stmt = _removeNewlinesInsideSingleQuotedStrings(stmt);
//
//     try {
//       await exec.execute(stmt);
//       ok++;
//     } catch (e) {
//       fail++;
//       final head = stmt.length > 200 ? stmt.substring(0, 200) : stmt;
//       print("⚠ INSERT failed ($tableHint) i=$i err=$e stmt=$head...");
//     }
//   }
//
//   print("✅ $assetPath executed. ok=$ok fail=$fail");
// }

/// Replaces real newline characters that occur INSIDE 'single-quoted strings'
/// with '\n' (two chars) so SQLite doesn't choke.
/// Handles escaped quotes '' as well.
String _removeNewlinesInsideSingleQuotedStrings(String sql) {
  final sb = StringBuffer();
  bool inStr = false;

  for (int i = 0; i < sql.length; i++) {
    final ch = sql[i];

    if (ch == "'") {
      // handle doubled single quote '' (escaped quote)
      if (inStr && i + 1 < sql.length && sql[i + 1] == "'") {
        sb.write("''");
        i++; // skip next quote
        continue;
      }
      inStr = !inStr;
      sb.write(ch);
      continue;
    }

    if (inStr && ch == '\n') {
      // replace literal newline inside string
      sb.write(r'\n'); // two chars: backslash + n
      continue;
    }

    sb.write(ch);
  }

  return sb.toString();
}


/// Removes MySQL/phpMyAdmin-only parts (safe for typical dumps)
String _cleanMysqlDumpToSqlite(String sql) {
  String s = sql;

  // normalize line endings
  s = s.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  // remove /*!40101 ... */ blocks
  s = s.replaceAll(RegExp(r'/\*![\s\S]*?\*/'), '');

  // remove /* ... */ normal blocks (non-mysql directive comments)
  s = s.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');

  // remove -- comments
  s = s.replaceAll(RegExp(r'^\s*--.*$', multiLine: true), '');

  // remove MySQL SET statements, LOCK/UNLOCK, START/COMMIT
  s = s.replaceAll(RegExp(r'^\s*SET\s+[^;]*;\s*$', multiLine: true, caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'^\s*START\s+TRANSACTION\s*;\s*$', multiLine: true, caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'^\s*COMMIT\s*;\s*$', multiLine: true, caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'^\s*LOCK\s+TABLES\s+[^;]*;\s*$', multiLine: true, caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'^\s*UNLOCK\s+TABLES\s*;\s*$', multiLine: true, caseSensitive: false), '');

  // Floor already creates tables, so ignore CREATE TABLE / ALTER TABLE statements
  s = s.replaceAll(RegExp(r'^\s*CREATE\s+TABLE[\s\S]*?;\s*$', multiLine: true, caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'^\s*ALTER\s+TABLE[\s\S]*?;\s*$', multiLine: true, caseSensitive: false), '');

  return s.trim();
}

/// Extract INSERT INTO ... ; statements safely (handles multiline inserts).
List<String> _extractInsertStatements(String sql) {
  // We’ll split by ';' but only keep statements that start with INSERT.
  // This works well for typical dumps (no semicolons inside string values).
  final parts = sql.split(';');
  final out = <String>[];

  for (final p in parts) {
    final stmt = p.trim();
    if (stmt.isEmpty) continue;

    final upper = stmt.toUpperCase();
    if (upper.startsWith('INSERT INTO')) {
      out.add(stmt); // re-add ';' not needed for sqflite execute
    }
  }

  return out;
}



