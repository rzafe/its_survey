import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:rxdart/rxdart.dart';

import 'bloc/battery_bloc/_battery_bloc.dart';
import 'bloc/common/_common.dart';
import 'bloc/location/location_cubit.dart';
import 'bloc/location/location_repo.dart';
import 'bloc/login_bloc/login_bloc.dart';
import 'bloc/post_bloc/post_bloc.dart';
import 'data/database/app_database.dart';
import 'data/database/app_database_instance.dart';
import 'data/model/_model.dart';
import 'utilities/_utils.dart';
import 'views/splash/splash_screen_view.dart';
import 'views/widgets/_widget.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
final BehaviorSubject<PushNotification> didReceiveLocalNotificationSubject =
    BehaviorSubject<PushNotification>();
final BehaviorSubject<String> selectNotificationSubject =
    BehaviorSubject<String>();
NotificationAppLaunchDetails? notificationAppLaunchDetails;
late AppDatabase appDatabase;
const MethodChannel _kioskChannel = MethodChannel('com.survey.g8/kiosk');
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  printDebug('Handling a background message: ${message.messageId}');
}

/// Kiosk Mode
Future<void> _applyKioskConfig() async {
  if (!Platform.isAndroid) return;
  try {
    await _kioskChannel.invokeMethod<bool>('setKioskEnabled', <String, dynamic>{
      'enabled': isKioskEnabled,
    });
  } on MissingPluginException {
    // Widget tests and non-Android environments may not register this channel.
  } on PlatformException catch (e) {
    printDebug('Failed to apply kiosk config: ${e.message}', title: 'Kiosk');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Disable HTTP fetching for Google Fonts to prevent SocketException offline
  GoogleFonts.config.allowRuntimeFetching = false;

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // await _applyKioskConfig();

  appDatabase = await AppDatabaseProvider.getInstance();

  printDebug(
    '✅ Local database initialized at: ${appDatabase.database.database.path}',
  );

  runApp(OverlaySupport.global(child: MyApp(appDatabase)));
}

/// ----------------------------------------------------------------------------
class MyApp extends StatefulWidget {
  const MyApp(this.database, {super.key});

  final AppDatabase database;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isBatteryDialogShown = false;

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) {
        return MultiBlocProvider(
          providers: [
            RepositoryProvider<AppDatabase>.value(value: widget.database),
            RepositoryProvider<PhLocationRepo>(
              create: (_) => PhLocationRepo(widget.database),
            ),
            BlocProvider<BatteryBloc>(
              create: (context) => BatteryBloc()..add(StartMonitoring()),
            ),
            BlocProvider<LoadingCubit>(create: (_) => LoadingCubit()),
            BlocProvider<NavDrawerCubit>(create: (_) => NavDrawerCubit()),
            BlocProvider<RegionListCubit>(
                create: (context) =>
                    RegionListCubit(context.read<PhLocationRepo>())),
            BlocProvider<ProvinceListCubit>(
                create: (context) =>
                    ProvinceListCubit(context.read<PhLocationRepo>())),
            BlocProvider<CityListCubit>(
                create: (context) =>
                    CityListCubit(context.read<PhLocationRepo>())),
            BlocProvider<BarangayListCubit>(
                create: (context) =>
                    BarangayListCubit(context.read<PhLocationRepo>())),
            BlocProvider<LoadVerifCubit>(create: (_) => LoadVerifCubit()),
            BlocProvider<UserProfileNameCubit>(
                create: (_) => UserProfileNameCubit()),
            BlocProvider<LoginBloc>(create: (_) => LoginBloc()),
            BlocProvider<PostBloc>(create: (_) => PostBloc()),
            BlocProvider<UserCredentialCubit>(create: (_) => UserCredentialCubit()),
          ],
          child: MaterialApp(
            navigatorKey: navigatorKey,
            builder: (context, child) {
              return BlocListener<BatteryBloc, BatteryState>(
                listener: (context, state) {
                  if (state is BatteryLevelChanged) {
                    final dialogContext = navigatorKey.currentContext;

                    if (state.level <= 20 && !_isBatteryDialogShown) {
                      _isBatteryDialogShown = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (dialogContext != null) {
                          showDialog(
                            context: dialogContext,
                            barrierDismissible: false,
                            builder: (_) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              title: const Text('⚠️ Low Battery'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.battery_alert,
                                      color: Colors.red, size: 50),
                                  const SizedBox(height: 10),
                                  Text('Battery is at ${state.level}%'),
                                  const SizedBox(height: 5),
                                  const Text(
                                      'Please charge the device immediately.'),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                  },
                                  child: const Text('OK'),
                                ),
                              ],
                            ),
                          ).then((_) {
                            _isBatteryDialogShown = false;
                          });
                        }
                      });
                    } else if (state.level > 20 && _isBatteryDialogShown) {
                      if (dialogContext != null) {
                        Navigator.of(dialogContext, rootNavigator: true).pop();
                      }
                      _isBatteryDialogShown = false;
                    }
                  }
                },
                child: ResponsiveBreakpoints.builder(
                  child: Stack(children: [child!, const LoadingWidget()]),
                  breakpoints: const [
                    Breakpoint(start: 0, end: 450, name: MOBILE),
                    Breakpoint(start: 451, end: 800, name: TABLET),
                    Breakpoint(start: 801, end: 1920, name: DESKTOP),
                    Breakpoint(
                        start: 1921, end: double.infinity, name: '4K'),
                  ],
                ),
              );
            },
            title: appName,
            theme: ThemeData(
              textTheme: GoogleFonts.plusJakartaSansTextTheme(),
              scaffoldBackgroundColor: premiumSurface,
              appBarTheme: AppBarTheme(
                backgroundColor: Colors.transparent,
                elevation: 0,
                surfaceTintColor: Colors.transparent,
                titleTextStyle: GoogleFonts.plusJakartaSans(
                  color: premiumTextPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              radioTheme: RadioThemeData(
                fillColor: WidgetStateProperty.all(primaryColor),
              ),
              colorScheme: ColorScheme.fromSeed(
                seedColor: premiumBlue,
                brightness: Brightness.light,
              ),
              useMaterial3: true,
            ),
            debugShowCheckedModeBanner: false,
            home: const SplashScreenView(),
          ),
        );
      },
    );
  }
}
