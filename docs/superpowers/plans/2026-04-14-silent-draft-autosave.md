# Silent Draft Autosave Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add silent local draft autosave for the health and refuse survey forms without changing the existing draft JSON shape or the manual save buttons.

**Architecture:** Add one small reusable autosave coordinator in the survey form area, then wire each view state to schedule debounced writes when in-memory form state changes. Silent autosave will skip unchanged payloads, reuse the same local draft tables, and keep submit-time deletion behavior intact.

**Tech Stack:** Flutter, Dart async/timers, Floor local database, flutter_test

---

### Task 1: Add Autosave Coordinator Tests

**Files:**
- Create: `test/views/survey_form/draft_autosave_controller_test.dart`
- Test: `test/views/survey_form/draft_autosave_controller_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
test('debounced autosave inserts a new draft for changed payload', () async {
  // Verify a scheduled save writes exactly once after debounce.
});

test('autosave updates an existing draft id on later changes', () async {
  // Verify subsequent changed payloads reuse and update the same draft id.
});

test('autosave skips unchanged or empty payloads', () async {
  // Verify taps/builds without real data changes do not create drafts.
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: FAIL because `draft_autosave_controller.dart` does not exist yet.

- [ ] **Step 3: Write minimal implementation**

```dart
class DraftAutosaveController<T> {
  // Debounce timer, snapshot comparison, insert/update routing.
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add test/views/survey_form/draft_autosave_controller_test.dart lib/views/survey_form/draft_autosave_controller.dart
git commit -m "feat: add draft autosave controller"
```

### Task 2: Wire Health Form Silent Autosave

**Files:**
- Modify: `lib/views/survey_form/health/health_form_view.dart`
- Modify: `lib/views/survey_form/draft_autosave_controller.dart`
- Test: `test/views/survey_form/draft_autosave_controller_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
test('controller snapshot logic treats ignored metadata keys as unchanged', () async {
  // Health autosave should not fire from location/device timestamp noise alone.
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: FAIL because ignored-key normalization is missing.

- [ ] **Step 3: Write minimal implementation**

```dart
// In health_form_view.dart:
// - create one DraftAutosaveController<SurveyForm>
// - add controller listeners in initState
// - schedule autosave from setState/controller edits
// - build comparable payload by stripping metadata-only keys
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/views/survey_form/health/health_form_view.dart lib/views/survey_form/draft_autosave_controller.dart test/views/survey_form/draft_autosave_controller_test.dart
git commit -m "feat: autosave health survey drafts"
```

### Task 3: Wire Refuse Form Silent Autosave

**Files:**
- Modify: `lib/views/survey_form/refuse/refuse_survey_view.dart`
- Modify: `lib/views/survey_form/draft_autosave_controller.dart`
- Test: `test/views/survey_form/draft_autosave_controller_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
test('controller can reuse an initial draft id and update it silently', () async {
  // Refuse drafts loaded from dashboard should keep the same local id.
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: FAIL because initial-draft reuse handling is incomplete.

- [ ] **Step 3: Write minimal implementation**

```dart
// In refuse_survey_view.dart:
// - create one DraftAutosaveController<RefuseSurvey>
// - add text listeners and schedule autosave from setState/controller edits
// - keep manual Save Draft confirmation and submit deletion unchanged
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/views/survey_form/refuse/refuse_survey_view.dart lib/views/survey_form/draft_autosave_controller.dart test/views/survey_form/draft_autosave_controller_test.dart
git commit -m "feat: autosave refuse survey drafts"
```

### Task 4: Verify End-to-End Safety

**Files:**
- Modify: `lib/views/survey_form/health/health_form_view.dart`
- Modify: `lib/views/survey_form/refuse/refuse_survey_view.dart`
- Test: `test/views/survey_form/draft_autosave_controller_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
test('disposing the controller cancels pending autosave work', () async {
  // Navigating away after manual save should not trigger a late duplicate write.
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: FAIL because dispose cancellation is not covered.

- [ ] **Step 3: Write minimal implementation**

```dart
// Ensure controller.dispose() cancels pending timers and both views call it.
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/views/survey_form/draft_autosave_controller_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/views/survey_form/draft_autosave_controller.dart lib/views/survey_form/health/health_form_view.dart lib/views/survey_form/refuse/refuse_survey_view.dart test/views/survey_form/draft_autosave_controller_test.dart
git commit -m "test: verify draft autosave lifecycle"
```
