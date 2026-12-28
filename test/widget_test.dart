import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notebook_app/core/constants/app_strings.dart';
import 'package:notebook_app/core/utils/jalali_date.dart';
import 'package:notebook_app/main.dart';
import 'package:notebook_app/models/app_settings.dart';
import 'package:notebook_app/models/note.dart';
import 'package:notebook_app/services/note_storage.dart';
import 'package:notebook_app/services/settings_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('JalaliDateFormatter converts Gregorian date to Persian Jalali', () {
    final date = DateTime(2026, 12, 28, 18, 30, 48);
    final formatted = JalaliDateFormatter.formatFull(date);
    expect(formatted, contains('۱۸:۳۰:۴۸'));
    expect(formatted, contains('دی'));
    expect(formatted, contains('۱۴۰۵'));
  });

  test('NoteStorage and SettingsStorage persist notes, images, and settings',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final noteStorage = NoteStorage(prefs);
    final settingsStorage = SettingsStorage(prefs);
    final now = DateTime(2026, 12, 28, 12, 0);

    final note = Note(
      id: '1',
      title: 'خرید روزانه',
      content: 'نان، شیر، میوه',
      createdAt: now,
      updatedAt: now,
      isPinned: true,
      colorIndex: 2,
      imagePaths: const ['/tmp/sample.jpg'],
    );

    await noteStorage.saveNotes([note]);
    final loadedNotes = await noteStorage.loadNotes();
    expect(loadedNotes, hasLength(1));
    expect(loadedNotes.first.title, 'خرید روزانه');
    expect(loadedNotes.first.isPinned, isTrue);
    expect(loadedNotes.first.imagePaths, ['/tmp/sample.jpg']);

    const settings = AppSettings(
      fontId: 'sahel',
      fontSizeId: 'large',
      appColorId: 'purple',
      listBgId: 'warm_paper',
      noteBgId: 'cream',
      confirmBeforeSave: true,
    );
    await settingsStorage.saveSettings(settings);
    final loadedSettings = await settingsStorage.loadSettings();
    expect(loadedSettings.fontId, 'sahel');
    expect(loadedSettings.fontSizeId, 'large');
    expect(loadedSettings.appColorId, 'purple');
    expect(loadedSettings.listBgId, 'warm_paper');
    expect(loadedSettings.noteBgId, 'cream');
    expect(loadedSettings.confirmBeforeSave, isTrue);
  });

  testWidgets('NotebookApp shows splash then empty state and creates a note', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final noteStorage = NoteStorage(prefs);
    final settingsStorage = SettingsStorage(prefs);

    await tester.pumpWidget(
      NotebookApp(
        storage: noteStorage,
        settingsStorage: settingsStorage,
        splashDuration: const Duration(milliseconds: 50),
      ),
    );

    expect(find.text(AppStrings.appTagline), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.emptyNotesMessage), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.newNoteTooltip));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.voiceInputLabel), findsOneWidget);
    expect(find.text(AppStrings.addImageLabel), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.noteTitleHint),
      'یادداشت اول',
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.noteContentHint),
      'این یک متن آزمایشی است',
    );

    await tester.tap(find.byTooltip(AppStrings.saveTooltip));
    await tester.pumpAndSettle();

    expect(find.text('یادداشت اول'), findsOneWidget);
    expect(find.text('این یک متن آزمایشی است'), findsOneWidget);

    final saved = await noteStorage.loadNotes();
    expect(saved, hasLength(1));
    expect(saved.first.title, 'یادداشت اول');
  });

  testWidgets('SettingsScreen updates font and background preferences', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final noteStorage = NoteStorage(prefs);
    final settingsStorage = SettingsStorage(prefs);

    await tester.pumpWidget(
      NotebookApp(
        storage: noteStorage,
        settingsStorage: settingsStorage,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(AppStrings.settingsTooltip));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.settingsTitle), findsOneWidget);
    expect(find.text(AppStrings.listBackgroundColorTitle), findsOneWidget);
    expect(find.text(AppStrings.noteBackgroundColorTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.fontFamilyTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ساحل'));
    await tester.pumpAndSettle();

    final savedSettings = await settingsStorage.loadSettings();
    expect(savedSettings.fontId, 'sahel');
  });

  testWidgets('Search filters notes and delete from card can be undone', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final noteStorage = NoteStorage(prefs);
    final settingsStorage = SettingsStorage(prefs);
    final now = DateTime.now();

    await noteStorage.saveNotes([
      Note(
        id: '1',
        title: 'کارهای امروز',
        content: 'تمرین فلاتر',
        createdAt: now,
        updatedAt: now,
      ),
      Note(
        id: '2',
        title: 'لیست کتاب',
        content: 'رمان جدید',
        createdAt: now,
        updatedAt: now.subtract(const Duration(minutes: 5)),
      ),
    ]);

    await tester.pumpWidget(
      NotebookApp(
        storage: noteStorage,
        settingsStorage: settingsStorage,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(AppStrings.searchTooltip));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'فلاتر');
    await tester.pumpAndSettle();

    expect(find.text('کارهای امروز'), findsOneWidget);
    expect(find.text('لیست کتاب'), findsNothing);

    await tester.tap(find.byTooltip(AppStrings.closeSearchTooltip));
    await tester.pumpAndSettle();
    expect(find.text('لیست کتاب'), findsOneWidget);

    // Tap the direct Delete button on the first card, confirm in custom dialog, then undo
    await tester.tap(find.byTooltip(AppStrings.deleteAction).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.deleteAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noteDeletedMessage), findsOneWidget);
    await tester.tap(find.text(AppStrings.undoAction));
    await tester.pumpAndSettle();
    expect(find.text('کارهای امروز'), findsOneWidget);
  });
}
