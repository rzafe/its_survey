import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path/path.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:tuple/tuple.dart';
import 'package:url_launcher/url_launcher.dart';

import '../bloc/common/_common.dart';
import '../data/model/_model.dart';
import '../views/widgets/_widget.dart';
import '../views/widgets/dialog/_dialog.dart';
import '_utils.dart';

void printDebug(Object? message, {String? title}) {
  if (kDebugMode) {
    if (!isProduction) {
      if (title != null) {
        print('****$title: $message');
      } else {
        print('***$message');
      }
    }
  }
}

/// Screen Size ----------------------------------------------------------------
double height(BuildContext context) {
  final prefHeight = MediaQuery.sizeOf(context).height;
  return prefHeight;
}

double width(BuildContext context) {
  final prefWidth = MediaQuery.sizeOf(context).width;
  return prefWidth;
}

bool isExtraSmallDevice(BuildContext context) {
  return MediaQuery.of(context).size.width <= 360;
}

bool isMobile(BuildContext context) {
  return ResponsiveBreakpoints.of(context).isMobile;
}

bool get isTablet {
  final firstView = WidgetsBinding.instance.platformDispatcher.views.first;
  final logicalShortestSide = firstView.physicalSize.shortestSide / firstView.devicePixelRatio;
  return logicalShortestSide > 600;
}

/// Request Permission ---------------------------------------------------------
Future<void> checkPermission({Function? function}) async {
  final PermissionStatus status = await Permission.camera.status;
  switch (status) {
    case PermissionStatus.granted:
      // debugPrint('Camera permission granted.');
      appRequestPermission();
      break;
    case PermissionStatus.restricted:
      // debugPrint('Camera permission restricted.');
      appRequestPermission();
      break;
    case PermissionStatus.denied:
      // debugPrint('Camera permission denied.');
      appRequestPermission();
      break;
    case PermissionStatus.permanentlyDenied:
      // debugPrint('Camera permission permanentlyDenied.');
      openAppSettings();
      break;
    default:
  }
}

Future<void> appRequestPermission() async {
  await [
    Permission.camera,
    Permission.microphone,
    Permission.storage,
  ].request();
}

/// Check Internet -------------------------------------------------------------
Future<bool> check() async {
  try {
    final connectivity = await Connectivity().checkConnectivity();
    final hasTransport = connectivity != ConnectivityResult.none;

    // quick log
    // ignore: avoid_print
    print('check(): transport=$connectivity hasTransport=$hasTransport');

    if (!hasTransport) return false;

    // DNS lookup (fast) with timeout
    final result = await InternetAddress.lookup('example.com')
        .timeout(const Duration(seconds: 2));

    final ok = result.isNotEmpty && result.first.rawAddress.isNotEmpty;

    // ignore: avoid_print
    print('check(): dns ok=$ok');
    return ok;
  } on TimeoutException {
    // ignore: avoid_print
    print('check(): timeout => offline');
    return false;
  } catch (e) {
    // ignore: avoid_print
    print('check(): error=$e => offline');
    return false;
  }
}


/// Encrypt --------------------------------------------------------------------
String encryptMd5({required String value}) {
  final List<int> bytes = utf8.encode(value); /// data being hashed
  final Digest digest = md5.convert(bytes);
  return digest.toString();
}

String encryptSHA1({required String value}) {
  final List<int> bytes = utf8.encode(value); /// data being hashed
  final Digest digest = sha1.convert(bytes);
  return digest.toString();
}

String encryptSHA256({required String value}) {
  final List<int> bytes = utf8.encode(value); /// data being hashed
  final Digest digest = sha256.convert(bytes);
  return digest.toString();
}

String encryptSHA512({required String value}) {
  final List<int> bytes = utf8.encode(value); /// data being hashed
  final Digest digest = sha512.convert(bytes);
  return digest.toString();
}

String encryptAES(String plainText, String passphrase) {
  try {
    final Uint8List salt = genRandomWithNonZero(8);
    final Tuple2<Uint8List, Uint8List> keyndIV = deriveKeyAndIV(passphrase, salt);
    final encrypt.Key key = encrypt.Key(keyndIV.item1);
    final encrypt.IV iv = encrypt.IV(keyndIV.item2);

    final encrypt.Encrypter encrypter = encrypt.Encrypter(
        encrypt.AES(key, mode: encrypt.AESMode.cbc, padding: 'PKCS7'));
    final encrypt.Encrypted encrypted = encrypter.encrypt(plainText, iv: iv);
    final Uint8List encryptedBytesWithSalt = Uint8List.fromList(
        createUint8ListFromString('Salted__') + salt + encrypted.bytes);
    return base64.encode(encryptedBytesWithSalt);
  } catch (error) {
    rethrow;
  }
}

