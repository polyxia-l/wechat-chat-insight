import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:echotrace/models/message.dart';
import 'package:echotrace/services/group_year.dart';
import 'package:echotrace/services/database_service.dart';
import 'package:echotrace/services/logger_service.dart';
import 'package:echotrace/pages/group_year_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const room = 'fixture-a@chatroom', other = 'fixture-b@chatroom';
final start = DateTime(2024).millisecondsSinceEpoch ~/ 1000;
final end = DateTime(2025).millisecondsSinceEpoch ~/ 1000;
Message row(
  int id, {
  int? time,
  String sender = 'a',
  int type = 1,
  String text = '篮球 比赛',
}) => Message.fromMap({
  'server_id': id,
  'local_id': id + 1,
  'create_time': time ?? start,
  'local_type': type,
  'sender_username': sender,
  'message_content': text,
});
GroupYear only(YearModule m) => GroupYear(room, 2024, {m});
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  logger.enableIsolateMode();
  test('total: boundaries, duplicates, unknown types, leap year averages', () {
    final r = only(YearModule.total);
    r.add(room, '0', row(1, time: start - 1));
    r.add(room, '0', row(2));
    r.add(room, '1', row(2));
    r.add(room, '0', row(3, time: end - 1, type: 777));
    r.add(room, '0', row(4, time: end));
    r.add(room, '0', row(5, type: 10000));
    expect(r.result()['total'], {
      'count': 2,
      'active': 2,
      'daily': 2 / 366,
      'monthly': 2 / 12,
      'types': {'1': 1, '777': 1},
    });
    expect(r.duplicates, 1);
    expect(r.notifications, 1);
  });
  test('trend: zero fill and hourly buckets', () {
    final r = only(YearModule.trend);
    r.add(room, '0', row(1, time: start + 3600));
    expect(r.buckets[Bucket.month], [1, ...List.filled(11, 0)]);
    expect(r.buckets[Bucket.hour]![1], 1);
    expect(r.buckets[Bucket.day]!.length, 366);
    expect(r.buckets[Bucket.week]!.length, 53);
    expect(r.result().containsKey('ranking'), false);
  });
  test('ranking: stable ties, share, missing ids and system events', () {
    final r = GroupYear(room, 2024, {YearModule.ranking}, top: 1);
    r.add(room, '0', row(1, sender: 'b'));
    r.add(room, '0', row(2));
    r.add(room, '0', row(3, sender: ''));
    r.add(room, '0', row(4, type: 10002));
    expect(r.result()['ranking'], {
      'top': 1,
      'others': 1,
      'items': [
        {'id': 'a', 'count': 1, 'share': 1 / 3},
      ],
    });
    expect(r.unknown, 1);
  });
  test('calendar: empty and room mismatch, Monday index', () {
    final r = only(YearModule.calendar);
    r.add(other, '0', row(1));
    expect(r.total, 0);
    expect(r.buckets[Bucket.day], List.filled(366, 0));
    r.add(room, '0', row(1));
    expect(r.buckets[Bucket.weekday]!.first, 1);
    expect(jsonEncode(r.result()), isNotEmpty);
  });
  test(
    'keywords: bundled dictionary, frequency, noise and exclusions',
    () async {
      final dict = await rootBundle.loadString('assets/segmentation/dict.txt');
      final r = GroupYear(
        room,
        2024,
        {YearModule.keywords},
        dictionary: dict
            .split('\n')
            .map((line) => line.split(' ').first)
            .toSet(),
        excluded: {'比赛'},
      );
      r.add(
        room,
        '0',
        row(1, text: '篮球 比赛 篮球 我们 https://example.org/test [微笑] 😀'),
      );
      r.add(room, '0', row(2, type: 10000, text: '篮球'));
      expect(r.words, {'篮球': 2});
      expect((r.result()['keywords'] as Map)['items'], [
        {'word': '篮球', 'count': 2, 'weight': 1.0},
      ]);
    },
  );
  test(
    'SQLite: two rooms, duplicate shards, original scoped heatmap regression',
    () async {
      final folder = await Directory.systemTemp.createTemp('group-year-');
      final service = DatabaseService();
      await service.initialize();
      addTearDown(() async {
        await service.close();
        await folder.delete(recursive: true);
      });
      final path = '${folder.path}/session.db';
      final session = await databaseFactoryFfi.openDatabase(path);
      await session.execute(
        'CREATE TABLE SessionTable(username TEXT, sort_timestamp INTEGER)',
      );
      await session.close();
      for (final index in [0, 1]) {
        final db = await databaseFactoryFfi.openDatabase(
          '${folder.path}/message_$index.db',
        );
        await db.execute('CREATE TABLE Name2Id(user_name TEXT)');
        await db.insert('Name2Id', {'user_name': 'alpha'});
        for (final name in [room, other]) {
          final table = 'Msg_${md5.convert(utf8.encode(name))}';
          await db.execute(
            'CREATE TABLE $table(local_id INTEGER,server_id INTEGER,create_time INTEGER,real_sender_id INTEGER,local_type INTEGER,message_content TEXT)',
          );
          for (int i = 0; i < (name == room ? 1 : 3); i++) {
            await db.insert(table, {
              'local_id': i + 1,
              'server_id': i + 1,
              'create_time': start + 1,
              'real_sender_id': 1,
              'local_type': 1,
              'message_content': '测试',
            });
          }
        }
        await db.close();
      }
      await service.connectDecryptedDatabase(path);
      for (final name in [room, other]) {
        final report = GroupYear(name, 2024, YearModule.values.toSet());
        await for (final item in service.annualRows(name, 2024)) {
          report.add(name, item.shard, item.message);
        }
        final count = name == room ? 1 : 3;
        expect(report.total, count);
        expect(report.members['alpha'], count);
        final heat = await service.getActivityHeatmapData(
          year: 2024,
          sessionIds: [name],
        );
        expect(
          heat.values.expand((e) => e.values).reduce((a, b) => a + b),
          2 * count,
        );
      }
    },
  );
  testWidgets('five toggles and disconnected backup state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GroupYearPage(database: DatabaseService())),
      ),
    );
    expect(find.byType(Checkbox), findsNWidgets(5));
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('消息类型分布'), findsNothing);
    await tester.tap(find.text('加载群聊'));
    await tester.pumpAndSettle();
    expect(find.textContaining('请在设置'), findsOneWidget);
  });
}
