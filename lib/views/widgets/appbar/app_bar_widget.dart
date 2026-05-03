
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../_widget.dart';

/// ----------------------------------------------------------------------------
PreferredSizeWidget appBarWidget(BuildContext context, {
  String? title,
  double? fontSize,
  Color? textColor,
  List<Widget>? actions,
  Color? iconColor,
  Color? backgroundColor,
  FontWeight? fontWeight,
  bool? isCenterTitle,
  bool isHideBackButton = false,
  double? titleSpacing,
  Function()? onTap,
}) {
  return AppBar(
    title: CustomText(
      title: title ?? '',
      fontSize: fontSize ?? 20,
      textColor: textColor ?? Colors.black,
      fontWeight: fontWeight ?? FontWeight.w500,
    ),
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    backgroundColor: backgroundColor ?? Colors.transparent,
    centerTitle: isCenterTitle ?? false,
    elevation: 0,
    titleSpacing: titleSpacing ?? 0,
    surfaceTintColor: Colors.transparent,
    automaticallyImplyLeading: false,
    leading: isHideBackButton ? null : IconButton(
      onPressed: onTap ?? () {
        Navigator.pop(context);
      },
      icon: Icon(
        Icons.arrow_back_ios,
        color: iconColor ?? Colors.black,
      ),
    ),
    actions: actions,
  );
}

/// ----------------------------------------------------------------------------
PreferredSizeWidget appBarWidget2(BuildContext context, {
  required List<MyTextSpan> spans,
  List<Widget>? actions,
  Color? iconColor,
  Color? backgroundColor,
  bool? isCenterTitle,
  bool isHideBackButton = false,
  double? titleSpacing,
  Function()? onTap,
}) {
  return AppBar(
    title: CustomRichText(
      spans: spans,
    ),
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    backgroundColor: backgroundColor ?? Colors.transparent,
    centerTitle: isCenterTitle ?? false,
    elevation: 0,
    titleSpacing: titleSpacing ?? 0,
    surfaceTintColor: Colors.transparent,
    automaticallyImplyLeading: false,
    leading: isHideBackButton ? null : IconButton(
      onPressed: onTap ?? () {
        Navigator.pop(context);
      },
      icon: Icon(
        Icons.arrow_back_ios,
        color: iconColor ?? Colors.black,
      ),
    ),
    actions: actions,
  );
}
