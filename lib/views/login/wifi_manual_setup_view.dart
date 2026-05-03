import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import 'helper/wifi_qr_platform_service.dart';
import '../widgets/_widget.dart';

class WifiManualSetupView extends StatefulWidget {
  const WifiManualSetupView({super.key});

  @override
  State<WifiManualSetupView> createState() => _WifiManualSetupViewState();
}

class _WifiManualSetupViewState extends State<WifiManualSetupView> {
  final TextEditingController _ssidController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  static const MethodChannel _wifiChannel = MethodChannel('wifi_qr_connector');

  bool _obscurePassword = true;
  bool _isConnecting = false;
  String? _statusMessage;
  String? _statusStage;
  bool? _isSuccess;

  @override
  void dispose() {
    _ssidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _connect() async {
    FocusScope.of(context).unfocus();

    final ssid = _ssidController.text.trim();
    final password = _passwordController.text;

    if (ssid.isEmpty) {
      setState(() {
        _statusMessage = 'Please enter Wi-Fi name (SSID)';
        _statusStage = 'invalid_input';
        _isSuccess = false;
      });
      return;
    }

    setState(() {
      _isConnecting = true;
      _statusMessage = null;
      _statusStage = null;
      _isSuccess = null;
    });

    try {
      final Map<dynamic, dynamic>? result = await _wifiChannel
          .invokeMethod('connectWifiQr', {
            'ssid': ssid,
            'password': password,
            'security': password.isEmpty ? 'NOPASS' : 'WPA',
            'hidden': false,
          });

      final String stage = result?['stage']?.toString() ?? '';
      final String message = result?['message']?.toString() ?? 'Unknown error';
      final bool connected =
          stage == 'device_using_wifi_with_internet' ||
          stage == 'device_using_wifi_no_validated_internet' ||
          stage == 'joined_ssid_but_not_active_network';

      if (connected) {
        try {
          await _wifiChannel.invokeMethod('finishWifiQrOnboarding', {
            'resumeManagedWifi': false,
          });
        } catch (_) {
          // Best-effort cleanup for the native onboarding flag.
        }
      }

      if (mounted) {
        setState(() {
          _isConnecting = false;
          _isSuccess = connected;
          _statusStage = stage;
          _statusMessage = connected
              ? 'Successfully connected to "$ssid"'
              : message;
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _isSuccess = false;
          _statusStage = 'platform_exception';
          _statusMessage = 'Error connecting: ${e.message}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _isSuccess = false;
          _statusStage = 'exception';
          _statusMessage = 'Error: $e';
        });
      }
    }
  }

  Future<void> _openWifiSettings() async {
    try {
      final opened = await _wifiChannel.invokeMethod<bool>('openWifiSettings');
      if (!mounted || opened == true) return;

      setState(() {
        _statusMessage = 'Could not open Wi-Fi settings';
        _isSuccess = false;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Could not open Wi-Fi settings: ${e.message}';
        _isSuccess = false;
      });
    }
  }

  bool get _shouldShowWifiSettingsAction {
    return _statusStage == 'saved_network_not_joined' ||
        _statusStage == 'suggestion_added_not_joined' ||
        _statusStage == 'add_network_failed' ||
        _statusStage == 'user_cancelled_add_network';
  }

  bool _isGranted(PermissionStatus status) {
    return status == PermissionStatus.granted ||
        status == PermissionStatus.limited;
  }

  Future<bool> _ensureWifiPickerPermissions() async {
    if (Theme.of(context).platform != TargetPlatform.android) {
      return true;
    }

    final locationStatus = await Permission.locationWhenInUse.request();
    if (!_isGranted(locationStatus)) {
      return false;
    }

    try {
      await Permission.nearbyWifiDevices.request();
    } catch (_) {
      // Older Android versions can still provide scan results without this.
    }

    return true;
  }

  Future<void> _selectSsid() async {
    FocusScope.of(context).unfocus();

    final hasPermission = await _ensureWifiPickerPermissions();
    if (!hasPermission) {
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Location permission is required to load Wi-Fi networks';
        _isSuccess = false;
      });
      return;
    }

    if (!mounted) return;

    final selectedSsid = await showDialog<String>(
      context: context,
      builder: (_) => _WifiSsidPickerDialog(initialSsid: _ssidController.text),
    );

    if (!mounted || selectedSsid == null) return;
    if (selectedSsid.trim().isEmpty) return;

