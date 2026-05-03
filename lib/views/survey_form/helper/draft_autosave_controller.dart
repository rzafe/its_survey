import 'dart:async';
import 'dart:convert';

typedef DraftComparablePayloadBuilder = Map<String, dynamic> Function();
typedef DraftPersistedPayloadBuilder = Future<Map<String, dynamic>> Function();
typedef DraftFinder<T> = Future<T?> Function(int draftId);
typedef DraftWriter<T> = Future<void> Function(T draft);
typedef DraftFactory<T> =
    T Function({
      required int draftId,
      required String createdAtIso,
      required String formJson,
    });

String encodeComparableDraftPayload(
  Map<String, dynamic> payload, {
  Set<String> ignoredKeys = const <String>{},
}) {
  final normalized = _normalizeDraftValue(payload, ignoredKeys);
  return jsonEncode(normalized);
}

bool hasMeaningfulDraftPayload(
  Map<String, dynamic> payload, {
  Set<String> ignoredKeys = const <String>{},
}) {
  return !_isEncodedDraftPayloadEmpty(
    encodeComparableDraftPayload(payload, ignoredKeys: ignoredKeys),
  );
}

bool canPersistDraftPayload(
  Map<String, dynamic> payload, {
  Set<String> ignoredKeys = const <String>{},
}) {
  return hasMeaningfulDraftPayload(payload, ignoredKeys: ignoredKeys);
}

bool hasRequiredDraftFieldValues(
  Map<String, dynamic> payload,
  Iterable<String> requiredKeys,
) {
  for (final key in requiredKeys) {
    if (!_hasMeaningfulDraftValue(
      _normalizeDraftValue(payload[key], const <String>{}),
    )) {
      return false;
    }
  }

  return true;
}

class DraftAutosaveController<T> {
  DraftAutosaveController({
    required this.buildComparablePayload,
    required this.buildPersistedPayload,
    required this.findExisting,
    required this.insertDraft,
    required this.updateDraft,
    required this.createDraft,
    this.debounceDuration = const Duration(milliseconds: 800),
    this.initialDraftId,
    this.ignoredComparableKeys = const <String>{},
    Map<String, dynamic>? initialComparablePayload,
    DateTime Function()? now,
    void Function(Object error, StackTrace stackTrace)? onError,
    void Function(int draftId)? onDraftSaved,
  }) : _now = now ?? DateTime.now,
       _onError = onError,
       _onDraftSaved = onDraftSaved,
       _activeDraftId = initialDraftId,
       _lastComparableSnapshot = encodeComparableDraftPayload(
         initialComparablePayload ?? const <String, dynamic>{},
         ignoredKeys: ignoredComparableKeys,
       );

  final Duration debounceDuration;
  final int? initialDraftId;
  final Set<String> ignoredComparableKeys;
  final DraftComparablePayloadBuilder buildComparablePayload;
  final DraftPersistedPayloadBuilder buildPersistedPayload;
  final DraftFinder<T> findExisting;
  final DraftWriter<T> insertDraft;
  final DraftWriter<T> updateDraft;
  final DraftFactory<T> createDraft;

  final DateTime Function() _now;
  final void Function(Object error, StackTrace stackTrace)? _onError;
  final void Function(int draftId)? _onDraftSaved;

  Timer? _debounceTimer;
  String _lastComparableSnapshot;
  int? _activeDraftId;
  bool _disposed = false;
  bool _saveInFlight = false;

  int? get activeDraftId => _activeDraftId;

  void schedule() {
    if (_disposed) return;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDuration, () {
      unawaited(flush());
    });
  }

  Future<void> flush() async {
    if (_disposed || _saveInFlight) return;

    _debounceTimer?.cancel();
    _debounceTimer = null;

    final comparableSnapshot = encodeComparableDraftPayload(
      buildComparablePayload(),
      ignoredKeys: ignoredComparableKeys,
    );

    if (comparableSnapshot == _lastComparableSnapshot) return;
    if (!canPersistDraftPayload(
      buildComparablePayload(),
      ignoredKeys: ignoredComparableKeys,
    )) {
      return;
    }

    _saveInFlight = true;
    try {
      final now = _now();
      final createdAtIso = now.toIso8601String();
      final draftId =
          _activeDraftId ?? initialDraftId ?? now.millisecondsSinceEpoch;
      final existing = await findExisting(draftId);
      final payload = await buildPersistedPayload();
      final draft = createDraft(
        draftId: draftId,
        createdAtIso: createdAtIso,
        formJson: jsonEncode(payload),
      );

      if (existing == null) {
        await insertDraft(draft);
      } else {
        await updateDraft(draft);
      }

      _activeDraftId = draftId;
      _lastComparableSnapshot = comparableSnapshot;
      _onDraftSaved?.call(draftId);
    } catch (error, stackTrace) {
      _onError?.call(error, stackTrace);
    } finally {
      _saveInFlight = false;
    }
  }

  void markCurrentStateAsSaved() {
    _lastComparableSnapshot = encodeComparableDraftPayload(
      buildComparablePayload(),
      ignoredKeys: ignoredComparableKeys,
    );
  }

  void clearTrackedDraft() {
    _activeDraftId = null;
    _lastComparableSnapshot = encodeComparableDraftPayload(
      const <String, dynamic>{},
      ignoredKeys: ignoredComparableKeys,
    );
  }

  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }
}

dynamic _normalizeDraftValue(dynamic value, Set<String> ignoredKeys) {
  if (value is Map) {
    final entries =
        value.entries
            .where((entry) => !ignoredKeys.contains(entry.key.toString()))
            .map(
              (entry) => MapEntry(
                entry.key.toString(),
                _normalizeDraftValue(entry.value, ignoredKeys),
              ),
            )
            .where((entry) => _hasMeaningfulDraftValue(entry.value))
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key));

    return <String, dynamic>{
      for (final entry in entries) entry.key: entry.value,
    };
  }

  if (value is Iterable) {
    return value
        .map((item) => _normalizeDraftValue(item, ignoredKeys))
        .where(_hasMeaningfulDraftValue)
        .toList(growable: false);
  }

  if (value is String) {
    return value.trim();
  }

  return value;
}

bool _isEncodedDraftPayloadEmpty(String encodedPayload) {
  return encodedPayload == '{}' ||
      encodedPayload == '[]' ||
      encodedPayload == 'null';
}

bool _hasMeaningfulDraftValue(dynamic value) {
  if (value == null) return false;
  if (value is String) return value.trim().isNotEmpty;
  if (value is Iterable) return value.isNotEmpty;
  if (value is Map) return value.isNotEmpty;
  return true;
}
