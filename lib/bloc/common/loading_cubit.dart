import 'package:flutter_bloc/flutter_bloc.dart';

class LoadingState {
  const LoadingState({
    required this.isVisible,
    this.showPercentage = false,
    this.progress = 0,
  });

  const LoadingState.hidden() : this(isVisible: false);

  final bool isVisible;
  final bool showPercentage;
  final double progress;
}

class LoadingCubit extends Cubit<LoadingState> {
  LoadingCubit() : super(const LoadingState.hidden());

  void emitSetValue(bool value) {
    emit(
      value ? const LoadingState(isVisible: true) : const LoadingState.hidden(),
    );
  }

  void emitSubmissionProgress(double value) {
    emit(
      LoadingState(
        isVisible: true,
        showPercentage: true,
        progress: value.clamp(0.0, 1.0).toDouble(),
      ),
    );
  }
}

class LoadVerifCubit extends Cubit<bool> {
  LoadVerifCubit() : super(false);

  void emitSetValue(bool value) => emit(value);
}
