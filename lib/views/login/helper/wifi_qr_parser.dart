class WifiQrData {
  final String ssid;
  final String password;
  final String security;
  final bool hidden;

  const WifiQrData({
    required this.ssid,
    required this.password,
    required this.security,
    required this.hidden,
  });
}

class WifiQrParser {
  static WifiQrData? tryParse(String raw) {
    final value = raw.trim();
    if (!value.startsWith('WIFI:')) return null;

    final content = value.substring(5);
    final tokens = _splitWifiPayload(content);

    String ssid = '';
    String password = '';
    String security = '';
    bool hidden = false;

    for (final token in tokens) {
      if (token.startsWith('S:')) {
        ssid = _unescape(token.substring(2));
      } else if (token.startsWith('P:')) {
        password = _unescape(token.substring(2));
      } else if (token.startsWith('T:')) {
        security = _unescape(token.substring(2));
      } else if (token.startsWith('H:')) {
        hidden = token.substring(2).toLowerCase() == 'true';
      }
    }

    if (ssid.isEmpty) return null;

    return WifiQrData(
      ssid: ssid,
      password: password,
      security: security,
      hidden: hidden,
    );
  }

  static List<String> _splitWifiPayload(String input) {
    final List<String> result = [];
    final StringBuffer current = StringBuffer();
    bool escaped = false;

    for (int i = 0; i < input.length; i++) {
      final char = input[i];

      if (escaped) {
        current.write(char);
        escaped = false;
        continue;
      }

      if (char == r'\') {
        escaped = true;
        current.write(char);
        continue;
      }

      if (char == ';') {
        result.add(current.toString());
        current.clear();
        continue;
      }

      current.write(char);
    }

    if (current.isNotEmpty) {
      result.add(current.toString());
    }

    return result.where((e) => e.isNotEmpty).toList();
  }

  static String _unescape(String value) {
    return value
        .replaceAll(r'\;', ';')
        .replaceAll(r'\:', ':')
        .replaceAll(r'\\', r'\')
        .trim();
  }
}