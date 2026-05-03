import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_project/data/model/maintenance.dart';
import 'package:survey_project/views/maintenance/maintenance_view.dart';

void main() {
  Widget buildSubject(Maintenance maintenance) {
    return MaterialApp(home: MaintenanceView(maintenance: maintenance));
  }

  testWidgets('renders maintenance details from model', (
    WidgetTester tester,
  ) async {
    final maintenance = Maintenance(
      title: 'Scheduled Maintenance',
      description:
          'Survey submission is temporarily unavailable while we update the service.',
      isActive: true,
      dateModified: '2026-04-15T10:30:00Z',
    );

    await tester.pumpWidget(buildSubject(maintenance));

    expect(find.text('Scheduled Maintenance'), findsOneWidget);
    expect(
      find.text(
        'Survey submission is temporarily unavailable while we update the service.',
      ),
      findsOneWidget,
    );
    expect(find.text('Maintenance Active'), findsNWidgets(2));
    expect(find.text('Last updated'), findsOneWidget);
  });

  testWidgets('renders fallback text when fields are missing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildSubject(Maintenance()));

    expect(find.text('System Maintenance'), findsOneWidget);
    expect(
      find.text(
        'The survey service is temporarily unavailable. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(find.text('Please try again later'), findsOneWidget);
  });
}
