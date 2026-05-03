import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_project/bloc/post_bloc/post_bloc.dart';
import 'package:survey_project/data/model/api_result.dart';
import 'package:survey_project/views/splash/splash_screen_view.dart';

class TestPostBloc extends PostBloc {
  void emitState(PostState state) => emit(state);
}

void main() {
  Widget buildSubject(
    TestPostBloc bloc, {
    Future<void> Function()? seedData,
  }) {
    return MaterialApp(
      home: SplashScreenView(
        bloc: bloc,
        autoFetchMaintenance: false,
        splashDelay: Duration.zero,
        seedData: seedData ?? () async {},
        loginBuilder: () => const SizedBox(key: Key('login-screen')),
        maintenanceBuilder:
            (maintenance) => SizedBox(
              key: const Key('maintenance-screen'),
              child: Text(maintenance.title ?? ''),
            ),
      ),
    );
  }

  testWidgets('navigates to maintenance when maintenance is active', (
    WidgetTester tester,
  ) async {
    final bloc = TestPostBloc();

    await tester.pumpWidget(buildSubject(bloc));

    bloc.emitState(
      FetchAppMaintenanceSuccessState(
        apiResult: APIResult(
          status: true,
          message: 'success',
          result: <String, dynamic>{
            'title': 'Scheduled Maintenance',
            'is_active': 1,
          },
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('maintenance-screen')), findsOneWidget);
    expect(find.text('Scheduled Maintenance'), findsOneWidget);
    expect(find.byKey(const Key('login-screen')), findsNothing);
  });

  testWidgets('navigates to login when maintenance is inactive', (
    WidgetTester tester,
  ) async {
    final bloc = TestPostBloc();

    await tester.pumpWidget(buildSubject(bloc));

    bloc.emitState(
      FetchAppMaintenanceSuccessState(
        apiResult: APIResult(
          status: true,
          message: 'success',
          result: <String, dynamic>{
            'title': 'Scheduled Maintenance',
            'is_active': 0,
          },
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-screen')), findsOneWidget);
    expect(find.byKey(const Key('maintenance-screen')), findsNothing);
  });

  testWidgets('does not continue to login when seeding locations fails', (
    WidgetTester tester,
  ) async {
    final bloc = TestPostBloc();

    await tester.pumpWidget(
      buildSubject(
        bloc,
        seedData: () async {
          throw Exception('seed failed');
        },
      ),
    );

    bloc.emitState(
      FetchAppMaintenanceSuccessState(
        apiResult: APIResult(
          status: true,
          message: 'success',
          result: <String, dynamic>{
            'title': 'Scheduled Maintenance',
            'is_active': 0,
          },
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-screen')), findsNothing);
    expect(find.textContaining('Local data setup failed.'), findsOneWidget);
  });

  testWidgets('recovers from maintenance fetch errors by continuing to login', (
    WidgetTester tester,
  ) async {
    final bloc = TestPostBloc();

    await tester.pumpWidget(buildSubject(bloc));

    bloc.emitState(PostInternetErrorState());

    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-screen')), findsOneWidget);
  });
}
