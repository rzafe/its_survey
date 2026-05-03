part of 'battery_bloc.dart';

abstract class BatteryState extends Equatable {
  const BatteryState();

  @override
  List<Object> get props => [];
}

class BatteryInitial extends BatteryState {}

class BatteryLevelChanged extends BatteryState {
  final int level;

  const BatteryLevelChanged(this.level);

  @override
  List<Object> get props => [level];
}