String encryptAES1(String text) {
  final encrypt.Key key = encrypt.Key.fromLength(32);
  final encrypt.IV iv = encrypt.IV.fromLength(16);
  final encrypt.Encrypter encrypter = encrypt.Encrypter(encrypt.AES(key));
  final encrypted = encrypter.encrypt(text, iv: iv);
  return encrypted.base64;
}

String decryptAES1(String text) {
  String passphrase = 'ti-I9rnWR6-GWF23etsy-idchEmSzU7bSMwqOaqdrXE=';
  /// Generate a 256-bit key from the passphrase using a key derivation function (e.g., PBKDF2)
  final key = encrypt.Key.fromBase64(encrypt.Key.fromUtf8(passphrase).base64);

  // final encrypt.Key key = encrypt.Key.fromUtf8(bytes.toString());
  final encrypt.IV iv = encrypt.IV.fromLength(16);
  final encrypt.Encrypter encrypter = encrypt.Encrypter(encrypt.AES(key));
  return encrypter.decrypt(encrypt.Encrypted.fromBase64(text), iv: iv);
}

String decryptAES(String encrypted, String passphrase) {
  try {
    final Uint8List encryptedBytesWithSalt = base64.decode(encrypted);

    final Uint8List encryptedBytes = encryptedBytesWithSalt.sublist(16, encryptedBytesWithSalt.length);
    final Uint8List salt = encryptedBytesWithSalt.sublist(8, 16);
    final Tuple2<Uint8List, Uint8List> keyndIV = deriveKeyAndIV(passphrase, salt);
    final encrypt.Key key = encrypt.Key(keyndIV.item1);
    final encrypt.IV iv = encrypt.IV(keyndIV.item2);

    final encrypt.Encrypter encrypter = encrypt.Encrypter(
        encrypt.AES(key, mode: encrypt.AESMode.cbc, padding: 'PKCS7'));
    final String decrypted = encrypter.decrypt64(base64.encode(encryptedBytes), iv: iv);
    return decrypted;
  } catch (error) {
    rethrow;
  }
}

Tuple2<Uint8List, Uint8List> deriveKeyAndIV(String passphrase, Uint8List salt) {
  final Uint8List password = createUint8ListFromString(passphrase);
  Uint8List concatenatedHashes = Uint8List(0);
  Uint8List currentHash = Uint8List(0);
  bool enoughBytesForKey = false;
  Uint8List preHash = Uint8List(0);

  while (!enoughBytesForKey) {
    // final int preHashLength = currentHash.length + password.length + salt.length;
    if (currentHash.isNotEmpty) {
      preHash = Uint8List.fromList(currentHash + password + salt);
    } else {
      preHash = Uint8List.fromList(password + salt);
    }

    currentHash = md5.convert(preHash).bytes as Uint8List;
    concatenatedHashes = Uint8List.fromList(concatenatedHashes + currentHash);
    if (concatenatedHashes.length >= 48) {
      enoughBytesForKey = true;
    }
  }

  final Uint8List keyBytes = concatenatedHashes.sublist(0, 32);
  final Uint8List ivBytes = concatenatedHashes.sublist(32, 48);
  return Tuple2(keyBytes, ivBytes);
}

Uint8List createUint8ListFromString(String s) {
  final Uint8List ret = Uint8List(s.length);
  for (int i = 0; i < s.length; i++) {
    ret[i] = s.codeUnitAt(i);
  }
  return ret;
}

Uint8List genRandomWithNonZero(int seedLength) {
  final Random random = Random.secure();
  const int randomMax = 245;
  final Uint8List uint8list = Uint8List(seedLength);
  for (int i = 0; i < seedLength; i++) {
    uint8list[i] = random.nextInt(randomMax) + 1;
  }
  return uint8list;
}

String generateRandomString(int len) {
  var r = Random();
  const chars = 'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz1234567890';
  return List.generate(len, (index) => chars[r.nextInt(chars.length)]).join();
}

