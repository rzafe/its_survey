import 'package:flutter/material.dart';

import '../../utilities/_utils.dart';
import '_widget.dart';

class DynamicQuestionField extends StatelessWidget {
  final String title; // question title
  final List<String> options; // e.g. ["OO", "HINDI"]
  final String? selectedValue; // current selected value
  final ValueChanged<String?> onChanged; // callback when changed
  final String? triggerValue; // the option that triggers the text field (optional)
  final String? textFieldLabel; // label for the text field
  final String? textFieldHint; // hint text
  final String? textFormLabel;
  final TextEditingController? textFieldController; // controller for the text field
  final Color backgroundColor;
  final EdgeInsets radioPadding;
  final bool isDate;
  final bool visible;
  final EdgeInsets margin;

  const DynamicQuestionField({
    super.key,
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    this.triggerValue, // e.g. "HINDI"
    this.textFieldLabel,
    this.textFieldHint,
    this.textFormLabel,
    this.textFieldController,
    this.backgroundColor = Colors.white,
    this.radioPadding = EdgeInsets.zero,
    this.isDate = false,
    this.visible = true,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final showTextField =
        triggerValue != null && selectedValue == triggerValue;

    return Visibility(
      visible: visible,
      child: Padding(
        padding: margin,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DynamicRadioGroup(
              title: title,
              options: options,
              initialValue: selectedValue,
              backgroundColor: backgroundColor,
              padding: radioPadding,
              onChanged: (value) {
                onChanged(value);
                // clear the text when not triggered
                if (triggerValue != null &&
                    value != triggerValue &&
                    textFieldController != null) {
                  textFieldController!.clear();
                }
              },
            ),
            if (showTextField && textFieldController != null)...[
              CustomText(
                title: textFieldLabel ?? '',
                fontSize: 14,
                textColor: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
                margin: const EdgeInsets.only(top: 10, bottom: 10),
              ),
              if (isDate)
                CustomTextField.date(
                  controller: textFieldController!,
                  hintText: textFieldHint ?? '',
                  suffixIcon: IconTextFieldWidget(
                    iconData: Icons.calendar_month_outlined,
                    iconColor: Colors.grey.withValues(alpha: .6),
                    iconSize: width(context) * .035,
                    margin: EdgeInsets.only(left: 5, right: 16),
                  ),
                  onTap: () async {
                    DateTime? dateTime = await callCalendar(context);
                    String date = formatDate2(dateTime);
                    textFieldController!.text = date;
                  },
                )
              else
                CustomTextField(
                  controller: textFieldController!,
                  hintText: textFieldHint ?? '',
                  formLabel: textFormLabel ?? '',
                  maxLines: 1,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
