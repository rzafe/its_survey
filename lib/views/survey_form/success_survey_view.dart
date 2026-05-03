
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../utilities/_utils.dart';
import '../dashboard/_dashboard.dart';
import '../widgets/_widget.dart';

class SuccessSurveyView extends StatefulWidget {
  const SuccessSurveyView({
    super.key,
    required this.message,
  });

  final String message;

  @override
  State<SuccessSurveyView> createState() => _SuccessSurveyViewState();
}

class _SuccessSurveyViewState extends State<SuccessSurveyView> {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    Assets.imgSuccessCheck,
                    width: width(context) * .2,
                    height: width(context) * .2,
                    fit: BoxFit.fill,
                  ),
                  const Gap(10),
                  CustomText(
                    title: 'Survey Completed!',
                    fontSize: 25,
                    textColor: Colors.black,
                    fontWeight: FontWeight.w600,
                    margin: EdgeInsets.only(top: 30),
                  ),
                  const Gap(10),
                  CustomText(
                    title: widget.message,
                    fontSize: 18,
                    textColor: Colors.black,
                    fontWeight: FontWeight.w500,
                    textAlign: TextAlign.center,
                    margin: EdgeInsets.only(top: 30),
                  ),
                  CustomButton(
                    title: 'Back to Home',
                    buttonColor: primaryColor,
                    borderRadius: 20,
                    margin: EdgeInsets.only(top: height(context) * .2),
                    onTap: () {
                      routes.pushAndRemoveUntilNav(context,
                        widget: DashboardView(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
