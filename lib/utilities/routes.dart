
import 'package:flutter/material.dart';

class Routes {

  Future<void> pushNav(BuildContext context, {required Widget widget}) async {
    Future.delayed(Duration.zero, () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (BuildContext context) => widget,
        ),
      );
    });
  }

  Future<void> pushReplacementNav(BuildContext context, {required Widget widget}) async {
    Future.delayed(Duration.zero, () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (BuildContext context) => widget,
        ),
      );
    });
  }

  Future<void> pushAndRemoveUntilNav(BuildContext context, {required Widget widget}) async {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => widget),
      (route) => false,
    );
  }

}