/// ----------------------------------------------------------------------------
String getFileExtension(String filePath) {
  return extension(filePath);
}

String getFileName(File file) {
  return path.basename(file.path);
}

String? getMimeTypeFromExtension(String ext) {
  switch (ext.toLowerCase()) {
    case '.jpg':
      return 'image/jpeg';
    case '.jpeg':
      return 'image/jpeg';
    case '.png':
      return 'image/png';
    case '.pdf':
      return 'application/pdf';
    case '.doc':
      return 'application/msword';
    case '.docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    default:
      return 'application/octet-stream'; // default binary type
  }
}

bool isImage(String url) {
  return url.endsWith('.png') ||
      url.endsWith('.jpg') ||
      url.endsWith('.jpeg') ||
      url.endsWith('.gif') ||
      url.endsWith('.bmp') ||
      url.endsWith('.webp');
}

bool isVideo(String url) {
  return url.endsWith('.mp4') ||
      url.endsWith('.mov') ||
      url.endsWith('.avi') ||
      url.endsWith('.wmv') ||
      url.endsWith('.flv') ||
      url.endsWith('.mkv') ||
      url.endsWith('.webm');
}

Future<Uint8List?> fileToUint8List(File? captureID) async {
  if (captureID == null) return null;
  return await captureID.readAsBytes();
}

Future<File> saveSignatureImage(Uint8List bytes) async {
  final tempDir = await getApplicationDocumentsDirectory();
  final fileName = 'signature_${DateTime.now().microsecondsSinceEpoch}.jpg';
  final outputFile = File(path.join(tempDir.path, fileName));
  return await outputFile.writeAsBytes(bytes, flush: true);
}

Future<File?> pickImageFile() async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    if (result == null || result.files.isEmpty) {
      showToastError(message: 'File pick canceled');
      return null;
    }

    final pickedFile = result.files.first;

    if (pickedFile.path == null) {
      showToastError(message: 'Invalid file path');
      return null;
    }

    final file = File(pickedFile.path!);

    /// Get file size safely
    int fileSizeInBytes;
    try {
      fileSizeInBytes = file.lengthSync();
    } catch (e) {
      showToastError(message: 'Could not read file size');
      return null;
    }

    final fileSizeInMB = fileSizeInBytes / (1024 * 1024);
    printDebug('File size: ${fileSizeInMB.toStringAsFixed(2)} MB');

    if (fileSizeInMB > 5) {
      showToastError(message: 'File too large. Limit is 5MB.');
      return null;
    }

    return file;
  } catch (e) {
    showToastError(message: 'Something went wrong while picking the file.');
    return null;
  }
}

Future<void> clearCache() async {
  try {
    final cacheDir = await getTemporaryDirectory();
    if (cacheDir.existsSync()) {
      cacheDir.deleteSync(recursive: true);
      printDebug('Cache cleared.');
    }
  } catch (e) {
    printDebug('Error clearing cache: $e');
  }
}

Future<void> clearAppData() async {
  try {
    final appDir = await getApplicationDocumentsDirectory();
    if (appDir.existsSync()) {
      appDir.deleteSync(recursive: true);
      printDebug('App data directory cleared.');
    }
  } catch (e) {
    printDebug('Error clearing app data: $e');
  }
}

