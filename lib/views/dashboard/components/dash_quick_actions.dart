
import 'package:flutter/material.dart';

import '../../../utilities/_utils.dart';
import '_components.dart';

class DashQuickActions extends StatelessWidget {
  const DashQuickActions({
    super.key,
    this.margin = EdgeInsets.zero,
    this.onTapSurvey,
    this.onTapRefuse,
  });

  final EdgeInsets margin;
  final Function()? onTapSurvey;
  final Function()? onTapRefuse;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Column(
        children: [
          DashQuickButton(
            title: 'New\nHealth Survey',
            iconImage: Assets.icDashNew,
            backgroundImage: Assets.imgDashBGHealthSurvey,
            buttonWidth: double.infinity,
            buttonHeight: isExtraSmallDevice(context)
                ? height(context) * .16
                : isTablet
                ? height(context) * .13
                : height(context) * .16,
            onTap: onTapSurvey,
          ),
          DashQuickButton(
            title: 'Unable to\nInterview',
            iconImage: Assets.icDashDisaster,
            backgroundImage: Assets.imgDashBGDisaster,
            buttonWidth: double.infinity,
            buttonHeight: isExtraSmallDevice(context)
                ? height(context) * .16
                : isTablet
                ? height(context) * .13
                : height(context) * .16,
            margin: const EdgeInsets.only(top: 16),
            onTap: onTapRefuse,
          ),
        ],
      ),
    );
  }
}
