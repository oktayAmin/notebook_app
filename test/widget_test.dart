import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:notebook_app/core/constants/app_strings.dart';
import 'package:notebook_app/core/utils/jalali_date.dart';
import 'package:notebook_app/main.dart';
import 'package:notebook_app/models/ai_config.dart';
import 'package:notebook_app/models/app_settings.dart';
import 'package:notebook_app/models/note.dart';
import 'package:notebook_app/models/note_block.dart';
import 'package:notebook_app/services/ai_agent_service.dart';
import 'package:notebook_app/services/ai_settings_storage.dart';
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
    expect(await lock.verifySecretAnswer('تهران'), isTrue);
    expect(await lock.verifyRecoveryCode(code), isTrue);
  });

  test('BackupService serializes and restores notes and settings', () async {
    final backupService = BackupService();
    final now = DateTime(2026, 12, 28, 12, 0);
    final notes = [
      Note(
        id: '1',
        title: 'لیست خرید',
        category: 'خرید',
        createdAt: now,
        updatedAt: now,
        blocks: const [
          NoteBlock(
            id: 'b1',
            type: NoteBlockType.checklist,
            text: 'نان تازه',
            isChecked: true,
          ),
        ],
      ),
    ];
    const settings = AppSettings(fontId: 'sahel', appColorId: 'violet');

    final jsonStr = backupService.serializeBackup(
      notes: notes,
      settings: settings,
    );
    final restored = backupService.parseBackup(jsonStr);

    expect(restored.notes, hasLength(1));
    expect(restored.notes.first.category, 'خرید');
    expect(restored.settings?.fontId, 'sahel');
  });

  test('AiSettingsStorage and AiAgentService work with OpenAI, Claude, Gemini',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final aiStorage = AiSettingsStorage(prefs);

    final aiSettings = AiSettings(
      activeProvider: AiProviderType.gemini,
      configs: {
        AiProviderType.openai: const AiProviderConfig(
          type: AiProviderType.openai,
          apiKey: 'sk-test',
          model: 'gpt-4.1',
          customModels: ['my-custom-gpt'],
        ),
        AiProviderType.gemini: const AiProviderConfig(
          type: AiProviderType.gemini,
          apiKey: 'AIza-test',
        ),
      },
    );
    await aiStorage.save(aiSettings);
    final loadedAi = await aiStorage.load();
    expect(loadedAi.activeProvider, AiProviderType.gemini);
    expect(
      loadedAi.configFor(AiProviderType.openai).availableModels,
      containsAll(['gpt-4o-mini', 'gpt-4.1', 'my-custom-gpt']),
    );

    final mockClient = MockClient((request) async {
      if (request.url.host.contains('generativelanguage.googleapis.com')) {
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'بر اساس یادداشت شما، روند کارها عالی است.'},
                  ],
                },
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('Not found', 404);
    });

    final agent = AiAgentService(client: mockClient);
    final reply = await agent.askAgent(
      config: loadedAi.activeConfig,
      notes: [
        Note(
          id: '1',
          title: 'گزارش هفتگی',
          content: 'تسک اول انجام شد',
          createdAt: DateTime(2026, 12, 28),
          updatedAt: DateTime(2026, 12, 28),
        ),
      ],
      history: const [],
      question: 'روند کارها چطوره؟',
    );
    expect(reply, contains('بر اساس یادداشت شما'));
  });

  testWidgets('NotebookApp shows Dribbble home, creates block note, opens AI Agent',
      (WidgetTester tester) async {
    final prefs = await SharedPreferences.getInstance();
    final noteStorage = NoteStorage(prefs);
    final settingsStorage = SettingsStorage(prefs);
    final aiStorage = AiSettingsStorage(prefs);
    final lockService = AppLockService(prefs);

    await tester.pumpWidget(
      NotebookApp(
        storage: noteStorage,
        settingsStorage: settingsStorage,
        aiSettingsStorage: aiStorage,
        lockService: lockService,
        splashDuration: Duration.zero,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.navNotes), findsOneWidget);
    expect(find.text(AppStrings.navAiAgent), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.newNoteTooltip));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.noteTitleHint),
      'یادداشت جدید',
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.paragraphHint),
      'متن نمونه',
    );

    await tester.tap(find.byTooltip(AppStrings.saveTooltip));
    await tester.pumpAndSettle();

    expect(find.text('یادداشت جدید'), findsOneWidget);

    // Open AI Agent from bottom nav
    await tester.tap(find.text(AppStrings.navAiAgent));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.aiAgentTitle), findsOneWidget);
    expect(find.text(AppStrings.aiNoKeyWarning), findsOneWidget);

    // Open AI Settings via key button, enter API key + custom model, save, and go back
    await tester.tap(find.byIcon(Icons.key_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.apiKeyLabel),
      'sk-live-test-123',
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.addCustomModelHint),
      'gpt-custom-pro',
    );
    await tester.tap(find.text(AppStrings.addModelButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.saveButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.aiConfiguredBadge), findsOneWidget);
    expect(find.text('gpt-custom-pro'), findsWidgets);

    await tester.tap(find.byTooltip(AppStrings.backAndSaveTooltip));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.aiNoKeyWarning), findsNothing);
  });
}
