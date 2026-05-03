import 'package:floor/floor.dart';

@Entity(tableName: 'app_locations')
class AppLocation {
  @PrimaryKey(autoGenerate: false)
  final int? id;

  final String? region;
  final String? province;

  @ColumnInfo(name: 'city_municipality')
  final String? cityMunicipality;

  final String? barangay;

  AppLocation({
    this.id,
    this.region,
    this.province,
    this.cityMunicipality,
    this.barangay,
  });

  @override
  String toString() {
    return 'AppLocation{id: $id, region: $region, province: $province, cityMunicipality: $cityMunicipality, barangay: $barangay}';
  }


}
