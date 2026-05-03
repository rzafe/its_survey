import 'package:flutter/services.dart';

class MobileDataManager {
  static const MethodChannel _channel =
  MethodChannel('com.survey.g8/mobile_data');

  static Future<Map<dynamic, dynamic>> getNetworkStatus() async {
    final result = await _channel.invokeMethod('getNetworkStatus');
    return Map<dynamic, dynamic>.from(result as Map);
  }

  static Future<Map<dynamic, dynamic>> ensureBestNetwork() async {
    final result = await _channel.invokeMethod('ensureBestNetwork');
    return Map<dynamic, dynamic>.from(result as Map);
  }

  static Future<bool> isDeviceOwner() async {
    final result = await _channel.invokeMethod('isDeviceOwner');
    return result == true;
  }

  static Future<bool> isInKioskMode() async {
    final result = await _channel.invokeMethod('isInKioskMode');
    return result == true;
  }
}