bool isEmailValid(String email) {
  return RegExp(
      r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+.[a-zA-Z]+")
      .hasMatch(email);
}

bool isValidUrl(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && (uri.isScheme('http') || uri.isScheme('https')) && uri.host.isNotEmpty;
}

void makePhoneCall(String phoneNumber) async {
  final Uri url = Uri(scheme: 'tel', path: phoneNumber);
  if (await canLaunchUrl(url)) {
    await launchUrl(url);
  } else {
    throw 'Could not launch $url';
  }
}

String capitalize(String input) =>
    input.isEmpty ? '' : input[0].toUpperCase() + input.substring(1).toLowerCase();

String getFullName({String firstname = '', String middlename = '', String lastname = ''}) {
  /// Trim all parts
  final String f = capitalize(firstname.trim());
  final String m = capitalize(middlename.trim());
  final String l = capitalize(lastname.trim());

  /// Combine non-empty parts
  final parts = [f, m, l].where((name) => name.isNotEmpty).toList();

  return parts.join(' ');
}

Future<String> getAddressFromLatLng(double lat, double lng) async {
  try {
    List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
    if (placemarks.isNotEmpty) {
      final place = placemarks.first;
      return "${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}";
    }
    return "Unknown location";
  } catch (e) {
    return "Error fetching location";
  }
}

/// Device Info ----------------------------------------------------------------
String firstNonEmptyText(Iterable<dynamic> values) {
  for (final value in values) {
    final text = (value ?? '').toString().trim();
    if (text.isNotEmpty) return text;
  }
  return '';
}

Future<String?> resolveDeviceId() async {
  try {
    final deviceInfo = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      final buildId = android.id.trim();
      if (buildId.isNotEmpty) return buildId;

      final fingerprint = android.fingerprint.trim();
      if (fingerprint.isNotEmpty) return fingerprint;

      final model = '${android.brand}_${android.model}'.trim();
      return model.isEmpty ? null : model;
    }

    if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      final identifier = (ios.identifierForVendor ?? '').trim();
      if (identifier.isNotEmpty) return identifier;

      final machine = ios.utsname.machine.trim();
      return machine.isEmpty ? null : machine;
    }
  } catch (e) {
    printDebug('Failed to resolve device_id: $e', title: 'submitSurveyProfiling');
  }
  return null;
}

Future<String?> resolveDeviceName() async {
  try {
    final deviceInfo = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      final deviceName = firstNonEmptyText([
        '${android.brand} ${android.model}',
        android.model,
        android.device,
        android.name,
      ]);
      return deviceName.isEmpty ? null : deviceName;
    }

    if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      final deviceName = firstNonEmptyText([
        ios.name,
        ios.model,
        ios.utsname.machine,
      ]);
      return deviceName.isEmpty ? null : deviceName;
    }
  } catch (e) {
    printDebug(
      'Failed to resolve device_name: $e',
      title: 'submitRefuseSurvey',
    );
  }
  return null;
}

/// Other Format ---------------------------------------------------------------
String formatPhoneNumber(String? mobileNumber) {
  if (mobileNumber == null || mobileNumber.isEmpty) return '';

  return mobileNumber.startsWith('0') ? mobileNumber : '0$mobileNumber';
}

String formatPhoneNumber2(String? mobileNumber) {
  if (mobileNumber == null || mobileNumber.isEmpty) return '';

  return mobileNumber.startsWith('0')
      ? mobileNumber.substring(1)
      : mobileNumber;
}

String formatNumber(String? number) {
  if (number == null || number.isEmpty) return '';

  try {
    final parsed = double.parse(number);
    return NumberFormat('#,##0').format(parsed);
  } catch (e) {
    return ''; // or handle the error accordingly
  }
}

