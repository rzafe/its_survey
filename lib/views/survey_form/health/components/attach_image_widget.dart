import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../../utilities/_utils.dart';
import '../../../widgets/_widget.dart';

class AttachImageWidget extends StatelessWidget {
  const AttachImageWidget({
    super.key,
    required this.title,
    required this.iconData,
    required this.file,
    required this.onTap,
  });

  final String title;
  final IconData iconData;
  final File? file;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomButton(
          title: title,
          buttonWidth: MediaQuery.of(context).size.width * .8,
          borderRadius: 10,
          prefixIcon: Icon(
            iconData,
            color: Colors.white,
            size: 20,
          ),
          buttonColor: primaryColor,
          textColor: Colors.white,
          fontWeight: FontWeight.bold,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          onTap: onTap,
        ),

        const Gap(10),

        if (file != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.file(
              file!,
              width: 130,
              height: 150,
              fit: BoxFit.cover,
            ),
          ),
      ],
    );
  }
}