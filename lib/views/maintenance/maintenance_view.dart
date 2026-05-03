import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';

import '../../data/model/_model.dart';
import '../../utilities/_utils.dart';
import '../widgets/_widget.dart';

class MaintenanceView extends StatelessWidget {
  const MaintenanceView({
    super.key,
    required this.maintenance,
  });

  final Maintenance maintenance;

  @override
  Widget build(BuildContext context) {
    final title = _resolvedTitle;
    final description = _resolvedDescription;
    final image = _resolvedImage;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
      },
      child: Scaffold(
        backgroundColor: premiumSurface,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: primaryColor,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        Assets.transparentLogo,
                        height: 22,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 10),
                      CustomText(
                        title: 'Survey Service Notice',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        textColor: Colors.black,
                      ),
                    ],
                  ),
                ),
                const Gap(20),
                SurveySectionCard(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LoadImageWidget(
                        imageUrl: image,
                        width: double.infinity,
                        height: height(context) * .2,
                        imageFit: BoxFit.contain,
                        bgErrorColor: primaryColor.withValues(alpha: .5),
                      ),
                      const Gap(20),
                      CustomText(
                        title: title,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        textColor: premiumTextPrimary,
                      ),
                      const Gap(12),
                      CustomText(
                        title: description,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        textColor: premiumTextSecondary,
                      ),
                      CustomButton(
                        title: 'CLOSE',
                        buttonWidth: double.infinity,
                        buttonHeight: 52,
                        buttonColor: primaryColor,
                        borderRadius: 16,
                        fontSize: 15,
                        margin: EdgeInsets.only(top: 30),
                        onTap: () {
                          if (Platform.isAndroid) {
                            SystemNavigator.pop();
                          } else if (Platform.isIOS) {
                            // iOS: do nothing or show message
                            // Apple does NOT allow programmatic exit
                            showSnackBarNormal(
                              context,
                              message: 'To exit the app, please use the Home gesture or button.',
                            );
                          }
                        },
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

  String get _resolvedTitle {
    final title = maintenance.title?.trim();
    return title == null || title.isEmpty ? 'System Maintenance' : title;
  }

  String get _resolvedDescription {
    final description = maintenance.description?.trim();
    if (description == null || description.isEmpty) {
      return 'The survey service is temporarily unavailable. Please try again later.';
    }
    return description;
  }

  String get _resolvedImage {
    final image = maintenance.image?.trim();
    return image == null || image.isEmpty ? '' : image;
  }
}