    setState(() {
      _ssidController.text = selectedSsid.trim();
      _statusMessage = null;
      _statusStage = null;
      _isSuccess = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: const Color(0xFF080C18),
          body: Stack(
            children: [
              _buildBg(),
              SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(),
                    const SizedBox(height: 16),
                    _buildTitle(),
                    const SizedBox(height: 32),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildSsidSelector(),
                            const SizedBox(height: 20),
                            _buildTextField(
                              controller: _passwordController,
                              label: 'Password',
                              icon: Icons.lock_outline_rounded,
                              isPassword: true,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _connect(),
                            ),
                            const SizedBox(height: 40),
                            _buildConnectButton(),
                            if (_statusMessage != null) ...[
                              const SizedBox(height: 24),
                              _buildStatusMessage(),
                              if (_shouldShowWifiSettingsAction) ...[
                                const SizedBox(height: 12),
                                _buildWifiSettingsButton(),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBg() {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF080C18), Color(0xFF10172A), Color(0xFF080C18)],
              stops: [0, 0.5, 1],
            ),
          ),
        ),
        Positioned(
          top: -80,
          left: 0,
          right: 0,
          child: Container(
            height: 240,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF2979FF).withValues(alpha: 0.12),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          _GlassButton(
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white70,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return Column(
      children: [
        const CustomText(
          title: 'Manual Setup',
          textColor: Colors.white,
          fontSize: 30,
          fontWeight: FontWeight.w800,
        ),
        const SizedBox(height: 6),
        CustomText(
          title: 'Enter network details to connect',
          textColor: Colors.white70,
          fontSize: 14,
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    TextInputAction textInputAction = TextInputAction.done,
    Function(String)? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && _obscurePassword,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          prefixIcon: Icon(icon, color: Colors.white.withValues(alpha: 0.5)),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildSsidSelector() {
    final selectedSsid = _ssidController.text.trim();
    final hasSelection = selectedSsid.isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isConnecting ? null : _selectSsid,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Icon(
                Icons.wifi_rounded,
                color: Colors.white.withValues(alpha: 0.5),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wi-Fi Name (SSID)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasSelection
                          ? selectedSsid
                          : 'Tap to choose a Wi-Fi network',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hasSelection
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.35),
                        fontSize: 16,
                        fontWeight: hasSelection
                            ? FontWeight.w500
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectButton() {
    return SizedBox(
      height: 56,
      child: FilledButton(
        onPressed: _isConnecting ? null : _connect,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF2979FF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isConnecting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : const CustomText(
                title: 'Connect',
                textColor: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
      ),
    );
  }

  Widget _buildStatusMessage() {
    final color = _isSuccess == true
        ? const Color(0xFF00C853)
        : const Color(0xFFFF1744);
    final icon = _isSuccess == true
        ? Icons.check_circle_outline_rounded
        : Icons.error_outline_rounded;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: CustomText(
              title: _statusMessage ?? '',
              textColor: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWifiSettingsButton() {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _isConnecting ? null : _openWifiSettings,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(Icons.settings_rounded, color: Colors.white),
        label: const Text(
          'Open Wi-Fi Settings',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
class _GlassButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _GlassButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// ----------------------------------------------------------------------------
class _WifiSsidPickerDialog extends StatefulWidget {
  final String initialSsid;

  const _WifiSsidPickerDialog({required this.initialSsid});

  @override
  State<_WifiSsidPickerDialog> createState() => _WifiSsidPickerDialogState();
}

class _WifiSsidPickerDialogState extends State<_WifiSsidPickerDialog> {
  late Future<List<String>> _ssidsFuture;
  late final TextEditingController _manualController;
  bool _showManualEntry = false;
  bool _isClosing = false;

  String get _currentSsid => widget.initialSsid.trim();

  @override
  void initState() {
    super.initState();
    _ssidsFuture = WifiQrPlatformService.getAvailableWifiSsids();
    _manualController = TextEditingController(text: _currentSsid);
  }

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  void _refreshSsids() {
    setState(() {
      _ssidsFuture = WifiQrPlatformService.getAvailableWifiSsids();
    });
  }

  void _openManualEntry() {
    if (_showManualEntry) return;

    setState(() {
      _showManualEntry = true;
    });
  }

  void _showNetworkList() {
    if (!_showManualEntry) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _showManualEntry = false;
    });
  }

  void _close<T>([T? result]) {
    if (_isClosing) return;

    _isClosing = true;
    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop(result);
      }
    });
  }

  void _submitManualEntry() {
    final trimmed = _manualController.text.trim();
    if (trimmed.isEmpty) return;

    _close(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF10172A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          if (_showManualEntry)
            IconButton(
              onPressed: _showNetworkList,
              tooltip: 'Back to Wi-Fi networks',
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white70,
                size: 18,
              ),
            ),
          Expanded(
            child: Text(
              _showManualEntry ? 'Enter Wi-Fi Name' : 'Select Wi-Fi Network',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_showManualEntry)
            IconButton(
              onPressed: _refreshSsids,
              tooltip: 'Refresh networks',
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF2979FF)),
            ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: _showManualEntry
            ? TextField(
                controller: _manualController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Wi-Fi Name (SSID)',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide(color: Color(0xFF2979FF)),
                  ),
                ),
                onSubmitted: (_) => _submitManualEntry(),
              )
            : FutureBuilder<List<String>>(
                future: _ssidsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                      height: 180,
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFF2979FF),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Text(
                      'Could not load nearby Wi-Fi networks. Tap refresh to try again or enter one manually.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        height: 1.5,
                      ),
                    );
                  }

                  final ssids = snapshot.data ?? const <String>[];
                  if (ssids.isEmpty) {
                    return Text(
                      'No nearby Wi-Fi networks found. Tap refresh to scan again or enter one manually.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        height: 1.5,
                      ),
                    );
                  }

                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: ssids.length,
                      separatorBuilder: (context, index) => Divider(
                        color: Colors.white.withValues(alpha: 0.08),
                        height: 1,
                      ),
                      itemBuilder: (context, index) {
                        final ssid = ssids[index];
                        final isSelected = ssid == _currentSsid;

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            isSelected
                                ? Icons.check_circle_rounded
                                : Icons.wifi_rounded,
                            color: isSelected
                                ? const Color(0xFF2979FF)
                                : Colors.white.withValues(alpha: 0.7),
                          ),
                          title: Text(
                            ssid,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Color(0xFF2979FF),
                                )
                              : null,
                          onTap: () => _close(ssid),
                        );
                      },
                    ),
                  );
                },
              ),
      ),
      actions: _showManualEntry
          ? [
              TextButton(onPressed: _close, child: const Text('Cancel')),
              FilledButton(
                onPressed: _submitManualEntry,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2979FF),
                ),
                child: const Text('Use Network'),
              ),
            ]
          : [
              TextButton(onPressed: _close, child: const Text('Cancel')),
              TextButton.icon(
                onPressed: _refreshSsids,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
              ),
              TextButton(
                onPressed: _openManualEntry,
                child: const Text('Enter Manually'),
              ),
            ],
    );
  }
}
