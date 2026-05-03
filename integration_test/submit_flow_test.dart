// import 'dart:async';
//
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:integration_test/integration_test.dart';
//
// import 'package:survey_project/bloc/post_bloc/post_bloc.dart';
// import 'package:survey_project/views/dashboard/dashboard_view.dart';
// import 'package:survey_project/main.dart' as app;
//
// import 'test_payloads.dart';
//
// void main() {
//   IntegrationTestWidgetsFlutterBinding.ensureInitialized();
//
//   testWidgets('launch app and submit complete payload via PostBloc', (
//     tester,
//   ) async {
//     app.main();
//
//     await _loginIfNeeded(tester);
//
//     expect(
//       find.byType(DashboardView),
//       findsOneWidget,
//       reason: 'Dashboard should be visible before submit automation starts.',
//     );
//
//     final BuildContext context = tester.element(find.byType(DashboardView));
//     // ignore: use_build_context_synchronously
//     final PostBloc postBloc = context.read<PostBloc>();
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
//     postBloc.add(PostSubmitSurveyEvent(formData: buildCompleteSubmitPayload()));
//
//     final PostState result = await completion;
//
//     expect(
//       result,
//       anyOf(
//         isA<PostSubmitSurveySuccessState>(),
//         isA<PostSubmitSurveyErrorState>(),
//         isA<PostNoConnectionFormDataSavedState>(),
//         isA<PostNoConnectionSubmitSurveyState>(),
//       ),
//       reason: 'Submit flow must complete with a terminal submit state.',
//     );
//   });
// }
//
// Future<void> _loginIfNeeded(WidgetTester tester) async {
//   for (int i = 0; i < 40; i++) {
//     await tester.pump(const Duration(milliseconds: 500));
//     if (find.byType(DashboardView).evaluate().isNotEmpty ||
//         find.text('LOG IN').evaluate().isNotEmpty) {
//       break;
//     }
//   }
//
//   if (find.byType(DashboardView).evaluate().isNotEmpty) {
//     return;
//   }
//
//   expect(
//     find.text('LOG IN'),
//     findsWidgets,
//     reason: 'LOG IN button should appear for PIN screen.',
//   );
//
//   final Finder pinEditable = find.byType(EditableText).first;
//   await tester.enterText(pinEditable, '1234');
//   await tester.pump(const Duration(milliseconds: 300));
//
//   await tester.tap(find.text('LOG IN').first);
//
//   for (int i = 0; i < 30; i++) {
//     await tester.pump(const Duration(milliseconds: 500));
//     if (find.byType(DashboardView).evaluate().isNotEmpty) {
//       return;
//     }
//   }
//
//   expect(
//     find.byType(DashboardView),
//     findsOneWidget,
//     reason: 'Login did not reach dashboard. Check PIN entry automation.',
//   );
// }
//
