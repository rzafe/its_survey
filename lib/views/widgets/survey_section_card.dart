import 'package:flutter/material.dart';

import '../../utilities/_utils.dart';
import 'custom_text.dart';

class SurveySectionCard extends StatelessWidget {
  const SurveySectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.visible = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: visible,
      child: Padding(
        padding: margin,
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.93),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: premiumBorder.withValues(alpha: 0.9),
            ),
            boxShadow: [
              BoxShadow(
                color: premiumNavy.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
class SurveySectionHeader extends StatelessWidget {
  const SurveySectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.assignment_outlined,
    this.margin = EdgeInsets.zero,
    this.visible = true,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final EdgeInsets margin;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: visible,
      child: Padding(
        padding: margin,
        child: Row(
          children: [
            Image.asset(
              Assets.appLogo,
              width: 44,
              height: 44,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomText(
                    title: title,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    textColor: premiumTextPrimary,
                  ),
                  const SizedBox(height: 2),
                  CustomText(
                    title: subtitle,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    textColor: premiumTextSecondary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
