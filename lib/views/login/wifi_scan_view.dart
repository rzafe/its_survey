import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import 'helper/wifi_qr_parser.dart';
import 'helper/wifi_qr_platform_service.dart';

/// ─── State ──────────────────────────────────────────────────────────────────
enum _ScanState { idle, processing, success, failed }

/// ─── Page ───────────────────────────────────────────────────────────────────
class WifiScanView extends StatefulWidget {
  const WifiScanView({super.key});

  @override
  State<WifiScanView> createState() => _WifiScanViewState();
}

class _WifiScanViewState extends State<WifiScanView>
    with TickerProviderStateMixin {
  // Controllers
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );
  late final AnimationController _scanLineCtrl;
  late final Animation<double> _scanLineAnim;
  late final AnimationController _resultCtrl;
  late final Animation<double> _resultScale;
  late final Animation<double> _resultFade;

  // State
  _ScanState _state = _ScanState.idle;
  bool _hasPermission = false;
  bool _torch = false;
  WifiQrData? _wifiData;
  String _statusMessage = 'Point the camera at a Wi-Fi QR code';

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    _scanLineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _scanLineAnim =
        CurvedAnimation(parent: _scanLineCtrl, curve: Curves.easeInOut);

    _resultCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _resultScale =
        CurvedAnimation(parent: _resultCtrl, curve: Curves.elasticOut);
    _resultFade =
        CurvedAnimation(parent: _resultCtrl, curve: Curves.easeIn);

    _requestPermissions();
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _scanLineCtrl.dispose();
    _resultCtrl.dispose();
    super.dispose();
  }

  // ── Permissions ────────────────────────────────────────────────────────────
  Future<void> _requestPermissions() async {
    final camera = await Permission.camera.request();
    PermissionStatus? location;
    if (Theme.of(context).platform == TargetPlatform.android) {
      location = await Permission.locationWhenInUse.request();
    }
    if (!mounted) return;
    setState(() {
      _hasPermission = camera.isGranted &&
          (location == null || location.isGranted || location.isLimited);
    });
  }

  // ── Torch ──────────────────────────────────────────────────────────────────
  Future<void> _toggleTorch() async {
    await _scannerController.toggleTorch();
    if (!mounted) return;
    setState(() => _torch = !_torch);
  }

  // ── Detection ──────────────────────────────────────────────────────────────
  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_state == _ScanState.processing || _state == _ScanState.success) return;

    final raw = capture.barcodes.isNotEmpty
        ? capture.barcodes.first.rawValue
        : null;
    if (raw == null || raw.trim().isEmpty) return;

    final wifi = WifiQrParser.tryParse(raw);
    if (wifi == null) {
      HapticFeedback.mediumImpact();
      setState(() {
        _state = _ScanState.failed;
        _statusMessage = 'Not a Wi-Fi QR code. Try again.';
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() {
          _state = _ScanState.idle;
          _statusMessage = 'Point the camera at a Wi-Fi QR code';
        });
      }
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _state = _ScanState.processing;
      _wifiData = wifi;
      _statusMessage = 'Connecting to "${wifi.ssid}"…';
    });

    await _scannerController.stop();
    _resultCtrl.reset();

    try {
      final result = await WifiQrPlatformService.connectWifiQr(wifi);
      if (!mounted) return;

      final stage = result['stage']?.toString() ?? '';
      final connected = stage == 'device_using_wifi_with_internet' ||
          stage == 'device_using_wifi_no_validated_internet' ||
          stage == 'joined_ssid_but_not_active_network';

      setState(() {
        _state = connected ? _ScanState.success : _ScanState.failed;
        _statusMessage = connected
            ? 'Successfully connected to "${wifi.ssid}"'
            : result['message']?.toString() ?? 'Could not connect. Try again.';
      });

      _resultCtrl.forward();
      HapticFeedback.heavyImpact();

      if (connected) {
        await const MethodChannel('wifi_qr_connector').invokeMethod(
          'finishWifiQrOnboarding',
          {'resumeManagedWifi': false},
        );
        if (!mounted) return;
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) Navigator.of(context).pop(result);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _ScanState.failed;
        _statusMessage = 'Error: $e';
      });
      _resultCtrl.forward();
    }
  }

  Future<void> _scanAgain() async {
    _resultCtrl.reset();
    setState(() {
      _state = _ScanState.idle;
      _wifiData = null;
      _statusMessage = 'Point the camera at a Wi-Fi QR code';
    });
    await _scannerController.start();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  Color get _accent => switch (_state) {
        _ScanState.success    => const Color(0xFF00C853),
        _ScanState.failed     => const Color(0xFFFF1744),
        _ScanState.processing => const Color(0xFFFFAB00),
        _ScanState.idle       => const Color(0xFF2979FF),
      };

  String get _stateLabel => switch (_state) {
        _ScanState.idle       => 'Ready to Scan',
        _ScanState.processing => 'Connecting…',
        _ScanState.success    => 'Connected',
        _ScanState.failed     => 'Connection Failed',
      };

  IconData get _stateIcon => switch (_state) {
        _ScanState.idle       => Icons.qr_code_scanner_rounded,
        _ScanState.processing => Icons.wifi_find_rounded,
        _ScanState.success    => Icons.wifi_rounded,
        _ScanState.failed     => Icons.wifi_off_rounded,
      };

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF080C18),
        body: !_hasPermission
            ? _buildPermissionState()
            : Stack(
                children: [
                  _buildBg(),
                  SafeArea(
                    child: Column(
                      children: [
                        _buildTopBar(),
                        const SizedBox(height: 16),
                        _buildTitle(),
                        const SizedBox(height: 28),
                        Expanded(child: _buildScanner()),
                        _buildBottomPanel(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ── Background ─────────────────────────────────────────────────────────────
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
        // Subtle top glow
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

  // ── Top bar ────────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          _GlassButton(
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white70, size: 18),
          ),
          const Spacer(),
          _GlassButton(
            onTap: _toggleTorch,
            highlighted: _torch,
            highlightColor: const Color(0xFFFFD600),
            child: Icon(
              _torch
                  ? Icons.flashlight_on_rounded
                  : Icons.flashlight_off_rounded,
              color: _torch ? const Color(0xFFFFD600) : Colors.white70,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // ── Title ──────────────────────────────────────────────────────────────────
  Widget _buildTitle() {
    return Column(
      children: [
        const Text(
          'Wi-Fi Setup',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Scan your Wi-Fi QR code to connect',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.45),
            fontSize: 14,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }

  // ── Scanner ────────────────────────────────────────────────────────────────
  Widget _buildScanner() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Camera feed
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: MobileScanner(
                  controller: _scannerController,
                  onDetect: _onDetect,
                ),
              ),

              // Dim overlay when not idle
              if (_state != _ScanState.idle)
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Container(color: Colors.black.withValues(alpha: 0.6)),
                ),

              // Corner brackets
              IgnorePointer(child: _CornerBrackets(color: _accent)),

              // Scan line (idle only)
              if (_state == _ScanState.idle)
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _scanLineAnim,
                    builder: (_, __) =>
                        _ScanLine(progress: _scanLineAnim.value, color: _accent),
                  ),
                ),

              // Center overlay
              if (_state != _ScanState.idle) Center(child: _buildOverlay()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlay() {
    if (_state == _ScanState.processing) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: _accent,
              strokeCap: StrokeCap.round,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Connecting…',
            style: TextStyle(
              color: _accent,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          if (_wifiData != null) ...[
            const SizedBox(height: 6),
            Text(
              _wifiData!.ssid,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 13,
              ),
            ),
          ],
        ],
      );
    }

    return ScaleTransition(
      scale: _resultScale,
      child: FadeTransition(
        opacity: _resultFade,
        child: Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: _accent.withValues(alpha: 0.6), width: 2),
            boxShadow: [
              BoxShadow(
                color: _accent.withValues(alpha: 0.25),
                blurRadius: 32,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Icon(
            _state == _ScanState.success
                ? Icons.check_rounded
                : Icons.close_rounded,
            color: _accent,
            size: 58,
          ),
        ),
      ),
    );
  }

  // ── Bottom panel ───────────────────────────────────────────────────────────
  Widget _buildBottomPanel() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _accent.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.06),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Status row
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_stateIcon, color: _accent, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Align(
                        key: ValueKey(_stateLabel),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _stateLabel,
                          style: TextStyle(
                            color: _accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Align(
                        key: ValueKey(_statusMessage),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _statusMessage,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 12.5,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Detected network chip
          if (_wifiData != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.router_rounded,
                      color: Colors.white.withValues(alpha: 0.35), size: 17),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _wifiData!.ssid,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _wifiData!.security.isEmpty
                          ? 'Open'
                          : _wifiData!.security,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Try again button (failed only)
          if (_state == _ScanState.failed) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _scanAgain,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try Again'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF1744),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],

          // Success auto-dismiss hint
          if (_state == _ScanState.success) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.schedule_rounded,
                    size: 13, color: Colors.white.withValues(alpha: 0.3)),
                const SizedBox(width: 5),
                Text(
                  'Returning automatically…',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.3),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── Permission state ───────────────────────────────────────────────────────
  Widget _buildPermissionState() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: const Color(0xFF2979FF).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF2979FF).withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: const Icon(Icons.camera_alt_outlined,
                    color: Color(0xFF2979FF), size: 44),
              ),
              const SizedBox(height: 28),
              const Text(
                'Camera Permission\nRequired',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Camera and location access are needed to scan\nthe QR code and verify the Wi-Fi network.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _requestPermissions,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Grant Permission'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ─── Glass icon button ──────────────────────────────────────────────────────
class _GlassButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  final bool highlighted;
  final Color highlightColor;

  const _GlassButton({
    required this.onTap,
    required this.child,
    this.highlighted = false,
    this.highlightColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: highlighted
              ? highlightColor.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: highlighted
                ? highlightColor.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// ─── Corner bracket overlay ─────────────────────────────────────────────────
class _CornerBrackets extends StatelessWidget {
  final Color color;
  const _CornerBrackets({required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CornerPainter(color: color));
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;
  const _CornerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 20.0;
    const arm = 30.0;
    const r = 10.0;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Define 4 corners: (cx, cy, dx = horizontal dir, dy = vertical dir)
    final corners = [
      (inset, inset, 1.0, 1.0),
      (size.width - inset, inset, -1.0, 1.0),
      (inset, size.height - inset, 1.0, -1.0),
      (size.width - inset, size.height - inset, -1.0, -1.0),
    ];

    for (final (cx, cy, dx, dy) in corners) {
      final clockwise = (dx > 0 && dy > 0) || (dx < 0 && dy < 0);
      final path = Path()
        ..moveTo(cx + dx * arm, cy)
        ..lineTo(cx + dx * r, cy)
        ..arcToPoint(
          Offset(cx, cy + dy * r),
          radius: const Radius.circular(r),
          clockwise: clockwise,
        )
        ..lineTo(cx, cy + dy * arm);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.color != color;
}

/// ─── Animated scan line ─────────────────────────────────────────────────────
class _ScanLine extends StatelessWidget {
  final double progress;
  final Color color;
  const _ScanLine({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, box) {
      const inset = 20.0;
      final top = inset + (box.maxHeight - inset * 2) * progress;

      return Stack(children: [
        Positioned(
          left: inset,
          right: inset,
          top: top - 1,
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                color.withValues(alpha: 0),
                color,
                color.withValues(alpha: 0),
              ]),
            ),
          ),
        ),
        Positioned(
          left: inset,
          right: inset,
          top: top,
          child: Container(
            height: 24,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color.withValues(alpha: 0.15), Colors.transparent],
              ),
            ),
          ),
        ),
      ]);
    });
  }
}
