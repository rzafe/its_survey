import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../bloc/common/_common.dart';
import '../../bloc/post_bloc/post_bloc.dart';
import '../../data/model/_model.dart';
import '../../utilities/_utils.dart';
import '../dashboard/_dashboard.dart';
import '../survey_form/_survey.dart';
import '../widgets/_widget.dart';
import '_login.dart';

class LoginPinView extends StatefulWidget {
  const LoginPinView({super.key});

  @override
  State<LoginPinView> createState() => _LoginPinViewState();
}

class _LoginPinViewState extends State<LoginPinView> {
  static const MethodChannel _kioskChannel = MethodChannel(
    'com.survey.g8/kiosk',
  );

  final PostBloc _postBloc = PostBloc();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<InternetStatus>? _internetSubscription;

  bool _isSubmitting = false;
  bool _isWifiConnected = false;
  bool _isMobileConnected = false;
  bool _hasInternet = false;
  String? _loginStatusMessage;

  @override
  void initState() {
    super.initState();
    _initWifiStatus();

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      _handleConnectivityChanged,
    );

    _initInternetChecker();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _internetSubscription?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _initWifiStatus() async {
    final results = await Connectivity().checkConnectivity();
    _setWifiStatus(results);
  }

  void _handleConnectivityChanged(List<ConnectivityResult> results) {
    _setWifiStatus(results);
  }

  void _setWifiStatus(List<ConnectivityResult> results) {
    if (!mounted) return;

    setState(() {
      _isWifiConnected = results.contains(ConnectivityResult.wifi);
      _isMobileConnected = results.contains(ConnectivityResult.mobile);
    });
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

  /// ✅ Handle login process (API: username and pinCode)
  Future<void> _handleLogin(BuildContext context) async {
    if (_isSubmitting) return;

    final username = _usernameController.text.trim();
    final pin = _pinController.text.trim();

    if (username.isEmpty) {
      setState(() => _loginStatusMessage = "Please enter your username first.");
      showSnackBarError(context, message: "Please enter your username first.");
      return;
    }

    if (pin.isEmpty) {
      setState(() => _loginStatusMessage = "Please enter your PIN first.");
      showSnackBarError(context, message: "Please enter your PIN first.");
      return;
    }

    if (pin.length != 4) {
      setState(() => _loginStatusMessage = "PIN must be 4 digits.");
      showSnackBarError(context, message: "PIN must be 4 digits.",);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _loginStatusMessage = null;
    });

    _postBloc.add(PostLoginEvent(
      username: username,
      pinCode: pin,
    ));
  }

