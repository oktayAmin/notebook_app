import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notebook_app/core/constants/app_strings.dart';
import 'package:notebook_app/core/utils/jalali_date.dart';
import 'package:notebook_app/main.dart';
import 'package:notebook_app/models/app_settings.dart';
import 'package:notebook_app/models/note.dart';
import 'package:notebook_app/models/note_block.dart';
import 'package:notebook_app/services/app_lock_service.dart';
import 'package:notebook_app/services/backup_service.dart';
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

  test('AppLockService supports password, secret question, and offline code',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final lock = AppLockService(prefs);

    final code = await lock.enableLock(
      password: '1234',
      secretQuestion: 'شهر تولد؟',
      secretAnswer: 'تهران',
    );

    expect(code, startsWith('FN-'));
    expect(await lock.verifyPassword('1234'), isTrue);
    expect(await lock.verifyPassword('0000'), isFalse);
    expect(await lock.verifySecretAnswer('تهران'), isTrue);
    expect(await lock.verifySecretAnswer('شیراز'), isFalse);
    expect(await lock.verifyRecoveryCode(code), isTrue);

    await lock.updatePassword('5678');
    expect(await lock.verifyPassword('5678'), isTrue);
  });

  test('BackupService serializes and restores notes and settings', () async {
    final backupService = BackupService();
    final now = DateTime(2026, 12, 28, 12, 0);
    final notes = [
      Note(
        id: '1',
        title: 'لیست خرید',
        createdAt: now,
        updatedAt: now,
        blocks: const [
          NoteBlock(
            id: 'b1',
            type: NoteBlockType.checklist,
            text: 'نان تازه',
            isChecked: true,
          ),
          NoteBlock(
            id: 'b2',
            type: NoteBlockType.paragraph,
            text: 'یادداشت تکمیلی',
          ),
        ],
      ),
    ];
    const settings = AppSettings(fontId: 'sahel', appColorId: 'purple');

    final jsonStr = backupService.serializeBackup(
      notes: notes,
      settings: settings,
    );
    final restored = backupService.parseBackup(jsonStr);

    expect(restored.notes, hasLength(1));
    expect(restored.notes.first.effectiveBlocks, hasLength(2));
    expect(restored.notes.first.effectiveBlocks.first.isChecked, isTrue);
    expect(restored.settings?.fontId, 'sahel');
    expect(restored.settings?.appColorId, 'purple');
  });

  testWidgets('NotebookApp shows splash, creates block note with checklist', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final noteStorage = NoteStorage(prefs);
    final settingsStorage = SettingsStorage(prefs);
    final lockService = AppLockService(prefs);

    await tester.pumpWidget(
      NotebookApp(
        storage: noteStorage,
        settingsStorage: settingsStorage,
        lockService: lockService,
        splashDuration: const Duration(milliseconds: 50),
      ),
    );
    await tester.pump();
    expect(find.text(AppStrings.appTagline), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.emptyNotesMessage), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.newNoteTooltip));
    await tester.pumpAndSettle();

    // Floating voice mic button is present
    expect(find.byTooltip(AppStrings.voiceInputLabel), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.noteTitleHint),
      'یادداشت بلوکی',
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.paragraphHint),
      'پاراگراف اول',
    );

    // Add a checklist block and toggle it
    await tester.tap(find.text(AppStrings.blockChecklist));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.checklistHint),
      'انجام کار',
    );
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(AppStrings.saveTooltip));
    await tester.pumpAndSettle();

    expect(find.text('یادداشت بلوکی'), findsOneWidget);
    final saved = await noteStorage.loadNotes();
    expect(saved, hasLength(1));
    expect(saved.first.checklistStats.done, 1);
    expect(saved.first.checklistStats.total, 1);
  });

  testWidgets('Search filters block notes and delete from card can be undone', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final noteStorage = NoteStorage(prefs);
    final settingsStorage = SettingsStorage(prefs);
    final lockService = AppLockService(prefs);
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
        lockService: lockService,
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
