import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notebook_app/main.dart';
import 'package:notebook_app/models/note.dart';
import 'package:notebook_app/services/note_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('NoteStorage saves and loads notes', () async {
    final prefs = await SharedPreferences.getInstance();
    final storage = NoteStorage(prefs);
    final now = DateTime(2026, 12, 28, 12, 0);

    final note = Note(
      id: '1',
      title: 'خرید روزانه',
      content: 'نان، شیر، میوه',
      createdAt: now,
      updatedAt: now,
      isPinned: true,
      colorIndex: 2,
    );

    await storage.saveNotes([note]);
    final loaded = await storage.loadNotes();

    expect(loaded, hasLength(1));
    expect(loaded.first.id, '1');
    expect(loaded.first.title, 'خرید روزانه');
    expect(loaded.first.content, 'نان، شیر، میوه');
    expect(loaded.first.isPinned, isTrue);
    expect(loaded.first.colorIndex, 2);
  });

  testWidgets('NotebookApp shows empty state and creates a note', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final storage = NoteStorage(prefs);

    await tester.pumpWidget(NotebookApp(storage: storage));
    await tester.pumpAndSettle();

    expect(find.text('دفترچه یادداشت'), findsOneWidget);
    expect(find.text('هنوز یادداشتی ندارید'), findsOneWidget);

    await tester.tap(find.text('یادداشت جدید'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'عنوان یادداشت...'),
      'یادداشت اول',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'متن خود را اینجا بنویسید...'),
      'این یک متن آزمایشی است',
    );

    await tester.tap(find.byTooltip('ذخیره'));
    await tester.pumpAndSettle();

    expect(find.text('یادداشت اول'), findsOneWidget);
    expect(find.text('این یک متن آزمایشی است'), findsOneWidget);

    final saved = await storage.loadNotes();
    expect(saved, hasLength(1));
    expect(saved.first.title, 'یادداشت اول');
  });

  testWidgets('Search filters notes and delete can be undone', (
    WidgetTester tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final storage = NoteStorage(prefs);
    final now = DateTime.now();

    await storage.saveNotes([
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

    await tester.pumpWidget(NotebookApp(storage: storage));
    await tester.pumpAndSettle();

    expect(find.text('کارهای امروز'), findsOneWidget);
    expect(find.text('لیست کتاب'), findsOneWidget);

    // Search for "فلاتر"
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'فلاتر');
    await tester.pumpAndSettle();

    expect(find.text('کارهای امروز'), findsOneWidget);
    expect(find.text('لیست کتاب'), findsNothing);

    // Close search
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('لیست کتاب'), findsOneWidget);

    // Delete first note via popup menu and undo
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(find.text('یادداشت حذف شد'), findsOneWidget);
    expect(find.text('کارهای امروز'), findsNothing);

    await tester.tap(find.text('بازگردانی'));
    await tester.pumpAndSettle();
    expect(find.text('کارهای امروز'), findsOneWidget);
  });
}
