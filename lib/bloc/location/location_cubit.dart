import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:survey_project/utilities/_utils.dart';

import 'location_repo.dart';

enum BarangayLoadStatus { initial, loading, success, empty, failure }

class BarangayListState {
  const BarangayListState._({
    required this.status,
    this.items = const <String>[],
    this.message,
  });

  const BarangayListState.initial() : this._(status: BarangayLoadStatus.initial);

  const BarangayListState.loading({
    List<String> items = const <String>[],
  }) : this._(
          status: BarangayLoadStatus.loading,
          items: items,
        );

  const BarangayListState.success(List<String> items)
      : this._(
          status: BarangayLoadStatus.success,
          items: items,
        );

  const BarangayListState.empty([String? message])
      : this._(
          status: BarangayLoadStatus.empty,
          message: message,
        );

  const BarangayListState.failure([String? message])
      : this._(
          status: BarangayLoadStatus.failure,
          message: message,
        );

  final BarangayLoadStatus status;
  final List<String> items;
  final String? message;

  bool get hasItems => items.isNotEmpty;
}

class RegionListCubit extends Cubit<List<String>> {
  final PhLocationRepo repo;

  RegionListCubit(this.repo) : super([]);

  Future<void> loadRegions() async {
    try {
      final regions = await repo.getRegions();
      emit(regions);

      printDebug(regions, title: "Region");
    } catch (e) {
      print("Region error: $e");
      emit([]);
    }
  }
}


class ProvinceListCubit extends Cubit<List<String>> {
  final PhLocationRepo repo;

  ProvinceListCubit(this.repo) : super([]);

  Future<void> loadProvinces(String region) async {
    try {
      final provinces = await repo.getProvinces(region);
      emit(provinces);
    } catch (e) {
      print("Province error: $e");
      emit([]);
    }
  }
}

class CityListCubit extends Cubit<List<String>> {
  final PhLocationRepo repo;

  CityListCubit(this.repo) : super([]);

  Future<void> loadCities(String province) async {
    try {
      final cities = await repo.getCities(province);
      emit(cities);
    } catch (e) {
      print("City error: $e");
      emit([]);
    }
  }
}


class BarangayListCubit extends Cubit<BarangayListState> {
  final PhLocationRepo repo;

  BarangayListCubit(this.repo) : super(const BarangayListState.initial());

  Future<void> loadBarangays(String city) async {
    final normalizedCity = city.trim();
    if (normalizedCity.isEmpty) {
      emit(const BarangayListState.empty('City is empty.'));
      return;
    }

    emit(BarangayListState.loading(items: state.items));

    try {
      final barangays = await repo.getBarangays(normalizedCity);
      final cleaned = barangays
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList()
        ..sort((a, b) => a.compareTo(b));

      if (cleaned.isEmpty) {
        emit(BarangayListState.empty('No barangays found for $normalizedCity.'));
        return;
      }

      emit(BarangayListState.success(cleaned));
    } catch (e) {
      print("Barangay error: $e");
      emit(const BarangayListState.failure('Failed to load barangays.'));
    }
  }
}

