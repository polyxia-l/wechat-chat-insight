import 'package:echotrace/pages/group_year_page.dart';
import 'package:echotrace/services/database_service.dart';
import 'package:echotrace/services/group_year.dart';
import 'package:echotrace/services/report_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('drag, edit, save, reopen default and reset', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(1080, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> open() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GroupYearPage(database: DatabaseService())),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await open();
    final handles = find.byIcon(Icons.drag_indicator);
    expect(handles, findsNWidgets(5));
    final gesture = await tester.startGesture(tester.getCenter(handles.first));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 90));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();
    await tap(find.byType(Checkbox).last);
    expect(handles, findsNWidgets(4));
    await tester.enterText(find.byType(TextField).first, '读书会手记');
    expect(find.text('Dustoria Starry｜忆尘星空主题'), findsOneWidget);
    await tap(find.text('经典'));
    await tap(find.text('居中').last);
    await tap(find.text('保存方案'));
    await tester.enterText(find.byType(TextFormField), '自定义');
    await tap(find.text('保存'));
    final store = await ReportPresets.load();
    final saved = store.plans['自定义']!;
    expect(saved.order.first, YearModule.trend);
    expect(saved.order, isNot(contains(YearModule.keywords)));
    expect(saved.title, '读书会手记');
    expect(saved.theme, ReportTheme.starry);
    expect(saved.cover, CoverStyle.centered);
    await store.setDefault('自定义');
    await tester.pumpWidget(const SizedBox());
    await open();
    expect(handles, findsNWidgets(4));
    expect(find.text('读书会手记'), findsWidgets);
    await tap(find.text('恢复默认'));
    expect(handles, findsNWidgets(5));
    for (int i = 0; i < 5; i++) {
      // Disabled chapters move to the bottom after each tap.
      await tap(find.byType(Checkbox).first);
    }
    expect(find.text('请至少启用一个模块'), findsOneWidget);
    expect(handles, findsNothing);
  });
}