/// Date and Time --------------------------------------------------------------
DateTime? parseDateByString(String? value) {
  if (value == null || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

String getTimeAgo(DateTime? date) {
  return (date != null) ? timeago.format(date) : '';
}

String formatDate(DateTime? date) {
  return (date != null) ? DateFormat('MMMM dd, yyyy').format(date) : '';
}

String formatDate2(DateTime? date) {
  return (date != null) ? DateFormat('yyyy-MM-dd').format(date) : '';
}

String formatDate3(DateTime? date) {
  return (date != null) ? DateFormat('MM/dd/yyyy').format(date) : '';
}

String formatDateWithTime(DateTime? date) {
  return (date != null) ? DateFormat('MMMM dd, yyyy hh:mma').format(date) : '';
}

String formatTime(DateTime? date) {
  return (date != null) ? DateFormat('hh:mm a').format(date) : '';
}

String formatTimeToString(TimeOfDay time) {
  final now = DateTime.now();
  final dateTime = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return DateFormat('hh:mm a').format(dateTime); // e.g., "03:30 PM"
}

String calculateAge(DateTime? birthDate) {
  if (birthDate == null) {
    return '';
  }

  DateTime today = DateTime.now();
  int age = today.year - birthDate.year;

  /// Adjust if the birthdate hasn't occurred yet this year
  if (today.month < birthDate.month ||
      (today.month == birthDate.month && today.day < birthDate.day)) {
    age--;
  }

  return '$age';
}

Future<DateTime?> callCalendar(BuildContext context, {
  DateTime? initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) async {
  DateTime? date;
  DateTime? pickedDate = await showDatePicker(
    context: context,
    initialDate: initialDate ?? DateTime.now(),
    firstDate: firstDate ?? DateTime(1900),
    lastDate: lastDate ?? DateTime.now(),
  );

  if (pickedDate != null) {
    date = pickedDate;
  } else {
    printDebug('Date is not selected');
  }

  return date;
}

Future<DateTime?> callCalendarFor18YearsOld(BuildContext context) async {
  DateTime? date;
  final today = DateTime.now();
  final eighteenYearsAgo = DateTime(today.year - 18, today.month, today.day);
  DateTime? pickedDate = await showDatePicker(
    context: context,
    initialDate: eighteenYearsAgo,
    firstDate: DateTime(1900),
    lastDate: eighteenYearsAgo,
  );

  if (pickedDate != null) {
    date = pickedDate;
  } else {
    printDebug('Date is not selected');
  }

  return date;
}

Future<TimeOfDay?> callTimePicker(BuildContext context, {TimeOfDay? initialTime}) async {
  final TimeOfDay? selectedTime = await showTimePicker(
    context: context,
    initialTime: initialTime ?? TimeOfDay.now(),
  );

  if (selectedTime == null) {
    printDebug('Time is not selected');
  }

  return selectedTime;
}

/// Show SnackBar --------------------------------------------------------------
void showSnackBar(BuildContext context, {
  required String message,
  required Color backgroundColor,
}) {
  final SnackBar snackBar = SnackBar(
    content: CustomText(
      title: message,
      textColor: Colors.white,
    ),
    duration: const Duration(seconds: 3),
    action: null,
    backgroundColor: backgroundColor,
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

void showSnackBarNormal(BuildContext context, {required String message}) {
  final SnackBar snackBar = SnackBar(
    content: CustomText(
      title: message,
      textColor: Colors.white,
    ),
    duration: const Duration(seconds: 3),
    action: null,
    backgroundColor: Colors.green,
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

void showSnackBarError(BuildContext context, {required String message}) {
  final SnackBar snackBar = SnackBar(
    content: CustomText(
      title: message,
      textColor: Colors.white,
    ),
    duration: const Duration(seconds: 3),
    action: null,
    backgroundColor: Colors.red,
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

/// Show Toast -----------------------------------------------------------------
void showToast({required String message, required Color backgroundColor}) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: backgroundColor,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
    timeInSecForIosWeb: 2,
  );
}

void showToastNormal({required String message}) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: Colors.green,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
    timeInSecForIosWeb: 2,
  );
}

void showToastError({required String message}) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: Colors.red,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
    timeInSecForIosWeb: 2,
  );
}

/// Dialog ---------------------------------------------------------------------
Future<void> showDefaultDialog(BuildContext context, {
  String? title,
  required String message,
  String? textButton,
  String? cancelTextButton,
  double? dialogWidth,
  bool visibleCancelButton = false,
  Function()? onTap,
  Function()? onTapCancel,
  Function()? onTapExit,
}) async {
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    pageBuilder: (context, animation, secondaryAnimation) {
      return DefaultDialog(
        title: title,
        message: message,
        textButton: textButton,
        cancelTextButton: cancelTextButton,
        dialogWidth: dialogWidth,
        visibleCancelButton: visibleCancelButton,
        onTap: onTap,
        onTapCancel: onTapCancel,
        onTapExit: onTapExit,
      );
    },
  );
}

Future<void> showDefaultDialog2(BuildContext context, {
  String? title,
  required String message,
  String? okTextButton,
  String? cancelTextButton,
  Function()? onTapCancel,
  Function()? onTapOK,
  Function()? onTapExit,
}) async {
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    pageBuilder: (context, animation, secondaryAnimation) {
      return DefaultDialog2(
        title: title,
        message: message,
        okTextButton: okTextButton,
        cancelTextButton: cancelTextButton,
        onTapCancel: onTapCancel,
        onTapOK: onTapOK,
        onTapExit: onTapExit,
      );
    },
  );
}

Future<void> showDefaultDialog3(BuildContext context, {
  String? title,
  required String message,
  String? okTextButton,
  Function()? onTapOK,
  Function()? onTapExit,
}) async {
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    pageBuilder: (context, animation, secondaryAnimation) {
      return DefaultDialog3(
        title: title,
        message: message,
        okTextButton: okTextButton,
        onTapOK: onTapOK,
        onTapExit: onTapExit,
      );
    },
  );
}

