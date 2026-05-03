import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/common/_common.dart';
import '../../utilities/_utils.dart';
import '_widget.dart';

class LoadingWidget extends StatelessWidget {
  const LoadingWidget({
    super.key,
    this.image = Assets.transparentLogo,
    this.bgColor,
  });

  final String image;
  final Color? bgColor;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoadingCubit, LoadingState>(
      builder: (BuildContext context, LoadingState state) {
        final int progressPercentage = (state.progress * 100).round();

        return Visibility(
          visible: state.isVisible,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            extendBodyBehindAppBar: true,
            body: Container(
              padding: EdgeInsets.all(16),
              width: double.infinity,
              height: double.infinity,
              color: bgColor ?? Colors.white.withValues(alpha: .9),
              child: SafeArea(
                child: Column(
                  children: [
                    Spacer(),
                    Image.asset(
                      image,
                      fit: BoxFit.contain,
                      width: width(context) * .45,
                      height: height(context) * .1,
                    ),
                    Center(
                      child: SizedBox(
                        width: 50,
                        height: 50,
                        child: CircularProgressIndicator(
                          value: state.showPercentage ? state.progress : null,
                          strokeWidth: 5,
                          color: primaryColor,
                          backgroundColor: state.showPercentage
                              ? primaryColor.withValues(alpha: .18)
                              : null,
                        ),
                      ),
                    ),
                    if (state.showPercentage) ...[
                      SizedBox(height: 14),
                      CustomText(
                        title: '$progressPercentage%',
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        textColor: primaryColor,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 6),
                      CustomText(
                        title: 'Submitting data online...',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        textColor: Colors.black87,
                        textAlign: TextAlign.center,
                      ),
                    ],
                    Spacer(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