  Future<bool> _startKioskMode() async {
    try {
      final started = await _kioskChannel.invokeMethod<bool>('startKiosk');
      return started == true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> _stopKioskMode() async {
    try {
      final stopped = await _kioskChannel.invokeMethod<bool>('stopKiosk');
      return stopped == true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  void _openWifiQrScanner(BuildContext context) async {
    routes.pushNav(
      context,
      widget: WifiScanView(),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
      },
      child: BlocListener<PostBloc, PostState>(
        bloc: _postBloc,
        listener: (context, state) async {
          final loadingCubit = context.read<LoadingCubit>();

          if (state is PostLoadingState) {
            loadingCubit.emitSetValue(true);
            return;
          }

          // Any non-loading state should dismiss the global loading overlay.
          loadingCubit.emitSetValue(false);
          if (context.mounted) {
            setState(() => _isSubmitting = false);
          }

          if (state is PostInternetErrorState) {
            if (context.mounted) setState(() => _loginStatusMessage = Common.noInternet);
            if (context.mounted) showSnackBarError(context, message: Common.noInternet);
          } else if (state is PostSeverErrorState) {
            if (context.mounted) setState(() => _loginStatusMessage = "Server error.");
            if (context.mounted) showSnackBarError(context, message: "Server error.");
          } else if (state is PostLoginErrorState) {
            final errorMessage = "Login failed: ${state.apiResult.message}";
            if (context.mounted) setState(() => _loginStatusMessage = errorMessage);
            if (context.mounted) showSnackBarError(context, message: errorMessage);
          } else if (state is PostLoginSuccessState) {
            if (context.mounted) showSnackBarNormal(context, message: "Logged in successfully.");

            UserCredential credential = UserCredential.fromJson(state.apiResult.result);
            credential = credential.copyWith(
              pinCode: _pinController.text.trim(),
            );
            final username = _usernameController.text.trim();

            if (context.mounted) {
              context.read<UserCredentialCubit>().emitSetValue(credential);
              context.read<UserProfileNameCubit>().emitSetValue(username);
            }
            await prefs.saveDataEncrypted('logged_user_name', username);

            if (isKioskEnabled) {
              final kioskStarted = await _startKioskMode();
              if (!kioskStarted) {
                if (context.mounted) {
                  setState(() => _loginStatusMessage =
                      "Logged in, but kiosk mode is not active.");
                }
              } else {
                if (context.mounted) setState(() => _loginStatusMessage = null);
              }
            } else {
              await _stopKioskMode();
              if (context.mounted) setState(() => _loginStatusMessage = null);
            }

            if (context.mounted) {
              routes.pushAndRemoveUntilNav(
                context,
                widget: const DashboardView(),
              );
            }
          }
        },
        child: Stack(
          children: [
            Image.asset(
              Assets.imgBG1,
              fit: BoxFit.fill,
              width: double.infinity,
              height: double.infinity,
            ),
            Scaffold(
              backgroundColor: Colors.transparent,
              extendBodyBehindAppBar: true,
              resizeToAvoidBottomInset: true,
              body: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight:
                              MediaQuery.of(context).size.height * 0.8,
                            ),
                            child: IntrinsicHeight(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Gap(
                                    isTablet
                                        ? height(context) * .15
                                        : height(context) * .15,
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Image.asset(
                                        Assets.appLogo2,
                                        fit: BoxFit.contain,
                                        width: isTablet
                                            ? width(context) * .55
                                            : width(context) * .6,
                                        height: isTablet
                                            ? height(context) * .12
                                            : height(context) * .1,
                                      ),
                                    ],
                                  ),
                                  Gap(
                                    isTablet
                                        ? height(context) * .12
                                        : height(context) * .05,
                                  ),
                                  Center(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        const CustomText(
                                          title: 'Login',
                                          fontSize: 18,
                                          textColor: Colors.black,
                                          fontWeight: FontWeight.normal,
                                          margin: EdgeInsets.fromLTRB(
                                            16,
                                            0,
                                            16,
                                            0,
                                          ),
                                        ),
                                        CustomTextField(
                                          controller: _usernameController,
                                          widthField: isTablet
                                              ? width(context) * .4
                                              : width(context) * .62,
                                          hintText: 'Username',
                                          textAlign: TextAlign.center,
                                          margin: EdgeInsets.only(top: 20),
                                        ),
                                        CustomPinTextField(
                                          controller: _pinController,
                                          width: isTablet
                                              ? isLandscape ? 200.r : 150.r
                                              : 220.r,
                                          margin: const EdgeInsets.fromLTRB(
                                            16,
                                            25,
                                            16,
                                            0,
                                          ),
                                          onCompleted: (String? value) {},
                                        ),
                                        if ((_loginStatusMessage ?? '')
                                            .isNotEmpty)
                                          CustomText(
                                            title: _loginStatusMessage ?? '',
                                            fontSize: 12,
                                            textColor: Colors.red,
                                            textAlign: TextAlign.center,
                                            margin: const EdgeInsets.only(
                                              top: 10,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Gap(
                                    isTablet
                                        ? height(context) * .05
                                        : height(context) * .06,
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CustomButton(
                                        title: _isSubmitting
                                            ? 'LOGGING IN...'
                                            : 'LOG IN',
                                        buttonWidth: isTablet
                                            ? width(context) * .25
                                            : width(context) * .4,
                                        buttonColor: secondaryColor,
                                        borderRadius: 25,
                                        paddingButton:
                                        const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        onTap: _isSubmitting
                                            ? null
                                            : () => _handleLogin(context),
                                      ),
                                    ],
                                  ),

                                  Gap(80),

                                  // Center(
                                  //   child: CustomButton(
                                  //     title: 'SETTINGS',
                                  //     buttonWidth: isTablet
                                  //         ? width(context) * .25
                                  //         : width(context) * .4,
                                  //     buttonColor: Colors.white,
                                  //     textColor: secondaryColor,
                                  //     borderColor: secondaryColor,
                                  //     borderRadius: 25,
                                  //     paddingButton:
                                  //     const EdgeInsets.symmetric(
                                  //       horizontal: 16,
                                  //       vertical: 12,
                                  //     ),
                                  //     onTap: () {
                                  //       routes.pushNav(context,
                                  //         widget: SettingsView(),
                                  //       );
                                  //     },
                                  //   ),
                                  // ),

                                  const Gap(12),
                                  // Row(
                                  //   mainAxisAlignment: MainAxisAlignment.center,
                                  //   children: [
                                  //     CustomButton(
                                  //       title: 'SCAN WIFI QR CODE',
                                  //       buttonWidth: isTablet
                                  //           ? width(context) * .35
                                  //           : width(context) * .55,
                                  //       buttonColor: Colors.white,
                                  //       textColor: secondaryColor,
                                  //       borderColor: secondaryColor,
                                  //       borderRadius: 25,
                                  //       paddingButton:
                                  //           const EdgeInsets.symmetric(
                                  //         horizontal: 16,
                                  //         vertical: 12,
                                  //       ),
                                  //       onTap: () =>
                                  //           _openWifiQrScanner(context),
                                  //     ),
                                  //   ],
                                  // ),
                                  // const Gap(10),
                                  // Center(
                                  //   child: CustomText(
                                  //     title: _isWifiConnected
                                  //         ? 'You are connected to Wi-Fi.'
                                  //         : _isMobileConnected
                                  //             ? 'You are connected to Mobile Data.'
                                  //             : 'You are not connected to any network.',
                                  //     fontSize: 12,
                                  //     textColor: _isWifiConnected || _isMobileConnected
                                  //         ? Colors.green
                                  //         : Colors.red,
                                  //     textAlign: TextAlign.center,
                                  //   ),
                                  // ),
                                  // Gap(10),
                                  // Center(
                                  //   child: CustomText(
                                  //     title: _hasInternet
                                  //         ? "Internet Status: Connected"
                                  //         : "Internet Status: No Internet",
                                  //     fontSize: 12,
                                  //     textColor: _hasInternet
                                  //         ? Colors.green
                                  //         : Colors.red,
                                  //     fontWeight: FontWeight.bold,
                                  //     textAlign: TextAlign.center,
                                  //   ),
                                  // ),
                                  Gap(
                                    isTablet
                                        ? height(context) * .15
                                        : height(context) * .03,
                                  ),

                                  Center(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        CustomText(
                                          title: 'Security Notice',
                                          fontSize: 13,
                                          textColor: Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        CustomText(
                                          title:
                                          'This is a government-secured portal. Access by unauthorized \nusers is strictly prohibited and actively monitored',
                                          fontSize: 11,
                                          textColor: Colors.red,
                                          fontWeight: FontWeight.normal,
                                          textAlign: TextAlign.center,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 45,
                                          ),
                                        ),
                                        const Gap(30),
                                        FutureBuilder<PackageInfo>(
                                          future: PackageInfo.fromPlatform(),
                                          builder: (context, snapshot) {
                                            if (!snapshot.hasData) {
                                              return const SizedBox();
                                            }

                                            final info = snapshot.data!;

                                            String isProd = isProduction ? '' : ' - (QA)';

                                            return CustomText(
                                              title:
                                              "Version ${info.version} (${info.buildNumber})$isProd",
                                            );
                                          },
                                        ),
                                      ],
                                    ),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