/// Bottom Sheet ---------------------------------------------------------------
// void showPrivacyPolicyBottomSheet(BuildContext context) {
//   showModalBottomSheet(
//     context: context,
//     enableDrag: false,
//     backgroundColor: Colors.white,
//     isScrollControlled: true,
//     builder: (context) {
//       return const SignupPrivacyBottomSheet();
//     },
//   );
// }
//
// void showTermsAndConditionBottomSheet(BuildContext context) {
//   showModalBottomSheet(
//     context: context,
//     enableDrag: false,
//     backgroundColor: Colors.white,
//     isScrollControlled: true,
//     builder: (context) {
//       return const SignupTermsBottomSheet();
//     },
//   );
// }

/// Load Data ------------------------------------------------------------------
// Future<List<PHLocation>> loadSearchLocation({required BuildContext context, required String region, required String province, required String city, required String barangay}) async {
//   try {
//     List<PHLocation> post = await PostsRepo.fetchSearchLocation(region: region, province: province, city: city, barangay: barangay);
//     context.read<SearchLocationListCubit>().emitSetValue(post);
//     return post;
//   } catch (error) {
//     printDebug('Error loading data: $error');
//     return [];
//   }
// }


Future<File> compressImage(File file) async {
  final result = await FlutterImageCompress.compressWithFile(
    file.absolute.path,
    quality: 50,
  );

  final targetPath = file.path.replaceAll(".jpg", "_compressed.jpg");
  return File(targetPath)..writeAsBytesSync(result!);
}


Future<bool> handleLocationPermission(BuildContext context) async {
  bool serviceEnabled;
  LocationPermission permission;

  serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Location services are disabled. Please enable the services',
        ),
      ),
    );
    return false;
  }
  permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Location permissions are denied',
          ),
        ),
      );
      return false;
    }
  }
  if (permission == LocationPermission.deniedForever) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Location permissions are permanently denied, we cannot request permissions.',
        ),
      ),
    );
    return false;
  }
  return true;
}

/// ----------------------------------------------------------------------------
Future<void> incrementSurveySyncCount() async {
  final now = DateTime.now();
  final dateStr = '${now.year}-${now.month}-${now.day}';
  final savedDate = await prefs.readDataEncrypted('survey_sync_date');
  if (savedDate != dateStr) {
    await prefs.saveDataEncrypted('survey_sync_count', '1');
    await prefs.saveDataEncrypted('survey_sync_date', dateStr);
  } else {
    final countStr = await prefs.readDataEncrypted('survey_sync_count');
    final count = int.tryParse(countStr) ?? 0;
    await prefs.saveDataEncrypted('survey_sync_count', '${count + 1}');
  }
}

Future<void> incrementRefuseSyncCount() async {
  final now = DateTime.now();
  final dateStr = '${now.year}-${now.month}-${now.day}';
  final savedDate = await prefs.readDataEncrypted('refuse_sync_date');
  if (savedDate != dateStr) {
    await prefs.saveDataEncrypted('refuse_sync_count', '1');
    await prefs.saveDataEncrypted('refuse_sync_date', dateStr);
  } else {
    final countStr = await prefs.readDataEncrypted('refuse_sync_count');
    final count = int.tryParse(countStr) ?? 0;
    await prefs.saveDataEncrypted('refuse_sync_count', '${count + 1}');
  }
}

Future<int> getSurveySyncCount() async {
  final now = DateTime.now();
  final dateStr = '${now.year}-${now.month}-${now.day}';
  final savedDate = await prefs.readDataEncrypted('survey_sync_date');
  if (savedDate != dateStr) {
    return 0;
  }
  final countStr = await prefs.readDataEncrypted('survey_sync_count');
  return int.tryParse(countStr) ?? 0;
}

Future<int> getRefuseSyncCount() async {
  final now = DateTime.now();
  final dateStr = '${now.year}-${now.month}-${now.day}';
  final savedDate = await prefs.readDataEncrypted('refuse_sync_date');
  if (savedDate != dateStr) {
    return 0;
  }
  final countStr = await prefs.readDataEncrypted('refuse_sync_count');
  return int.tryParse(countStr) ?? 0;
}
