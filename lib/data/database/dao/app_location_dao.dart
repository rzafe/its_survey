import 'package:floor/floor.dart';

import '../entities/app_location_entity.dart';

@dao
abstract class AppLocationsDao {
  @Query('SELECT * FROM app_locations ORDER BY id ASC')
  Future<List<AppLocation>> findAll();

  @Query('SELECT DISTINCT region FROM app_locations ORDER BY region ASC')
  Future<List<String?>> getAllRegions();

  @Query('SELECT DISTINCT province FROM app_locations WHERE region = :region ORDER BY province ASC')
  Future<List<String?>> getProvincesByRegion(String region);

  @Query('SELECT DISTINCT city_municipality FROM app_locations WHERE province = :province ORDER BY city_municipality ASC')
  Future<List<String?>> getCitiesByProvince(String province);

  @Query('SELECT DISTINCT barangay FROM app_locations WHERE city_municipality = :city ORDER BY barangay ASC')
  Future<List<String?>> getBarangaysByCity(String city);

  @insert
  Future<void> insertLocation(AppLocation location);

  @Query('SELECT COUNT(*) FROM app_locations')
  Future<int?> countAll();

  @insert
  Future<void> insertAll(List<AppLocation> list);

  @Query('DELETE FROM app_locations')
  Future<void> clearAll();
}
