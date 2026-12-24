import 'dart:io';
import 'package:echotrace/pages/report_library.dart';
import 'package:echotrace/services/group_html.dart';
import 'package:echotrace/services/group_year.dart';
import 'package:echotrace/services/report_config.dart';
import 'package:echotrace/services/report_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ReportHistory history;
  late ReportRecord item;
  late Directory temp;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    history = await ReportHistory.load();
    temp = await Directory.systemTemp.createTemp('history-test-');
    final config = ReportConfig(
      title: '跨年 <&> 读书会',
      modules: [YearModule.keywords, YearModule.trend],
      excluded: ['测试'],
      trend: Bucket.day,
      theme: ReportTheme.starry,
    );
    final data = GroupYear(
      'demo@chatroom',
      2025,
      config.order.toSet(),
      start: DateTime(2025, 12, 31),
      end: DateTime(2026, 1, 1),
    );
    final doc = GroupHtml.document(config, data, '模拟群', {});
    final html = await GroupHtml.build(doc);
    final path = '${temp.path}/自定义 输出.html';
    await GroupHtml.save(path, html);
    item = ReportRecord(
      path: path,
      title: config.title,
      group: '模拟群',
      created: doc['generated_at'],
      start: dateKey(data.first),
      end: dateKey(data.last),
      sourceKey: reportHash('source'),
      roomKey: reportHash('demo@chatroom'),
      digest: reportHash(html),
      config: config,
    );
    await history.put(item);
  });
  tearDown(() async {
    await temp.delete(recursive: true);
  });
  test(
    'round trip metadata, restore ordered configuration and reject wrong backup',
    () async {
      await history.put(item);
      final saved = (await ReportHistory.load()).entries.single;
      expect(saved.resolve('source', ['demo@chatroom']), 'demo@chatroom');
      expect(() => saved.resolve('other', ['demo@chatroom']), throwsStateError);
      expect(saved.config.toJson(), item.config.toJson());
      final doc = await readSnapshot(saved.path, digest: saved.digest);
      expect(doc['title'], item.title);
      expect(doc['range'], {'start': saved.start, 'end': saved.end});
      expect(doc['sections'].map((s) => s['id']), ['keywords', 'trend']);
      expect(doc['sections'][0]['config'].containsKey('excluded'), false);
      await history.forget(item);
      expect((await ReportHistory.load()).entries, isEmpty);
      expect(await File(saved.path).exists(), true);
    },
  );
  test('detect tampered, truncated and missing files', () async {
    await File(item.path).writeAsString('x');
    await expectLater(
      readSnapshot(item.path, digest: item.digest),
      throwsStateError,
    );
    await expectLater(readSnapshot(item.path), throwsFormatException);
    await expectLater(readSnapshot('${item.path}.missing'), throwsStateError);
    expect(
      reportError(const FileSystemException('', '', OSError('', 112))),
      contains('空间'),
    );
    expect(
      reportError(const FileSystemException('', '', OSError('', 32))),
      contains('使用'),
    );
  });
  testWidgets('history metadata and index-only deletion', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ReportLibrary(history: history)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(item.title), findsOneWidget);
    await tester.tap(find.byTooltip('报告操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('移除记录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('移除记录').last);
    await tester.pumpAndSettle();
    expect(history.entries, isEmpty);
    expect(File(item.path).existsSync(), true);
  });
}
