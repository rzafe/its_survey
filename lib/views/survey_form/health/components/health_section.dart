import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../../utilities/_utils.dart';
import '../../../widgets/_widget.dart';

class HealthSection extends StatelessWidget {
  const HealthSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.icon = Icons.assignment_outlined,
    this.margin = EdgeInsets.zero,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final IconData icon;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return SurveySectionCard(
      margin: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: primaryColor,
                  size: 22,
                ),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CustomText(
                      title: title,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      textColor: premiumTextPrimary,
                    ),
                    const Gap(4),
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
          const Gap(16),
          child,
        ],
      ),
    );
  }
}
