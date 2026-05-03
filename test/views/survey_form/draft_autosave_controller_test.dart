import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:survey_project/views/survey_form/health/health_form_view.dart';
import 'package:survey_project/views/survey_form/helper/draft_autosave_controller.dart';
import 'package:survey_project/views/survey_form/refuse/refuse_survey_view.dart';

void main() {
  group('submitted draft cleanup helpers', () {
    test('health cleanup prefers active draft id', () {
      expect(
        healthSubmittedDraftIdForCleanup(activeDraftId: 22, initialDraftId: 11),
        22,
      );
    });

    test('health cleanup falls back to initial draft id', () {
      expect(
        healthSubmittedDraftIdForCleanup(
          activeDraftId: null,
          initialDraftId: 11,
        ),
        11,
      );
    });

    test('refuse cleanup prefers active draft id', () {
      expect(
        refuseSubmittedDraftIdForCleanup(activeDraftId: 44, initialDraftId: 33),
        44,
      );
    });

    test('refuse cleanup returns null when no draft exists', () {
      expect(
        refuseSubmittedDraftIdForCleanup(
          activeDraftId: null,
          initialDraftId: null,
        ),
        isNull,
      );
    });
  });

  group('hasMeaningfulDraftPayload', () {
    test('returns false for an empty payload', () {
      expect(hasMeaningfulDraftPayload(const <String, dynamic>{}), isFalse);
    });

    test('returns false when payload only contains ignored metadata', () {
      final payload = <String, dynamic>{
        'latitude': 14.1,
        'longitude': 121.0,
        'created_at': '2026-04-14T00:00:00.000Z',
        'last_updated': '2026-04-14T00:00:01.000Z',
        'privacy_policy_consent': false,
      };

      expect(
        hasMeaningfulDraftPayload(
          payload,
          ignoredKeys: const <String>{
            'latitude',
            'longitude',
            'created_at',
            'last_updated',
            'privacy_policy_consent',
          },
        ),
        isFalse,
      );
    });

    test('returns false when refuse payload only contains fixed defaults', () {
      final payload = <String, dynamic>{
        'region': 'REGION III',
        'province': 'BULACAN',
        'municipality': 'MARILAO',
        'latitude': 14.8,
        'longitude': 120.9,
        'created_at': '',
      };

      expect(
        hasMeaningfulDraftPayload(
          payload,
          ignoredKeys: const <String>{
            'region',
            'province',
            'municipality',
            'latitude',
            'longitude',
            'created_at',
          },
        ),
        isFalse,
      );
    });

    test('returns true when user-entered content exists', () {
      expect(
        hasMeaningfulDraftPayload(<String, dynamic>{
          'remarks': 'Needs followup',
        }),
        isTrue,
      );
    });
  });

  group('hasRequiredDraftFieldValues', () {
    test('returns false when any required field is missing', () {
      expect(
        hasRequiredDraftFieldValues(<String, dynamic>{
          'first_name': 'Ana',
          'last_name': '',
          'remarks': 'Needs followup',
        }, const <String>{'first_name', 'last_name'}),
        isFalse,
      );
    });

    test('returns true when all required fields contain values', () {
      expect(
        hasRequiredDraftFieldValues(<String, dynamic>{
          'first_name': 'Ana',
          'last_name': 'Santos',
        }, const <String>{'first_name', 'last_name'}),
        isTrue,
      );
    });
  });

  group('canSaveHealthExitDraft', () {
    test('returns false when meaningful data exists but last name is missing', () {
      expect(
        canSaveHealthExitDraft(<String, dynamic>{
          'first_name': 'Ana',
          'last_name': '',
          'remarks': 'Needs followup',
        }),
        isFalse,
      );
    });

    test('returns true when meaningful data and required names exist', () {
      expect(
        canSaveHealthExitDraft(<String, dynamic>{
          'first_name': 'Ana',
          'last_name': 'Santos',
          'remarks': 'Needs followup',
        }),
        isTrue,
      );
    });
  });

  group('DraftAutosaveController', () {
    test(
      'debounced autosave inserts a new draft for changed payload',
      () async {
        final writes = <Map<String, dynamic>>[];

        final controller = DraftAutosaveController<Map<String, dynamic>>(
          debounceDuration: const Duration(milliseconds: 250),
          initialComparablePayload: const <String, dynamic>{},
          buildComparablePayload: () => <String, dynamic>{'first_name': 'Ana'},
          buildPersistedPayload: () async => <String, dynamic>{
            'first_name': 'Ana',
            'device_id': 'device-1',
          },
          findExisting: (int draftId) async => null,
          insertDraft: (Map<String, dynamic> draft) async => writes.add(draft),
          updateDraft: (Map<String, dynamic> draft) async => writes.add(draft),
          createDraft:
              ({
                required int draftId,
                required String createdAtIso,
                required String formJson,
              }) => <String, dynamic>{
                'id': draftId,
                'createdAt': createdAtIso,
                'formJson': jsonDecode(formJson) as Map<String, dynamic>,
              },
          now: () => DateTime.fromMillisecondsSinceEpoch(251, isUtc: true),
        );

        controller.schedule();
        await Future<void>.delayed(const Duration(milliseconds: 225));
        expect(writes, isEmpty);

        await Future<void>.delayed(const Duration(milliseconds: 75));
        expect(writes, hasLength(1));
        expect(writes.single['id'], 251);
        expect(writes.single['formJson'], containsPair('first_name', 'Ana'));
      },
    );

    test('autosave updates an existing draft id on later changes', () async {
      final inserted = <Map<String, dynamic>>[];
      final updated = <Map<String, dynamic>>[];
      var currentName = 'Ana';

      final controller = DraftAutosaveController<Map<String, dynamic>>(
        debounceDuration: Duration.zero,
        initialComparablePayload: const <String, dynamic>{},
        buildComparablePayload: () => <String, dynamic>{
          'first_name': currentName,
        },
        buildPersistedPayload: () async => <String, dynamic>{
          'first_name': currentName,
        },
        findExisting: (int draftId) async =>
            inserted.isEmpty ? null : inserted.first,
        insertDraft: (Map<String, dynamic> draft) async => inserted.add(draft),
        updateDraft: (Map<String, dynamic> draft) async => updated.add(draft),
        createDraft:
            ({
              required int draftId,
              required String createdAtIso,
              required String formJson,
            }) => <String, dynamic>{
              'id': draftId,
              'createdAt': createdAtIso,
              'formJson': jsonDecode(formJson) as Map<String, dynamic>,
            },
        now: () => DateTime.fromMillisecondsSinceEpoch(50, isUtc: true),
      );

      await controller.flush();
      currentName = 'Bea';
      await controller.flush();

      expect(inserted, hasLength(1));
      expect(updated, hasLength(1));
      expect(updated.single['id'], inserted.single['id']);
      expect(updated.single['formJson'], containsPair('first_name', 'Bea'));
    });

    test('autosave skips unchanged or empty payloads', () async {
      final writes = <Map<String, dynamic>>[];
      var currentPayload = <String, dynamic>{};

      final controller = DraftAutosaveController<Map<String, dynamic>>(
        debounceDuration: Duration.zero,
        initialComparablePayload: const <String, dynamic>{},
        buildComparablePayload: () => currentPayload,
        buildPersistedPayload: () async => currentPayload,
        findExisting: (int draftId) async => null,
        insertDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        updateDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        createDraft:
            ({
              required int draftId,
              required String createdAtIso,
              required String formJson,
            }) => <String, dynamic>{
              'id': draftId,
              'createdAt': createdAtIso,
              'formJson': jsonDecode(formJson) as Map<String, dynamic>,
            },
        now: () => DateTime.fromMillisecondsSinceEpoch(99, isUtc: true),
      );

      await controller.flush();
      currentPayload = <String, dynamic>{'remarks': 'first'};
      await controller.flush();
      await controller.flush();

      expect(writes, hasLength(1));
    });

    test('autosave skips payloads until required names are present', () async {
      final writes = <Map<String, dynamic>>[];
      var currentPayload = <String, dynamic>{
        'first_name': 'Ana',
        'last_name': '',
        'remarks': 'Needs followup',
      };

      final controller = DraftAutosaveController<Map<String, dynamic>>(
        debounceDuration: Duration.zero,
        initialComparablePayload: const <String, dynamic>{},
        buildComparablePayload: () => hasRequiredDraftFieldValues(
              currentPayload,
              const <String>{'first_name', 'last_name'},
            )
            ? currentPayload
            : const <String, dynamic>{},
        buildPersistedPayload: () async => currentPayload,
        findExisting: (int draftId) async => null,
        insertDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        updateDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        createDraft:
            ({
              required int draftId,
              required String createdAtIso,
              required String formJson,
            }) => <String, dynamic>{
              'id': draftId,
              'createdAt': createdAtIso,
              'formJson': jsonDecode(formJson) as Map<String, dynamic>,
            },
        now: () => DateTime.fromMillisecondsSinceEpoch(200, isUtc: true),
      );

      await controller.flush();
      expect(writes, isEmpty);

      currentPayload = <String, dynamic>{
        'first_name': 'Ana',
        'last_name': 'Santos',
        'remarks': 'Needs followup',
      };
      await controller.flush();

      expect(writes, hasLength(1));
      expect(writes.single['formJson'], containsPair('last_name', 'Santos'));
    });

    test('ignored metadata keys do not trigger a new save', () async {
      final writes = <Map<String, dynamic>>[];
      var currentPayload = <String, dynamic>{
        'remarks': 'same',
        'latitude': 14.1,
        'last_updated': '2026-04-14T12:00:00.000Z',
      };

      final controller = DraftAutosaveController<Map<String, dynamic>>(
        debounceDuration: Duration.zero,
        initialComparablePayload: currentPayload,
        ignoredComparableKeys: const <String>{
          'latitude',
          'longitude',
          'credential_id',
          'user_name',
          'device_id',
          'device_name',
          'created_at',
          'last_updated',
          'privacy_policy_consent_at',
        },
        buildComparablePayload: () => currentPayload,
        buildPersistedPayload: () async => currentPayload,
        findExisting: (int draftId) async => null,
        insertDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        updateDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        createDraft:
            ({
              required int draftId,
              required String createdAtIso,
              required String formJson,
            }) => <String, dynamic>{
              'id': draftId,
              'createdAt': createdAtIso,
              'formJson': jsonDecode(formJson) as Map<String, dynamic>,
            },
        now: () => DateTime.fromMillisecondsSinceEpoch(120, isUtc: true),
      );

      currentPayload = <String, dynamic>{
        'remarks': 'same',
        'latitude': 14.2,
        'last_updated': '2026-04-14T12:00:05.000Z',
      };
      await controller.flush();

      expect(writes, isEmpty);
    });

    test(
      'autosave skips refuse payload that only contains fixed defaults',
      () async {
        final writes = <Map<String, dynamic>>[];

        final controller = DraftAutosaveController<Map<String, dynamic>>(
          debounceDuration: Duration.zero,
          initialComparablePayload: const <String, dynamic>{},
          ignoredComparableKeys: const <String>{
            'region',
            'province',
            'municipality',
            'latitude',
            'longitude',
            'created_at',
          },
          buildComparablePayload: () => <String, dynamic>{
            'region': 'REGION III',
            'province': 'BULACAN',
            'municipality': 'MARILAO',
            'latitude': 14.8,
            'longitude': 120.9,
            'created_at': '2026-04-14T00:00:00.000Z',
          },
          buildPersistedPayload: () async => <String, dynamic>{
            'region': 'REGION III',
            'province': 'BULACAN',
            'municipality': 'MARILAO',
          },
          findExisting: (int draftId) async => null,
          insertDraft: (Map<String, dynamic> draft) async => writes.add(draft),
          updateDraft: (Map<String, dynamic> draft) async => writes.add(draft),
          createDraft:
              ({
                required int draftId,
                required String createdAtIso,
                required String formJson,
              }) => <String, dynamic>{
                'id': draftId,
                'createdAt': createdAtIso,
                'formJson': jsonDecode(formJson) as Map<String, dynamic>,
              },
        );

        await controller.flush();

        expect(writes, isEmpty);
      },
    );

    test('autosave skips health payload that only contains metadata', () async {
      final writes = <Map<String, dynamic>>[];

      final controller = DraftAutosaveController<Map<String, dynamic>>(
        debounceDuration: Duration.zero,
        initialComparablePayload: const <String, dynamic>{},
        ignoredComparableKeys: const <String>{
          'latitude',
          'longitude',
          'credential_id',
          'user_name',
          'device_id',
          'device_name',
          'created_at',
          'last_updated',
          'privacy_policy_consent',
          'privacy_policy_consent_at',
        },
        buildComparablePayload: () => <String, dynamic>{
          'latitude': 14.1,
          'longitude': 121.0,
          'created_at': '2026-04-14T00:00:00.000Z',
          'last_updated': '2026-04-14T00:00:01.000Z',
          'privacy_policy_consent': true,
          'privacy_policy_consent_at': '2026-04-14T00:00:01.000Z',
        },
        buildPersistedPayload: () async => <String, dynamic>{
          'privacy_policy_consent': true,
        },
        findExisting: (int draftId) async => null,
        insertDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        updateDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        createDraft:
            ({
              required int draftId,
              required String createdAtIso,
              required String formJson,
            }) => <String, dynamic>{
              'id': draftId,
              'createdAt': createdAtIso,
              'formJson': jsonDecode(formJson) as Map<String, dynamic>,
            },
      );

      await controller.flush();

      expect(writes, isEmpty);
    });

    test(
      'controller can reuse an initial draft id and update it silently',
      () async {
        final inserted = <Map<String, dynamic>>[];
        final updated = <Map<String, dynamic>>[];
        var payload = <String, dynamic>{'remarks': 'draft'};

        final controller = DraftAutosaveController<Map<String, dynamic>>(
          debounceDuration: Duration.zero,
          initialDraftId: 777,
          initialComparablePayload: const <String, dynamic>{},
          buildComparablePayload: () => payload,
          buildPersistedPayload: () async => payload,
          findExisting: (int draftId) async =>
              draftId == 777 ? <String, dynamic>{'id': 777} : null,
          insertDraft: (Map<String, dynamic> draft) async =>
              inserted.add(draft),
          updateDraft: (Map<String, dynamic> draft) async => updated.add(draft),
          createDraft:
              ({
                required int draftId,
                required String createdAtIso,
                required String formJson,
              }) => <String, dynamic>{
                'id': draftId,
                'createdAt': createdAtIso,
                'formJson': jsonDecode(formJson) as Map<String, dynamic>,
              },
        );

        await controller.flush();

        expect(inserted, isEmpty);
        expect(updated, hasLength(1));
        expect(updated.single['id'], 777);
      },
    );

    test('disposing the controller cancels pending autosave work', () async {
      final writes = <Map<String, dynamic>>[];

      final controller = DraftAutosaveController<Map<String, dynamic>>(
        debounceDuration: const Duration(milliseconds: 100),
        initialComparablePayload: const <String, dynamic>{},
        buildComparablePayload: () => <String, dynamic>{'remarks': 'late'},
        buildPersistedPayload: () async => <String, dynamic>{'remarks': 'late'},
        findExisting: (int draftId) async => null,
        insertDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        updateDraft: (Map<String, dynamic> draft) async => writes.add(draft),
        createDraft:
            ({
              required int draftId,
              required String createdAtIso,
              required String formJson,
            }) => <String, dynamic>{
              'id': draftId,
              'createdAt': createdAtIso,
              'formJson': jsonDecode(formJson) as Map<String, dynamic>,
            },
      );

      controller.schedule();
      controller.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 125));

      expect(writes, isEmpty);
    });
  });
}
