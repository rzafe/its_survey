import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

part 'battery_event.dart';
part 'battery_state.dart';

class BatteryBloc extends Bloc<BatteryEvent, BatteryState> {
  final Battery _battery = Battery();
  StreamSubscription? _batterySubscription;

  BatteryBloc() : super(BatteryInitial()) {
    on<StartMonitoring>(_onStartMonitoring);
    on<UpdateBatteryLevel>((event, emit) => emit(BatteryLevelChanged(event.level)));
  }

  void _onStartMonitoring(StartMonitoring event, Emitter<BatteryState> emit) async {
    final level = await _battery.batteryLevel;
    emit(BatteryLevelChanged(level));

    _batterySubscription?.cancel();
    _batterySubscription = _battery.onBatteryStateChanged.listen((_) async {
      final updatedLevel = await _battery.batteryLevel;
      add(UpdateBatteryLevel(updatedLevel));
    });
  }

  @override
  Future<void> close() {
    _batterySubscription?.cancel();
    return super.close();
  }
}
