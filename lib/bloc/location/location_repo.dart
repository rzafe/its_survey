import '../../data/database/app_database.dart';
import '../../data/database/database_helper.dart';

class PhLocationRepo {
  final AppDatabase db;
  bool _didForceRepair = false;

  PhLocationRepo(this.db);

  Future<List<String>> getRegions() async {
    final data = await db.appLocationsDao.getAllRegions();
    return data.map((e) => e ?? '').toList();
  }

  Future<List<String>> getProvinces(String region) async {
    final data = await db.appLocationsDao.getProvincesByRegion(region);
    return data.map((e) => e ?? '').toList();
  }

  Future<List<String>> getCities(String province) async {
    final data = await db.appLocationsDao.getCitiesByProvince(province);
    return data.map((e) => e ?? '').toList();
  }

  Future<List<String>> getBarangays(String city) async {
    final normalizedCity = _normalize(city);
    if (normalizedCity.isEmpty) return const <String>[];

    // 1) Fast path: exact DB query.
    var items = await _getBarangaysExact(normalizedCity);
    if (items.isNotEmpty) return items;

    // 2) Local DB fallback: case/space-insensitive match from cached rows.
    items = await _getBarangaysByNormalizedCity(normalizedCity);
    if (items.isNotEmpty) return items;

    // 3) Offline recovery: one-time forced reseed from bundled CSV, then retry.
    if (!_didForceRepair) {
      _didForceRepair = true;
      await seedLocationsCsvToDb(db, force: true);

      items = await _getBarangaysExact(normalizedCity);
      if (items.isNotEmpty) return items;

      items = await _getBarangaysByNormalizedCity(normalizedCity);
      if (items.isNotEmpty) return items;
    }

    return const <String>[];
  }

  Future<List<String>> _getBarangaysExact(String city) async {
    final data = await db.appLocationsDao.getBarangaysByCity(city);
    return _cleanDistinct(data);
  }

  Future<List<String>> _getBarangaysByNormalizedCity(String city) async {
    final all = await db.appLocationsDao.findAll();
    final out = all
        .where((row) => _normalize(row.cityMunicipality) == city)
        .map((row) => row.barangay ?? '')
        .toList();
    return _cleanDistinct(out);
  }

  List<String> _cleanDistinct(Iterable<String?> values) {
    final set = <String>{};
    for (final raw in values) {
      final v = (raw ?? '').trim();
      if (v.isNotEmpty) {
        set.add(v);
      }
    }
    final list = set.toList()..sort((a, b) => a.compareTo(b));
    return list;
  }

  String _normalize(String? raw) {
    return (raw ?? '').trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}
