import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_project/data/database/entities/refuse_survey_entity.dart';
import 'package:survey_project/data/database/entities/survey_form_entity.dart';
import 'package:survey_project/views/dashboard/components/dash_refuse_draft_section.dart';
import 'package:survey_project/views/dashboard/components/dash_survey_draft_section.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(
      home: Scaffold(body: child),
    );
  }

  List<SurveyForm> buildSurveyForms(int count) {
    return List.generate(
      count,
      (index) => SurveyForm(
        id: index + 1,
        formJson: json.encode({
          'first_name': 'Survey',
          'middle_name': '',
          'last_name': 'User ${index + 1}',
        }),
        createdAt: 'survey-${index + 1}',
      ),
    );
  }

  List<RefuseSurvey> buildRefuseForms(int count) {
    return List.generate(
      count,
      (index) => RefuseSurvey(
        id: index + 1,
        formJson: '{}',
        createdAt: 'refuse-${index + 1}',
      ),
    );
  }

  group('DashSurveyDraftSection pagination', () {
    testWidgets('shows 10 rows on the first page and navigates to the next page', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          DashSurveyDraftSection(
            surveyForms: buildSurveyForms(11),
            isSurveyFormsLoading: false,
            syncingSurveyDraftId: null,
            onLoadSurveyForms: () {},
            onSyncSurveyDraft: (_) {},
            onOpenSurveyDraft: (_) {},
            onConfirmDeleteSurveyForm: (_) {},
          ),
        ),
      );

      expect(find.text('Page 1 of 2'), findsOneWidget);
      expect(find.text('Survey User 1'), findsOneWidget);
      expect(find.text('Survey User 10'), findsOneWidget);
      expect(find.text('Survey User 11'), findsNothing);

      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Page 2 of 2'), findsOneWidget);
      expect(find.text('Survey User 1'), findsNothing);
      expect(find.text('Survey User 11'), findsOneWidget);
    });
  });

  group('DashRefuseDraftSection pagination', () {
    testWidgets('hides pagination controls when there are 10 or fewer rows', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          DashRefuseDraftSection(
            refuseForms: buildRefuseForms(10),
            isRefuseFormsLoading: false,
            syncingRefuseDraftId: null,
            onLoadRefuseForms: () {},
            onSyncRefuseDraft: (_) {},
            onViewRefuseDraft: (_) {},
            onConfirmDeleteRefuseForm: (_) {},
          ),
        ),
      );

      expect(find.textContaining('Page '), findsNothing);
      expect(find.byIcon(Icons.chevron_left_rounded), findsNothing);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });

    testWidgets('renders the second page when navigating forward', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          DashRefuseDraftSection(
            refuseForms: buildRefuseForms(11),
            isRefuseFormsLoading: false,
            syncingRefuseDraftId: null,
            onLoadRefuseForms: () {},
            onSyncRefuseDraft: (_) {},
            onViewRefuseDraft: (_) {},
            onConfirmDeleteRefuseForm: (_) {},
          ),
        ),
      );

      expect(find.text('Page 1 of 2'), findsOneWidget);
      expect(find.text('refuse-10'), findsOneWidget);
      expect(find.text('refuse-11'), findsNothing);

      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Page 2 of 2'), findsOneWidget);
      expect(find.text('refuse-10'), findsNothing);
      expect(find.text('refuse-11'), findsOneWidget);
    });
  });
}
