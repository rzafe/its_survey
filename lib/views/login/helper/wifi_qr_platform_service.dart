import 'package:flutter/services.dart';
import 'wifi_qr_parser.dart';

class WifiQrPlatformService {
  static const MethodChannel _channel = MethodChannel('wifi_qr_connector');

  static Future<Map<String, dynamic>> connectWifiQr(WifiQrData wifi) async {
    final result = await _channel.invokeMethod<dynamic>('connectWifiQr', {
      'ssid': wifi.ssid,
      'password': wifi.password,
      'security': wifi.security,
      'hidden': wifi.hidden,
    });

    return Map<String, dynamic>.from(result as Map);
  }

  static Future<Map<String, dynamic>> getWifiStatus() async {
    final result = await _channel.invokeMethod<dynamic>('getWifiStatus');
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<List<String>> getAvailableWifiSsids() async {
    final result = await _channel.invokeMethod<dynamic>(
      'getAvailableWifiSsids',
    );

    return (result as List<dynamic>)
        .map((ssid) => ssid.toString().trim())
        .where((ssid) => ssid.isNotEmpty)
        .toList(growable: false);
  }
}
