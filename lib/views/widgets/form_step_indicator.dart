
import 'package:flutter/material.dart';

import '../../utilities/_utils.dart';
import '_widget.dart';

class FormStepIndicator extends StatelessWidget {
  const FormStepIndicator({
    super.key,
    required this.steps,
    required this.currentIndex,
    this.visible = true,
    this.margin = EdgeInsets.zero,
  });

  final int steps;
  final int currentIndex;
  final bool visible;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: visible,
      child: Padding(
        padding: margin,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 5,
          children: List.generate(
            steps,
                (index) => Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: index <= currentIndex ? primaryColor : primaryColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
class FormStepIndicator2 extends StatelessWidget {
  const FormStepIndicator2({
    super.key,
    required this.steps,       // total number of steps
    required this.currentStep, // active step (1-based)
    this.visible = true,
    this.margin = EdgeInsets.zero,
  });

  final int steps;
  final int currentStep;
  final bool visible;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: visible,
      child: Padding(
        padding: margin,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: List.generate(steps, (index) {
            final step = index + 1;
            final bool isActive = currentStep == step;

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? primaryColor.withValues(alpha: 0.5)
                    : Colors.grey.shade300,
              ),
              child: CustomText(
                title: '$step',
                textColor: isActive ? primaryColor : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            );
          }),
        ),
      ),
    );
  }
}
