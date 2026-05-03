// import 'dart:async';
// import 'dart:io';
//
// import 'package:device_info_plus/device_info_plus.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:integration_test/integration_test.dart';
//
// import 'package:survey_project/bloc/common/common_cubit.dart';
// import 'package:survey_project/bloc/post_bloc/post_bloc.dart';
// import 'package:survey_project/main.dart' as app;
// import 'package:survey_project/views/dashboard/dashboard_view.dart';
// import 'package:survey_project/views/survey_form/health/health_form_view.dart';
//
// import 'test_payloads.dart';
//
// void main() {
//   IntegrationTestWidgetsFlutterBinding.ensureInitialized();
//
//   testWidgets('UI journey login -> dashboard -> health survey -> gender -> submit', (
//     tester,
//   ) async {
//     app.main();
//
//     await _loginIfNeeded(tester);
//
//     expect(find.byType(DashboardView), findsOneWidget);
//
//     await _tapVisibleText(tester, 'New\nHealth Survey');
//     await tester.pumpAndSettle(const Duration(seconds: 2));
//
//     await _tapVisibleText(tester, 'Male');
//     await tester.pumpAndSettle(const Duration(seconds: 2));
//
//     expect(find.byType(HealthFormView), findsOneWidget);
//
//     final BuildContext context = tester.element(find.byType(HealthFormView));
//     // ignore: use_build_context_synchronously
//     final PostBloc postBloc = context.read<PostBloc>();
//     final String loggedUserName = context.read<UserProfileNameCubit>().state.trim();
//     expect(
//       loggedUserName,
//       isNotEmpty,
//       reason: 'Logged-in username is required for submit payload.',
//     );
//     final String realDeviceId = await _resolveRealDeviceId();
//
//     final payload = _normalizePayloadForCurrentSurveyForm(
//       buildCompleteSubmitPayload()
//       ..['user_name'] = loggedUserName
//       ..['device_id'] = realDeviceId,
//     );
//
//     final Future<PostState> completion = postBloc.stream
//         .firstWhere((state) {
//           return state is PostSubmitSurveySuccessState ||
//               state is PostSubmitSurveyErrorState ||
//               state is PostNoConnectionFormDataSavedState ||
//               state is PostNoConnectionSubmitSurveyState;
//         })
//         .timeout(
//           const Duration(minutes: 2),
//           onTimeout: () => throw TimeoutException(
//             'Timed out waiting for submit result state.',
//           ),
//         );
//
//     postBloc.add(PostSubmitSurveyEvent(formData: payload));
//
//     final PostState result = await completion;
//     if (result is PostSubmitSurveyErrorState) {
//       fail('Submit failed: ${result.apiResult.message}');
//     }
//     if (result is PostNoConnectionSubmitSurveyState) {
//       fail('Submit failed with no connection state.');
//     }
//
//     expect(
//       result,
//       anyOf(
//         isA<PostSubmitSurveySuccessState>(),
//         isA<PostNoConnectionFormDataSavedState>(),
//       ),
//     );
//
//     for (int i = 0; i < 40; i++) {
//       await tester.pump(const Duration(milliseconds: 500));
//       if (find.text('Survey Completed!').evaluate().isNotEmpty) {
//         break;
//       }
//     }
//
//     expect(find.text('Survey Completed!'), findsOneWidget);
//   });
// }
//
// Map<String, dynamic> _normalizePayloadForCurrentSurveyForm(Map<String, dynamic> raw) {
//   final payload = Map<String, dynamic>.from(raw);
//
//   // Step 1 current address/dependent keys from health_form_view.
//   payload['house_unit_block_lot_no'] ??= 'LOT 1';
//   payload['street_name'] ??= 'SAMPLE STREET';
//   payload['subdivision_village'] ??= '';
//   payload['purok_sitio'] ??= 'PUROK 1';
//   payload['secondary_dependents'] ??= <String>[];
//
//   // Step 3 current maid selector key.
//   final maidFullname = (payload['maid_fullname'] ?? '').toString().trim();
//   payload['have_maid'] ??= maidFullname.isEmpty ? 'Hindi' : 'Oo';
//
//   // Step 8 consent shape emitted by form submit.
//   payload['privacy_policy_consent'] = true;
//   payload['privacy_policy_consent_at'] = DateTime.now().toIso8601String();
//
//   final respondentName = <String>[
//     (payload['first_name'] ?? '').toString().trim(),
//     (payload['middle_name'] ?? '').toString().trim(),
//     (payload['last_name'] ?? '').toString().trim(),
//   ].where((part) => part.isNotEmpty).join(' ');
//
//   final familyMembersRaw = payload['family_members'];
//   if (familyMembersRaw is List) {
//     final normalizedMembers = <Map<String, dynamic>>[];
//
//     for (int i = 0; i < familyMembersRaw.length; i++) {
//       final item = familyMembersRaw[i];
//       if (item is! Map) continue;
//
//       final member = Map<String, dynamic>.from(item);
//       final memberId = (member['id'] ?? member['member_id'] ?? 'member_${i + 1}').toString();
//       member['id'] = memberId;
//       member['member_id'] = memberId;
//
//       final relationWithHh = (member['relationship_with_hh'] ??
//               member['relationship'] ??
//               member['relation'] ??
//               '')
//           .toString()
//           .trim();
//       if (relationWithHh.isNotEmpty) {
//         member['relationship_with_hh'] = relationWithHh;
//         member['relation'] ??= relationWithHh;
//       }
//
//       member['parent_id'] ??= '';
//       if (member['last_name']?.toString().trim().toLowerCase() == 'infant') {
//         member['parent_id'] = 'member_3';
//       }
//
//       final isFamilyHead = _isYesLike(member['is_family_head']);
//       if (isFamilyHead) {
//         member['linked_family_head_name'] = '';
//         member['linked_family_head'] = '';
//         member['family_head_name'] = '';
//       } else {
//         final linkedFamilyHead = (member['linked_family_head_name'] ??
//                 member['linked_family_head'] ??
//                 member['family_head_name'] ??
//                 respondentName)
//             .toString()
//             .trim();
//         member['linked_family_head_name'] = linkedFamilyHead;
//         member['linked_family_head'] = linkedFamilyHead;
//         member['family_head_name'] = linkedFamilyHead;
//       }
//
//       normalizedMembers.add(member);
//     }
//
//     payload['family_members'] = normalizedMembers;
//   }
//
//   return payload;
// }
//
// bool _isYesLike(dynamic value) {
//   final raw = (value ?? '').toString().trim().toLowerCase();
//   return raw == '1' || raw == 'true' || raw == 'yes' || raw == 'oo' || raw == 'meron' || raw == 'y';
// }
//
// Future<void> _loginIfNeeded(WidgetTester tester) async {
//   for (int i = 0; i < 40; i++) {
//     await tester.pump(const Duration(milliseconds: 500));
//     if (find.byType(DashboardView).evaluate().isNotEmpty ||
//         find.byType(EditableText).evaluate().isNotEmpty ||
//         find.text('LOG IN').evaluate().isNotEmpty) {
//       break;
//     }
//   }
//
//   if (find.byType(DashboardView).evaluate().isNotEmpty) return;
//
//   final pinEditableFinder = find.byType(EditableText);
//   expect(pinEditableFinder, findsWidgets, reason: 'PIN input was not found.');
//   final pinEditable = pinEditableFinder.first;
//   await tester.enterText(pinEditable, '2161');
//   await tester.pumpAndSettle(const Duration(milliseconds: 800));
//
//   // New login flow may auto-submit on PIN completion.
//   for (int i = 0; i < 12; i++) {
//     await tester.pump(const Duration(milliseconds: 500));
//     if (find.byType(DashboardView).evaluate().isNotEmpty) {
//       return;
//     }
//   }
//
//   final visibleLoginText = find.text('LOG IN').hitTestable();
//   if (visibleLoginText.evaluate().isNotEmpty) {
//     await tester.ensureVisible(visibleLoginText.first);
//     await tester.tap(visibleLoginText.first);
//   } else {
//     final visibleButtons = find.byType(ElevatedButton).hitTestable();
//     if (visibleButtons.evaluate().isNotEmpty) {
//       await tester.ensureVisible(visibleButtons.first);
//       await tester.tap(visibleButtons.first);
//     }
//   }
//
//   for (int i = 0; i < 20; i++) {
//     await tester.pump(const Duration(milliseconds: 500));
//     if (find.byType(DashboardView).evaluate().isNotEmpty) {
//       break;
//     }
//   }
//
//   expect(find.byType(DashboardView), findsOneWidget);
// }
//
// Future<String> _resolveRealDeviceId() async {
//   final deviceInfo = DeviceInfoPlugin();
//
//   if (Platform.isAndroid) {
//     final android = await deviceInfo.androidInfo;
//     final buildId = android.name.trim();
//     if (buildId.isNotEmpty) return buildId;
//
//     final fingerprint = android.fingerprint.trim();
//     if (fingerprint.isNotEmpty) return fingerprint;
//
//     final model = '${android.brand}_${android.model}'.trim();
//     if (model.isNotEmpty) return model;
//   }
//
//   if (Platform.isIOS) {
//     final ios = await deviceInfo.iosInfo;
//     final identifier = (ios.identifierForVendor ?? '').trim();
//     if (identifier.isNotEmpty) return identifier;
//
//     final machine = ios.utsname.machine.trim();
//     if (machine.isNotEmpty) return machine;
//   }
//
//   throw StateError('Unable to resolve real device_id in integration test.');
// }
//
// Future<void> _tapVisibleText(WidgetTester tester, String text) async {
//   final finder = find.text(text);
//   expect(finder, findsWidgets);
//   final visibleFinder = finder.hitTestable();
//   expect(visibleFinder, findsWidgets);
//   await tester.ensureVisible(visibleFinder.first);
//   await tester.tap(visibleFinder.first);
//   await tester.pumpAndSettle(const Duration(milliseconds: 700));
// }
