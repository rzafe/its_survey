import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../../bloc/common/_common.dart';
import '../../bloc/post_bloc/post_bloc.dart';
import '../../data/model/_model.dart';
import '../../utilities/_utils.dart';
import '../login/_login.dart';
import '../widgets/_widget.dart';
import '../widgets/appbar/_appbar.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> with WidgetsBindingObserver {
  static const MethodChannel _kioskChannel = MethodChannel(
    'com.survey.g8/kiosk',
  );

  double _brightness = 0.5;
  bool _isLoading = true;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<InternetStatus>? _internetSubscription;

  bool _isWifiConnected = false;
  bool _isMobileConnected = false;
  bool _hasInternet = false;

  bool _isWifiEnabled = false;
  bool _isMobileDataEnabled = false;

  final Battery _battery = Battery();
  int _batteryLevel = 0;

  bool _isUpdating = false;
  double _updateProgress = 0.0;

  final PostBloc _postBloc = PostBloc();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initBattery();
    _loadBrightness();
    _initWifiStatus();
    _initNetworkToggles();

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      _handleConnectivityChanged,
    );

    _initInternetChecker();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _internetSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _initNetworkToggles();
    }
  }

  void _initBattery() async {
    _batteryLevel = await _battery.batteryLevel;

    _battery.onBatteryStateChanged.listen((BatteryState state) async {
      final level = await _battery.batteryLevel;
      if (!mounted) return;
      setState(() {
        _batteryLevel = level;
      });
    });

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadBrightness() async {
    try {
      final double currentBrightness = await ScreenBrightness().current;

      if (!mounted) return;

      setState(() {
        _brightness = currentBrightness.clamp(0.1, 1.0).toDouble();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Failed to load brightness: $e');

      if (!mounted) return;

      setState(() {
        _brightness = 0.5;
        _isLoading = false;
      });
    }
  }

  Future<void> _setBrightness(double value) async {
    final double safeValue = value.clamp(0.1, 1.0).toDouble();

    setState(() {
      _brightness = safeValue;
    });

    try {
      await ScreenBrightness().setScreenBrightness(safeValue);
    } catch (e) {
      debugPrint('Failed to set brightness: $e');
    }
  }

  /// Wifi ---------------------------------------------------------------------
  Future<void> _initWifiStatus() async {
    final results = await Connectivity().checkConnectivity();
    _setWifiStatus(results);
  }

  void _handleConnectivityChanged(List<ConnectivityResult> results) {
    _setWifiStatus(results);
  }

  void _setWifiStatus(List<ConnectivityResult> results) async {
    if (!mounted) return;

    bool wifi = results.contains(ConnectivityResult.wifi);
    bool mobile = results.contains(ConnectivityResult.mobile);

    setState(() {
      _isWifiConnected = wifi;
      _isMobileConnected = mobile;
    });

    if (wifi && _isMobileDataEnabled) {
      setState(() => _isMobileDataEnabled = false);
      await _kioskChannel.invokeMethod('setMobileDataEnabled', {'enabled': false});
    } else if (mobile && _isWifiEnabled) {
      setState(() => _isWifiEnabled = false);
      await _kioskChannel.invokeMethod('setWifiEnabled', {'enabled': false});
    }
  }

  Future<void> _initInternetChecker() async {
    final status = await InternetConnection().hasInternetAccess;

    if (!mounted) return;

    setState(() {
      _hasInternet = status;
    });

    _internetSubscription = InternetConnection().onStatusChange.listen((
        InternetStatus status,
        ) {
      if (!mounted) return;

      setState(() {
        _hasInternet = status == InternetStatus.connected;
      });
    });
  }

  Future<void> _initNetworkToggles() async {
    try {
      final isWifi = await _kioskChannel.invokeMethod<bool>('isWifiEnabled') ?? false;
      final isMobile = await _kioskChannel.invokeMethod<bool>('isMobileDataEnabled') ?? false;
      if (!mounted) return;
      setState(() {
        _isWifiEnabled = isWifi;
        _isMobileDataEnabled = isMobile;
      });
    } catch (e) {
      debugPrint('Failed to load network toggles: $e');
    }
  }

  Future<void> _toggleWifi(bool value) async {
    setState(() {
      _isWifiEnabled = value;
      if (value) _isMobileDataEnabled = false;
    });
    try {
      await _kioskChannel.invokeMethod('setWifiEnabled', {'enabled': value});
      if (value) {
        await _kioskChannel.invokeMethod('setMobileDataEnabled', {'enabled': false});
      }
    } catch (e) {
      debugPrint('Failed to toggle Wi-Fi: $e');
    }
  }

  Future<void> _toggleMobileData(bool value) async {
    if (value) {
      final hasSim = await _kioskChannel.invokeMethod<bool>('hasSimCard') ?? false;
      if (!hasSim) {
        if (mounted) {
          showSnackBarError(context, message: "No SIM card detected.");
        }
        return;
      }
    }

    setState(() {
      _isMobileDataEnabled = value;
      if (value) _isWifiEnabled = false;
    });
    try {
      final success = await _kioskChannel.invokeMethod<bool>('setMobileDataEnabled', {'enabled': value});
      printDebug(success, title: 'Mobile Data Toggle');
      
      if (value) {
        await _kioskChannel.invokeMethod('setWifiEnabled', {'enabled': false});
      }
    } catch (e) {
      debugPrint('Failed to toggle Mobile Data: $e');
      if (mounted) {
        showSnackBarError(context, message: "Error toggling Mobile Data");
      }
    }
  }

  void _openWifiQrScanner(BuildContext context) async {
    routes.pushNav(
      context,
      widget: WifiScanView(),
    );
  }

  Future<void> _disableKioskMode(BuildContext context) async {
    try {
      final success = await _kioskChannel.invokeMethod<bool>('setKioskEnabled', {'enabled': false});
      if (!context.mounted) return;
      
      if (success == true) {
        showSnackBarNormal(context, message: "Kiosk mode disabled successfully.");
      } else {
        showSnackBarError(context, message: "Failed to disable kiosk mode.");
      }
    } on PlatformException catch (e) {
      if (!context.mounted) return;
      showSnackBarError(context, message: "Error disabling kiosk mode: ${e.message}");
    }
  }

  Future<void> _updateApp(String? apkLink) async {
    String apkUrl = apkLink ?? apkUrlDefault;
    
    setState(() {
      _isUpdating = true;
      _updateProgress = 0.0;
    });

    try {
      if (!mounted) return;
      showSnackBar(
        context,
        message: "Downloading update...",
        backgroundColor: Colors.blue,
      );

      final dir = await getTemporaryDirectory();
      final savePath = '${dir.path}/app-release.apk';
      
      final dio = Dio();
      await dio.download(
        apkUrl,
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && mounted) {
            setState(() {
              _updateProgress = received / total;
            });
          }
        },
      );
      
      if (!mounted) return;
      showSnackBarNormal(context, message: "Download complete. Installing...");
      
      await _kioskChannel.invokeMethod('installApk', {'apkPath': savePath});

    } catch (e) {
      debugPrint('Update failed: $e');
      if (mounted) {
        showSnackBarError(context, message: "Failed to update app: $e");
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  Future<String>? _getAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final version = packageInfo.version;

      printDebug(version, title: 'Version');
      return version;
    } catch (e) {
      printDebug("Failed to get app version: $e");
      return "0.0.0"; // fallback version
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PostBloc, PostState>(
      bloc: _postBloc,
      listener: (context, state) async {
        final loadingCubit = context.read<LoadingCubit>();

        if (state is PostLoadingState || state is FetchLoadingState) {
          loadingCubit.emitSetValue(true);
          return;
        }

        loadingCubit.emitSetValue(false);

        if (state is PostInternetErrorState) {
          showSnackBarError(context, message: Common.noInternet);
        } else if (state is PostSeverErrorState) {
          showSnackBarError(context, message: "Server error.");
        } else if (state is FetchAppVersionErrorState) {
          showSnackBarError(context, message: Common.somethingWrong);
        } else if (state is FetchAppVersionSuccessState) {
          AppVersion appVersion = AppVersion.fromJson(state.apiResult.result);

          String myAppVersion = await _getAppVersion() ?? '0.0.0';
          Version current = Version.parse(myAppVersion);
          Version latest = Version.parse(appVersion.version ?? '0.0.0');

          if (current < latest) {
            printDebug("Update available");
            _updateApp(appVersion.url);
          } else if (current > latest) {
            printDebug("App is ahead (rare case)");
          } else {
            printDebug("Up to date");
            showSnackBarNormal(context, message: 'App is up to date.');
          }
        }
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            Scaffold(
              backgroundColor: premiumSurface,
              appBar: appBarWidget(
                context,
                title: 'Settings',
                iconColor: premiumTextPrimary,
                backgroundColor: Colors.white,
              ),
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// ================= BATTERY =================
                      _sectionTitle("Battery"),
                      _card(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.battery_2_bar_sharp,
                                  color: secondaryColor,
                                ),
                                const SizedBox(width: 8),
                                CustomText(
                                  title: "Battery Percentage",
                                  fontWeight: FontWeight.w600,
                                ),
                                const Spacer(),
                                CustomText(
                                  title: "$_batteryLevel%",
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      Gap(20),

                      /// ================= DISPLAY =================
                      _sectionTitle("Display"),
                      _card(
                        child: _isLoading
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20),
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            : Column(
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.brightness_6,
                                        color: secondaryColor,
                                      ),
                                      const SizedBox(width: 8),
                                      CustomText(
                                        title: "Brightness",
                                        fontWeight: FontWeight.w600,
                                      ),
                                      const Spacer(),
                                      CustomText(
                                        title: "${(_brightness * 100).round()}%",
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: _brightness,
                                    min: 0.1,
                                    max: 1.0,
                                    activeColor: secondaryColor,
                                    onChanged: _setBrightness,
                                  ),
                                ],
                              ),
                      ),

                      const SizedBox(height: 20),

                      /// ================= NETWORK =================
                      _sectionTitle("Network"),
                      _card(
                        child: Column(
                          children: [
                            _switchTile(
                              icon: Icons.wifi,
                              title: "Wi-Fi",
                              value: _isWifiEnabled,
                              onChanged: _toggleWifi,
                            ),
                            const Divider(),
                            _switchTile(
                              icon: Icons.cell_tower,
                              title: "Mobile Data",
                              value: _isMobileDataEnabled,
                              onChanged: _toggleMobileData,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      _card(
                        child: Column(
                          children: [
                            if (_isWifiEnabled) ...[
                              CustomButton(
                                title: "Scan Wi-Fi QR Code",
                                buttonWidth: double.infinity,
                                textColor: secondaryColor,
                                buttonColor: Colors.white,
                                borderColor: secondaryColor,
                                onTap: () => _openWifiQrScanner(context),
                              ),
                              CustomButton(
                                title: "Manual Connect Wi-Fi",
                                buttonWidth: double.infinity,
                                textColor: secondaryColor,
                                buttonColor: Colors.white,
                                borderColor: secondaryColor,
                                margin: EdgeInsets.only(top: 10),
                                onTap: () {
                                  routes.pushNav(context,
                                    widget: WifiManualSetupView(),
                                  );
                                },
                              ),
                            ],

                            const SizedBox(height: 12),

                            /// Connection Badge
                            _statusBadge(
                              label: _isWifiConnected
                                  ? "Connected to Wi-Fi"
                                  : _isMobileConnected
                                  ? "Using Mobile Data"
                                  : "No Network",
                              isGood: _isWifiConnected ||
                                  _isMobileConnected,
                            ),

                            const SizedBox(height: 8),

                            _statusBadge(
                              label: _hasInternet
                                  ? "Internet Available"
                                  : "No Internet",
                              isGood: _hasInternet,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      /// ================= ACTIONS =================
                      _sectionTitle("Actions"),
                      _card(
                        child: CustomButton(
                          title: "Update App",
                          buttonWidth: double.infinity,
                          textColor: Colors.white,
                          buttonColor: secondaryColor,
                          onTap: () {
                            if (!_isUpdating) {
                              _postBloc.add(
                                FetchAppVersionEvent(
                                  osType: 'android',
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            /// UPDATE OVERLAY
            if (_isUpdating)
              Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.black.withValues(alpha: 0.5),
                child: Center(
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          CustomText(
                            title:_updateProgress >= 1
                                ? "Installing..."
                                : "Downloading ${( _updateProgress * 100).toStringAsFixed(0)}%",
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CustomText(
        title: title,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        textColor: Colors.grey[600],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return SizedBox(
      width: double.infinity,
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: secondaryColor,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: CustomText(
            title: title,
          ),
        ),
        Switch(
          value: value,
          activeTrackColor: secondaryColor.withValues(alpha: 0.5),
          activeThumbColor: secondaryColor,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _statusBadge({
    required String label,
    required bool isGood,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isGood
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: CustomText(
        title: label,
        textColor: isGood ? Colors.green : Colors.red,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}