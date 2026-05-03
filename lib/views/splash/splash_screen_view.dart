import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:survey_project/main.dart';

import '../../bloc/post_bloc/post_bloc.dart';
import '../../data/database/database_helper.dart';
import '../../data/model/_model.dart';
import '../../utilities/_utils.dart';
import '../login/_login.dart';
import '../maintenance/_maintenance.dart';

typedef SplashSeedData = Future<void> Function();
typedef SplashLoginBuilder = Widget Function();
typedef SplashMaintenanceBuilder = Widget Function(Maintenance maintenance);

class SplashScreenView extends StatefulWidget {
  const SplashScreenView({
    super.key,
    this.bloc,
    this.autoFetchMaintenance = true,
    this.splashDelay = const Duration(seconds: 3),
    this.seedData,
    this.loginBuilder = _defaultLoginBuilder,
    this.maintenanceBuilder = _defaultMaintenanceBuilder,
  });

  final PostBloc? bloc;
  final bool autoFetchMaintenance;
  final Duration splashDelay;
  final SplashSeedData? seedData;
  final SplashLoginBuilder loginBuilder;
  final SplashMaintenanceBuilder maintenanceBuilder;

  @override
  State<SplashScreenView> createState() => _SplashScreenViewState();
}

class _SplashScreenViewState extends State<SplashScreenView> {
  late final PostBloc _postBloc;
  late final bool _ownsBloc;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _postBloc = widget.bloc ?? PostBloc();
    _ownsBloc = widget.bloc == null;

    if (widget.autoFetchMaintenance) {
      _postBloc.add(FetchAppMaintenanceEvent());
    }
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      _postBloc.close();
    }
    super.dispose();
  }

  bool _shouldShowMaintenance(APIResult apiResult) {
    final message = (apiResult.message ?? '').toString().trim().toLowerCase();
    if (message != 'success') return false;

    final result = apiResult.result;
    if (result is! Map<String, dynamic>) return false;

    final maintenance = Maintenance.fromJson(result);
    return maintenance.isActive == true;
  }

  Future<void> _seedAndGoToLogin() async {
    if (!mounted || _navigated) return;

    var locationsReady = true;
    try {
      if (widget.seedData != null) {
        await widget.seedData!.call();
      } else {
        locationsReady = await seedLocationsCsvToDb(appDatabase);
        await seedSurveyCredentialsCsvToDb(appDatabase);
      }
    } catch (e, st) {
      locationsReady = false;
      printDebug("Splash seeding error: $e");
      printDebug("$st");
    }

    if (!mounted || _navigated) return;

    if (!locationsReady) {
      _messageDialog(
        title: 'Local data error.',
        message:
            'Local data setup failed. Please reopen the app and try again later.',
      );
      return;
    }

    if (!mounted || _navigated) return;
    _navigated = true;
    routes.pushReplacementNav(
      context,
      widget: widget.loginBuilder(),
    );
  }

  void _scheduleLoginNavigation() {
    // WidgetsBinding.instance.addPostFrameCallback((_) {
      Timer(widget.splashDelay, _seedAndGoToLogin);
    // });
  }

  void _messageDialog({String? title = '', required String message}) {
    showDefaultDialog3(
      context,
      title: title,
      message: message,
      onTapOK: () {
        Navigator.pop(context);

        if (Platform.isAndroid) {
          SystemNavigator.pop();
        } else if (Platform.isIOS) {
          // iOS: do nothing or show message
          // Apple does NOT allow programmatic exit
          showSnackBarNormal(
            context,
            message: 'To exit the app, please use the Home gesture or button.',
          );
        }
      },
      onTapExit: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
      },
      child: BlocListener<PostBloc, PostState>(
        bloc: _postBloc,
        listener: (context, state) {
          printDebug(state, title: 'Splash State');

          if (state is PostLoadingState || state is FetchLoadingState) {
            return;
          }

          if (state is PostInternetErrorState) {
            // showSnackBarError(context, message: Common.noInternet);
            // _scheduleLoginNavigation();
            _messageDialog(
              title: 'Internet Error',
              message: 'No internet connection. Please connect to the internet and try again. The app will now close. Please reopen it once you\'re back online.',
            );
          } else if (state is PostSeverErrorState) {
            // showSnackBarError(context, message: "Server error.");
            // _scheduleLoginNavigation();
            _messageDialog(
              title: 'Server error.',
              message: 'Something went wrong on our server. The app will now close. Please reopen it and try again later.',
            );
          } else if (state is FetchAppMaintenanceErrorState) {
            // showSnackBarError(context, message: "Something wrong.");
            // _scheduleLoginNavigation();
            _messageDialog(
              title: 'Server error.',
              message: 'Something went wrong on our server. The app will now close. Please reopen it and try again later.',
            );
          } else if (state is FetchAppMaintenanceSuccessState) {
            if (_shouldShowMaintenance(state.apiResult)) {
              final maintenance = Maintenance.fromJson(state.apiResult.result);
              routes.pushAndRemoveUntilNav(
                context,
                widget: widget.maintenanceBuilder(maintenance),
              );
            } else {
              _scheduleLoginNavigation();
            }
          }
        },
        child: Scaffold(
          extendBodyBehindAppBar: true,
          body: Stack(
            children: [
              Image.asset(
                Assets.imgBG1,
                fit: BoxFit.fill,
                width: double.infinity,
                height: double.infinity,
              ),
              Center(
                child: Image.asset(
                  Assets.appLogo2,
                  fit: BoxFit.contain,
                  width: isTablet ? width(context) * .55 : width(context) * .6,
                  height:
                      isTablet ? height(context) * .12 : height(context) * .1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _defaultLoginBuilder() => const LoginPinView();

Widget _defaultMaintenanceBuilder(Maintenance maintenance) =>
    MaintenanceView(maintenance: maintenance);
