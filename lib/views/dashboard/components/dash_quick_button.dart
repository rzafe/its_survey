
import 'package:flutter/material.dart';

import '../../../utilities/_utils.dart';
import '../../widgets/_widget.dart';

class DashQuickButton extends StatelessWidget {
  const DashQuickButton({
    super.key,
    required this.title,
    required this.iconImage,
    required this.backgroundImage,
    this.buttonColor,
    this.buttonWidth,
    this.buttonHeight,
    this.visible = true,
    this.margin = EdgeInsets.zero,
    this.onTap,
  });

  final String title;
  final String iconImage;
  final String backgroundImage;
  final Color? buttonColor;
  final double? buttonWidth;
  final double? buttonHeight;
  final bool visible;
  final EdgeInsets margin;
  final Function()? onTap;

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: visible,
      child: Padding(
        padding: margin,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: buttonWidth,
            height: buttonHeight,
            decoration: BoxDecoration(
              color: buttonColor ?? Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              children: [
                Image.asset(
                  backgroundImage,
                  fit: BoxFit.fill,
                  width: double.infinity,
                  height: double.infinity,
                ),
                Container(
                  padding: EdgeInsets.all(16),
                  width: double.infinity,
                  height: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset(
                        iconImage,
                        fit: BoxFit.fill,
                        width: 30,
                        height: 30,
                      ),
                      Spacer(),
                      CustomText(
                        title: title,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
