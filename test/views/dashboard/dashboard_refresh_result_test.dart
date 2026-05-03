import 'package:flutter_test/flutter_test.dart';
import 'package:survey_project/views/dashboard/helper/_helper.dart';

void main() {
  group('shouldRefreshDashboardAfterHealthSurvey', () {
    test('returns true when the survey view explicitly requests a refresh', () {
      expect(shouldRefreshDashboardAfterHealthSurvey(true), isTrue);
    });

    test('returns false when the survey view returns no refresh signal', () {
      expect(shouldRefreshDashboardAfterHealthSurvey(null), isFalse);
    });
  });

  group('shouldRefreshDashboardAfterRefuseSurvey', () {
    test('returns true when the refuse view explicitly requests a refresh', () {
      expect(shouldRefreshDashboardAfterRefuseSurvey(true), isTrue);
    });

    test('returns false when the refuse view returns no refresh signal', () {
      expect(shouldRefreshDashboardAfterRefuseSurvey(null), isFalse);
    });
  });
}
