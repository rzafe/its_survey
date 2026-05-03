
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../utilities/_utils.dart';
import '../../widgets/_widget.dart';

class DashHeaderWidget extends StatelessWidget {
  const DashHeaderWidget({
    super.key,
    required this.title,
    required this.batteryLevel,
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.onTapSettings,
  });

  final String title;
  final String batteryLevel;
  final EdgeInsets margin;
  final Function()? onTap;
  final Function()? onTapSettings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Row(
              children: [
                Image.asset(
                  Assets.icProfile,
                  width: width(context) * .04,
                  height: width(context) * .04,
                  fit: BoxFit.fill,
                ),
                CustomText(
                  title: title,
                  fontSize: 13,
                  margin: const EdgeInsets.only(left: 10, right: 5),
                ),
              ],
            ),
          ),
          Spacer(),
          // Row(
          //   children: [
          //     CustomText(
          //       title: batteryLevel,
          //       fontSize: 12,
          //     ),
          //     Icon(
          //       Icons.battery_1_bar_rounded,
          //       size: 15,
          //     ),
          //   ],
          // ),
          // Gap(10),
          // IconButton(
          //   onPressed: onTapSettings,
          //   icon: const Icon(Icons.settings),
          // ),
          IconButton(
            onPressed: onTap,
            icon: const Icon(Icons.login_outlined),
          ),
        ],
      ),
    );
  }
}
