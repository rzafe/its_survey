import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class DynamicDatePickerField extends StatefulWidget {
  final TextEditingController controller;
  final TextEditingController? ageController;
  final String hintText;
  final Color borderColor;
  final Color backgroundColor;
  final IconData icon;
  final DateTime? initialDate;
  final Function(DateTime)? onDateChanged;

  const DynamicDatePickerField({
    super.key,
    required this.controller,
    this.ageController,
    this.hintText = "Select Date",
    this.borderColor = Colors.grey,
    this.backgroundColor = Colors.white,
    this.icon = Icons.calendar_today,
    this.initialDate,
    this.onDateChanged,
  });

  @override
  State<DynamicDatePickerField> createState() => _DynamicDatePickerFieldState();
}

class _DynamicDatePickerFieldState extends State<DynamicDatePickerField> {
  DateTime? selectedDate;

  int _calculateAge(DateTime birthDate) {
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        // Determine initial date dynamically
        DateTime initial = widget.initialDate ?? DateTime(2000, 1, 1);
        if (widget.controller.text.isNotEmpty) {
          try {
            final parts = widget.controller.text.split('/');
            initial = DateTime(
              int.parse(parts[2]),
              int.parse(parts[0]),
              int.parse(parts[1]),
            );
          } catch (_) {}
        }

        // Show date picker
        final picked = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: DateTime(1970),
          lastDate: DateTime.now(),
          helpText: "Pumili ng Petsa ng Kapanganakan",
          cancelText: "Kanselahin",
          confirmText: "Piliin",
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: Colors.green,
                  onPrimary: Colors.white,
                  onSurface: Colors.black,
                ),
              ),
              child: child!,
            );
          },
        );

        if (picked != null) {
          setState(() {
            selectedDate = picked;
            widget.controller.text =
            "${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}/${picked.year}";

            // Auto update age field if provided
            if (widget.ageController != null) {
              widget.ageController!.text = _calculateAge(picked).toString();
            }

            if (widget.onDateChanged != null) {
              widget.onDateChanged!(picked);
            }
          });
        }
      },
      child: AbsorbPointer(
        child: TextField(
          controller: widget.controller,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: TextStyle(color: Colors.grey,  fontSize: 14, ),
            filled: true,
            fillColor: widget.controller.text.isNotEmpty
                ? widget.backgroundColor.withOpacity(0.9)
                : widget.backgroundColor,
            prefixIcon: Icon(widget.icon, color: Colors.grey, size: 20,),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: widget.borderColor, width: .5),
              borderRadius: BorderRadius.circular(20),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Colors.green, width: .5),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          readOnly: true,
        ),
      ),
    );
  }
}

class SimpleDatePickerField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final Color borderColor;
  final Color backgroundColor;
  final ValueChanged<DateTime>? onDateChanged;

  const SimpleDatePickerField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.borderColor,
    required this.backgroundColor,
    this.onDateChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(1970),
          lastDate: DateTime.now(),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: Colors.green,
                  onPrimary: Colors.white,
                  onSurface: Colors.black,
                ),
              ),
              child: child!,
            );
          },
        );

        if (picked != null) {
          final formatted = DateFormat('MM/dd/yyyy').format(picked);
          controller.text = formatted;
          if (onDateChanged != null) onDateChanged!(picked);
        }
      },
      child: AbsorbPointer(
        child: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: borderColor,  fontSize: 14, ),
            filled: true,
            fillColor: backgroundColor,
            prefixIcon: const Icon(Icons.calendar_month, color: Colors.grey),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.green, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          ),
        ),
      ),
    );
  }
}

