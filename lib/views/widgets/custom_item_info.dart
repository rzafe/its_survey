import 'package:flutter/material.dart';

import '_widget.dart';

class CustomItemInfo extends StatelessWidget {
  const CustomItemInfo({
    super.key,
    required this.title,
    required this.info,
    this.titleWidth,
    this.titleFontSize,
    this.titleColor,
    this.titleFontWeight,
    this.titleMaxLines,
    this.infoFontSize,
    this.infoColor,
    this.infoFontWeight,
    this.infoMaxLines,
    this.infoOverflow,
    this.infoTextAlign,
    this.infoAlignment,
    this.visible = true,
    this.margin = EdgeInsets.zero,
    this.spacing = 8,
    this.showColon = false,
  });

  final String title;
  final String info;

  final double? titleWidth;
  final double? titleFontSize;
  final Color? titleColor;
  final FontWeight? titleFontWeight;
  final int? titleMaxLines;

  final double? infoFontSize;
  final Color? infoColor;
  final FontWeight? infoFontWeight;
  final int? infoMaxLines;
  final TextOverflow? infoOverflow;
  final TextAlign? infoTextAlign;
  final AlignmentGeometry? infoAlignment;

  final bool visible;
  final EdgeInsets margin;
  final double spacing;
  final bool showColon;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();

    return Padding(
      padding: margin,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titleWidth != null)
            SizedBox(
              width: titleWidth,
              child: CustomText(
                title: showColon ? '$title:' : title,
                fontSize: titleFontSize ?? 13,
                textColor: titleColor ?? Colors.black,
                fontWeight: titleFontWeight ?? FontWeight.normal,
                maxLines: titleMaxLines,
              ),
            )
          else
            CustomText(
              title: showColon ? '$title:' : title,
              fontSize: titleFontSize ?? 13,
              textColor: titleColor ?? Colors.black,
              fontWeight: titleFontWeight ?? FontWeight.normal,
              maxLines: titleMaxLines,
            ),

          SizedBox(width: spacing),

          Expanded(
            child: Align(
              alignment: infoAlignment ?? Alignment.centerRight,
              child: CustomText(
                title: info,
                fontSize: infoFontSize ?? 13,
                textColor: infoColor ?? Colors.black,
                fontWeight: infoFontWeight ?? FontWeight.normal,
                maxLines: infoMaxLines,
                overflow: infoOverflow,
                textAlign: infoTextAlign ?? TextAlign.end,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
