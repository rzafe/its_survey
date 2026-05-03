// import 'dart:async';
//
// import 'package:bloc/bloc.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:integration_test/integration_test.dart';
// import 'package:signature/signature.dart';
//
// import 'package:survey_project/bloc/post_bloc/post_bloc.dart';
// import 'package:survey_project/main.dart' as app;
// import 'package:survey_project/views/dashboard/dashboard_view.dart';
// import 'package:survey_project/views/survey_form/health/family_view.dart';
// import 'package:survey_project/views/survey_form/health/health_form_view.dart';
// import 'package:survey_project/views/survey_form/health/health_survey_view.dart';
//
// void main() {
//   IntegrationTestWidgetsFlutterBinding.ensureInitialized();
//
//   testWidgets(
//     "UI flow login -> dashboard -> family_view -> add member -> save -> submit (captures updated profiling payload envelope)",
//     (tester) async {
//       final BlocObserver originalObserver = Bloc.observer;
//       final _ProfilingObserver profilingObserver = _ProfilingObserver();
//       Bloc.observer = profilingObserver;
//       addTearDown(() => Bloc.observer = originalObserver);
//
//       app.main();
//
//       await _loginIfNeeded(tester);
//       expect(find.byType(DashboardView), findsOneWidget);
//
//       await _tapVisibleText(tester, 'New\nHealth Survey');
//       await _waitForFinder(tester, find.byType(FamilyView));
//
//       await _tapVisibleText(tester, 'Add Family Member');
//       await _waitForFinder(tester, find.byType(HealthSurveyView));
//
//       await _tapVisibleText(tester, 'Male');
//       await _waitForFinder(tester, find.byType(HealthFormView));
//       await _waitForFinder(tester, find.text('NEXT'));
//
//       // Step 1 -> Step 2
//       await _tapVisibleText(tester, 'NEXT');
//
//       // Required hierarchy fields in Step 2.
//       await _tapVisibleText(tester, 'Oo', index: 0); // household head
//       await _tapVisibleText(tester, 'Oo', index: 1); // family head
//       await _tapVisibleText(tester, 'NEXT');
//
//       // Step 3 -> Step 8
//       for (int i = 0; i < 5; i++) {
//         await _tapVisibleText(tester, 'NEXT');
//       }
//
//       await _waitForFinder(tester, find.text('REVIEW ANSWER'));
//
//       // Signature is required for SAVE.
//       await _addSignatureAndCloseDialog(tester);
//
//       // Privacy consent is also required.
//       await _acceptPrivacyConsent(tester);
//
//       // Save member (returns to FamilyView with one member item).
//       await _tapVisibleText(tester, 'SAVE', index: 0);
//       await _waitForFinder(
//         tester,
//         find.byType(FamilyView),
//         timeout: const Duration(seconds: 30),
//       );
//
//       expect(find.text('Submit'), findsWidgets);
//       expect(find.byIcon(Icons.delete_outline_rounded), findsWidgets);
//
//       await _tapVisibleText(tester, 'Submit');
//
//       final PostSubmitProfilingEvent event = await profilingObserver
//           .waitForProfilingEvent()
//           .timeout(
//             const Duration(seconds: 20),
//             onTimeout: () => throw TimeoutException(
//               'Timed out waiting for PostSubmitProfilingEvent after tapping Submit.',
//             ),
//           );
//
//       expect(event.formDataList, isNotEmpty);
//       expect(event.formDataList.length, 1);
//
//       final Map<String, dynamic> entry = event.formDataList.first;
//       expect((entry['id'] ?? '').toString().trim(), isNotEmpty);
//       expect((entry['name'] ?? '').toString().trim(), isNotEmpty);
//       expect((entry['sex'] ?? '').toString().toUpperCase(), equals('MALE'));
//       expect((entry['is_household_head'] ?? '').toString().trim(), equals('Oo'));
//       expect((entry['is_family_head'] ?? '').toString().trim(), equals('Oo'));
//       expect(entry.containsKey('form_data'), isTrue);
//
//       final Map<String, dynamic> formData = Map<String, dynamic>.from(
//         (entry['form_data'] as Map?) ?? <String, dynamic>{},
//       );
//       expect((formData['gender'] ?? '').toString().toUpperCase(), equals('MALE'));
//       expect((formData['user_name'] ?? '').toString().trim(), isNotEmpty);
//       expect((formData['device_id'] ?? '').toString().trim(), isNotEmpty);
//       expect((formData['is_household_head'] ?? '').toString().trim(), equals('Oo'));
//       expect((formData['is_family_head'] ?? '').toString().trim(), equals('Oo'));
//       expect(formData['privacy_policy_consent'], isTrue);
//       expect(
//         (formData['privacy_policy_consent_at'] ?? '').toString().trim(),
//         isNotEmpty,
//       );
//       expect(formData['is_draft'], isFalse);
//       expect(formData['draft_saved_at'], isNull);
//     },
//   );
// }
//
// class _ProfilingObserver extends BlocObserver {
//   final Completer<PostSubmitProfilingEvent> _profilingCompleter =
//       Completer<PostSubmitProfilingEvent>();
//
//   Future<PostSubmitProfilingEvent> waitForProfilingEvent() {
//     return _profilingCompleter.future;
//   }
//
//   @override
//   void onEvent(Bloc bloc, Object? event) {
//     if (event is PostSubmitProfilingEvent && !_profilingCompleter.isCompleted) {
//       _profilingCompleter.complete(event);
//     }
//     super.onEvent(bloc, event);
//   }
// }
//
// Future<void> _loginIfNeeded(WidgetTester tester) async {
//   await _pumpUntil(
//     tester,
//     () =>
//         find.byType(DashboardView).evaluate().isNotEmpty ||
//         find.byType(EditableText).evaluate().isNotEmpty ||
//         find.text('LOG IN').evaluate().isNotEmpty,
//     timeout: const Duration(seconds: 25),
//   );
//
//   if (find.byType(DashboardView).evaluate().isNotEmpty) return;
//
//   final Finder pinEditable = find.byType(EditableText).first;
//   for (final pin in <String>['2161', '1234']) {
//     await tester.enterText(pinEditable, pin);
//     await tester.pumpAndSettle(const Duration(milliseconds: 700));
//
//     final Finder loginButton = find.text('LOG IN').hitTestable();
//     if (loginButton.evaluate().isNotEmpty) {
//       await tester.tap(loginButton.first, warnIfMissed: false);
//       await tester.pumpAndSettle(const Duration(milliseconds: 600));
//     }
//
//     try {
//       await _pumpUntil(
//         tester,
//         () => find.byType(DashboardView).evaluate().isNotEmpty,
//         timeout: const Duration(seconds: 10),
//       );
//       return;
//     } on TimeoutException {
//       // Try next PIN candidate.
//     }
//   }
//
//   expect(
//     find.byType(DashboardView),
//     findsOneWidget,
//     reason: 'Unable to login automatically using configured integration test PINs.',
//   );
// }
//
// Future<void> _tapVisibleText(
//   WidgetTester tester,
//   String text, {
//   int index = 0,
// }) async {
//   final Finder visible = find.text(text);
//   expect(
//     visible,
//     findsWidgets,
//     reason: 'Expected text "$text" before tapping.',
//   );
//
//   final List<Element> matches = visible.evaluate().toList();
//   expect(
//     matches.length > index,
//     isTrue,
//     reason: 'Requested index $index for "$text" but found ${matches.length}.',
//   );
//
//   // Try to tap from currently tappable matches first.
//   Finder tappable = find.text(text).hitTestable();
//   if (tappable.evaluate().length > index) {
//     final Finder target = tappable.at(index);
//     await tester.ensureVisible(target);
//     await tester.tap(target, warnIfMissed: false);
//     await tester.pumpAndSettle(const Duration(milliseconds: 700));
//     return;
//   }
//
//   // If not tappable yet, scroll each candidate into view, then re-check.
//   for (int i = 0; i < matches.length; i++) {
//     final Finder candidate = visible.at(i);
//     try {
//       await tester.ensureVisible(candidate);
//       await tester.pumpAndSettle(const Duration(milliseconds: 200));
//     } catch (_) {
//       // Ignore non-scrollable candidates and continue.
//     }
//   }
//
//   tappable = find.text(text).hitTestable();
//   expect(
//     tappable,
//     findsWidgets,
//     reason: 'Text "$text" is still not tappable after scrolling into view.',
//   );
//   expect(
//     tappable.evaluate().length > index,
//     isTrue,
//     reason: 'Text "$text" has fewer tappable matches than requested index $index.',
//   );
//
//   final Finder target = tappable.at(index);
//   await tester.ensureVisible(target);
//   await tester.tap(target, warnIfMissed: false);
//   await tester.pumpAndSettle(const Duration(milliseconds: 700));
// }
//
// Future<void> _waitForFinder(
//   WidgetTester tester,
//   Finder finder, {
//   Duration timeout = const Duration(seconds: 20),
// }) async {
//   await _pumpUntil(
//     tester,
//     () => finder.evaluate().isNotEmpty,
//     timeout: timeout,
//   );
// }
//
// Future<void> _pumpUntil(
//   WidgetTester tester,
//   bool Function() predicate, {
//   Duration timeout = const Duration(seconds: 20),
//   Duration step = const Duration(milliseconds: 300),
// }) async {
//   final DateTime end = DateTime.now().add(timeout);
//   while (DateTime.now().isBefore(end)) {
//     if (predicate()) return;
//     await tester.pump(step);
//   }
//   if (!predicate()) {
//     throw TimeoutException('Condition not met within $timeout.');
//   }
// }
//
// Future<void> _addSignatureAndCloseDialog(WidgetTester tester) async {
//   await _tapSignatureActionButton(tester);
//   await _waitForFinder(tester, find.byType(Signature));
//
//   for (int attempt = 0; attempt < 3; attempt++) {
//     await _drawSignature(tester);
//     await _tapVisibleText(tester, 'SAVE', index: 0);
//
//     try {
//       await _pumpUntil(
//         tester,
//         () => find.byType(Signature).evaluate().isEmpty,
//         timeout: const Duration(seconds: 2),
//         step: const Duration(milliseconds: 150),
//       );
//       return;
//     } on TimeoutException {
//       // Dialog may still be open if signature stroke was not captured; retry.
//     }
//   }
//
//   throw TestFailure('Unable to save signature in dialog after multiple attempts.');
// }
//
// Future<void> _tapSignatureActionButton(WidgetTester tester) async {
//   if (find.text('ADD').evaluate().isNotEmpty) {
//     await _tapVisibleText(tester, 'ADD');
//     return;
//   }
//
//   if (find.text('UPDATE').evaluate().isNotEmpty) {
//     await _tapVisibleText(tester, 'UPDATE');
//     return;
//   }
//
//   final Finder signatureTitle = find.text('Signature');
//   expect(
//     signatureTitle,
//     findsWidgets,
//     reason: 'Signature section was not found on review step.',
//   );
//
//   await tester.ensureVisible(signatureTitle.first);
//   await tester.pumpAndSettle(const Duration(milliseconds: 200));
//
//   final Finder signatureRow = find.ancestor(
//     of: signatureTitle.first,
//     matching: find.byType(Row),
//   );
//
//   expect(
//     signatureRow,
//     findsWidgets,
//     reason: 'Signature action row was not found.',
//   );
//
//   Finder actionButton = find.descendant(
//     of: signatureRow.first,
//     matching: find.byType(TextButton),
//   );
//   actionButton = actionButton.hitTestable();
//
//   expect(
//     actionButton,
//     findsWidgets,
//     reason: 'Signature action button is not tappable.',
//   );
//
//   await tester.tap(actionButton.first, warnIfMissed: false);
//   await tester.pumpAndSettle(const Duration(milliseconds: 700));
// }
//
// Future<void> _acceptPrivacyConsent(WidgetTester tester) async {
//   await _waitForFinder(tester, find.byType(Checkbox));
//   if (_anyVisibleCheckboxChecked(tester)) return;
//
//   // Try to bring checkboxes into view first.
//   final Finder allCheckboxes = find.byType(Checkbox);
//   final int checkboxCount = allCheckboxes.evaluate().length;
//   for (int i = 0; i < checkboxCount; i++) {
//     final Finder candidate = allCheckboxes.at(i);
//     try {
//       await tester.ensureVisible(candidate);
//       await tester.pump(const Duration(milliseconds: 120));
//     } catch (_) {
//       // Ignore non-scrollable/offstage candidates.
//     }
//   }
//
//   Finder tappableCheckboxes = find.byType(Checkbox).hitTestable();
//   if (tappableCheckboxes.evaluate().isNotEmpty) {
//     await tester.tap(tappableCheckboxes.first, warnIfMissed: false);
//     await tester.pumpAndSettle(const Duration(milliseconds: 600));
//     if (_anyVisibleCheckboxChecked(tester)) return;
//   }
//
//   // Fallback: tapping consent text also toggles via InkWell in Step 8.
//   await _tapVisibleTextContaining(tester, 'I have read and agree');
//   await tester.pumpAndSettle(const Duration(milliseconds: 600));
//
//   expect(
//     _anyVisibleCheckboxChecked(tester),
//     isTrue,
//     reason: 'Privacy consent checkbox was not checked after fallback tap.',
//   );
// }
//
// Future<void> _drawSignature(WidgetTester tester) async {
//   final Finder signatures = find.byType(Signature);
//   expect(signatures, findsWidgets, reason: 'Signature pad not found in dialog.');
//
//   for (int i = 0; i < signatures.evaluate().length; i++) {
//     final Finder candidate = signatures.at(i);
//     try {
//       await tester.ensureVisible(candidate);
//       await tester.pump(const Duration(milliseconds: 120));
//     } catch (_) {}
//   }
//
//   final Finder signatureFinder = find.byType(Signature).hitTestable();
//   expect(signatureFinder, findsWidgets, reason: 'Signature pad is not tappable.');
//
//   final Offset center = tester.getCenter(signatureFinder.first);
//
//   final TestGesture gesture = await tester.startGesture(
//     Offset(center.dx - 50, center.dy),
//   );
//   await gesture.moveTo(Offset(center.dx + 50, center.dy + 20));
//   await gesture.up();
//
//   await tester.pumpAndSettle(const Duration(milliseconds: 600));
// }
//
// Future<void> _tapVisibleTextContaining(
//   WidgetTester tester,
//   String text, {
//   int index = 0,
// }) async {
//   final Finder visible = find.textContaining(text);
//   expect(
//     visible,
//     findsWidgets,
//     reason: 'Expected text containing "$text" before tapping.',
//   );
//
//   final List<Element> matches = visible.evaluate().toList();
//   expect(
//     matches.length > index,
//     isTrue,
//     reason: 'Requested index $index for text containing "$text" but found ${matches.length}.',
//   );
//
//   Finder tappable = find.textContaining(text).hitTestable();
//   if (tappable.evaluate().length > index) {
//     final Finder target = tappable.at(index);
//     await tester.ensureVisible(target);
//     await tester.tap(target, warnIfMissed: false);
//     await tester.pumpAndSettle(const Duration(milliseconds: 700));
//     return;
//   }
//
//   for (int i = 0; i < matches.length; i++) {
//     final Finder candidate = visible.at(i);
//     try {
//       await tester.ensureVisible(candidate);
//       await tester.pumpAndSettle(const Duration(milliseconds: 200));
//     } catch (_) {}
//   }
//
//   tappable = find.textContaining(text).hitTestable();
//   expect(
//     tappable,
//     findsWidgets,
//     reason: 'Text containing "$text" is still not tappable after scrolling into view.',
//   );
//
//   final Finder target = tappable.at(index);
//   await tester.ensureVisible(target);
//   await tester.tap(target, warnIfMissed: false);
//   await tester.pumpAndSettle(const Duration(milliseconds: 700));
// }
//
// bool _anyVisibleCheckboxChecked(WidgetTester tester) {
//   final Finder visibleCheckboxes = find.byType(Checkbox).hitTestable();
//   final int count = visibleCheckboxes.evaluate().length;
//   if (count == 0) return false;
//
//   for (int i = 0; i < count; i++) {
//     final Checkbox checkbox = tester.widget<Checkbox>(visibleCheckboxes.at(i));
//     if (checkbox.value == true) return true;
//   }
//
//   return false;
// }
