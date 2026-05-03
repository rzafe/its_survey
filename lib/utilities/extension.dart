
extension StringExt on String? {
  String toUpperSafe({String fallback = ""}) {
    if (this == null || this!.trim().isEmpty) {
      return fallback.toUpperCase();
    }
    return this!.toUpperCase();
  }

  String toLowerSafe({String fallback = ""}) {
    if (this == null || this!.trim().isEmpty) {
      return fallback.toLowerCase();
    }
    return this!.toLowerCase();
  }

  String toTextSafe({String fallback = ""}) {
    final value = this?.trim();
    if (value == null || value.isEmpty) {
      return fallback;
    }
    return value;
  }
}