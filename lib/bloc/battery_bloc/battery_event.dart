part of 'battery_bloc.dart';

abstract class BatteryEvent extends Equatable {
  const BatteryEvent();

  @override
  List<Object> get props => [];
}

class StartMonitoring extends BatteryEvent {}

class UpdateBatteryLevel extends BatteryEvent {
  final int level;

  const UpdateBatteryLevel(this.level);

  @override
  List<Object> get props => [level];
}
