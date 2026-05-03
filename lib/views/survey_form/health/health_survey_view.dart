import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../utilities/_utils.dart';
import '../../widgets/_widget.dart';
import '../../widgets/appbar/_appbar.dart';
import 'health_form_view.dart';

class HealthSurveyView extends StatelessWidget {
  const HealthSurveyView({
    super.key,
    this.initialAnswers,
  });

  final Map<String, dynamic>? initialAnswers;

  void _closeWithRefresh(BuildContext context) {
    Navigator.of(context).pop(true);
  }

  Future<void> _openForm(BuildContext context) async {
    final Object? result = await Navigator.push<Object?>(
          context,
          MaterialPageRoute(
            builder: (_) => HealthFormView(
              initialAnswers: initialAnswers,
            ),
          ),
        );

    if (!context.mounted || result == null) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasDraft = initialAnswers != null && initialAnswers!.isNotEmpty;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
        _closeWithRefresh(context);
      },
      child: Scaffold(
        backgroundColor: premiumSurface,
        appBar: appBarWidget(
          context,
          onTap: () => _closeWithRefresh(context),
          title: 'Survey Profiling',
          textColor: premiumTextPrimary,
          iconColor: premiumTextPrimary,
          backgroundColor: Colors.white,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: premiumBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: premiumBorder,
                  ),
                ),
                child: Image.asset(
                  Assets.transparentLogo,
                  width: width(context) * 0.18,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SurveySectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SurveySectionHeader(
                        title: 'Shortened Household Profiling Form',
                        subtitle:
                            'Built from the proposed shortened profiling questionnaire',
                        icon: Icons.assignment_rounded,
                      ),
                      const Gap(12),
                      CustomText(
                        title:
                            'This flow organizes the questionnaire into four mobile-friendly sections, enabling field workers to complete it more efficiently.',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        textColor: premiumTextSecondary,
                      ),
                    ],
                  ),
                ),
                SurveySectionCard(
                  margin: const EdgeInsets.only(top: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      CustomText(
                        title: 'Included Sections',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        textColor: premiumTextPrimary,
                      ),
                      const Gap(10),
                      CustomText(
                        title: '1. Pangunahing impormasyon',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        textColor: premiumTextPrimary,
                      ),
                      const Gap(6),
                      CustomText(
                        title: '2. Tungkol sa tirahan',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        textColor: premiumTextPrimary,
                      ),
                      const Gap(6),
                      CustomText(
                        title: '3. Tungkol sa pinansyal at kabuhayan',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        textColor: premiumTextPrimary,
                      ),
                      const Gap(6),
                      CustomText(
                        title: '4. Tungkol sa pamilya',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        textColor: premiumTextPrimary,
                      ),
                      if (hasDraft) ...<Widget>[
                        const Gap(14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: premiumMint.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: premiumMint.withValues(alpha: 0.24),
                            ),
                          ),
                          child: CustomText(
                            title:
                                'A saved draft was detected. Continue to review or finish the form.',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            textColor: premiumTextPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                CustomButton(
                  title: hasDraft ? 'Continue Form' : 'Start Form',
                  buttonWidth: double.infinity,
                  buttonHeight: 52,
                  margin: const EdgeInsets.only(top: 18),
                  buttonColor: primaryColor,
                  suffixIcon: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onTap: () => _openForm(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
