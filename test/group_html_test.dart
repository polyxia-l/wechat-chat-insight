import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:echotrace/services/group_html.dart';
import 'package:echotrace/services/report_config.dart';
import 'package:echotrace/services/group_year.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const room = 'fixture@chatroom';
  test(
    'empty leap interval, ordered schema, escaped title and exclusive export',
    () async {
      final year = GroupYear(
        room,
        2024,
        YearModule.values.toSet(),
        start: DateTime(2024, 2),
        end: DateTime(2024, 2, 29),
      );
      expect(year.days, 29);
      expect(year.months, 1);
      final config = ReportConfig(
        title: '中文 " </script><b>&',
        modules: [YearModule.keywords, YearModule.calendar],
        heat: Bucket.weekday,
        theme: ReportTheme.starry,
        cover: CoverStyle.stripe,
        excluded: ['private'],
      );
      final d = GroupHtml.document(config, year, '群聊', {});
      expect(d['year'], isNull);
      expect(d['range']['end'], '2024-02-29');
      expect(d['sections'].map((e) => e['id']), ['keywords', 'calendar']);
      expect(d['sections'][1]['data']['series']['day'], List.filled(29, 0));
      expect(d['theme'], 'starry');
      expect(d['cover'], 'stripe');
      for (final theme in ['light', 'dark', 'ocean']) {
        final snapshot = {...d, 'theme': theme};
        final rebuilt = await GroupHtml.build(snapshot);
        final json = rebuilt.split('id="report">').last.split('</script>').first;
        expect(jsonDecode(json), d);
        expect(snapshot['theme'], theme);
      }
      final html = await GroupHtml.build(d);
      final payload = html.split('id="report">').last.split('</script>').first;
      expect(jsonDecode(payload)['title'], config.title);
      expect(payload, isNot(contains('private')));
      expect(html, isNot(contains('虚构数据示例')));
      expect(html, isNot(contains('__REPORT_DATA__')));
      final folder = await Directory.systemTemp.createTemp('html-fixture-');
      addTearDown(() => folder.delete(recursive: true));
      final path = '${folder.path}/out.html';
      await GroupHtml.save(path, html);
      await expectLater(
        GroupHtml.save(path, 'no'),
        throwsA(isA<FileSystemException>()),
      );
      expect(await File(path).readAsString(), html);
      await GroupHtml.save(path, 'updated', overwrite: true);
      expect(await File(path).readAsString(), 'updated');
    },
  );
  test(
    'SQLite inclusive range, Monday, projection and source invalidation',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('offline-fixture-');
      final path = '${dir.path}/session.db';
      final session = await databaseFactoryFfi.openDatabase(path);
      await session.execute('CREATE TABLE SessionTable(username TEXT)');
      await session.close();
      final db = await databaseFactoryFfi.openDatabase(
        '${dir.path}/message_0.db',
      );
      addTearDown(() async {
        await db.close();
        await dir.delete(recursive: true);
      });
      final table = 'Msg_${md5.convert(utf8.encode(room))}';
      await db.execute('CREATE TABLE Name2Id(user_name TEXT)');
      for (final u in ['first', 'second']) {
        await db.insert('Name2Id', {'user_name': u});
      }
      await db.execute(
        'CREATE TABLE $table(local_id INTEGER, server_id INTEGER, create_time INTEGER,real_sender_id INTEGER,local_type INTEGER,message_content TEXT)',
      );
      final start = DateTime(2023, 12, 31), end = DateTime(2024, 1, 1);
      int id = 0;
      Future<int> insert(DateTime date) => db.insert(table, {
        'local_id': ++id,
        'server_id': id,
        'create_time': date.millisecondsSinceEpoch ~/ 1000,
        'real_sender_id': id % 2 + 1,
        'local_type': 1,
        'message_content': '篮球 比赛',
      });
      for (final date in [
        start.subtract(const Duration(seconds: 1)),
        start,
        end,
        DateTime(2024, 1, 1, 23, 59, 59),
        DateTime(2024, 1, 2),
      ]) {
        await insert(date);
      }
      final cache = GroupReportCache();
      Future<GroupYear> read(ReportConfig c) =>
          cache.load(path, room, start, end, c);
      final c = ReportConfig();
      final d = await read(c);
      expect(d.total, 3);
      expect(d.buckets[Bucket.week], [1, 2]);
      expect(d.buckets[Bucket.month], [1, 2]);
      expect(d.buckets[Bucket.day], [1, 2]);
      expect((d.result()['total'] as Map)['monthly'], 1.5);
      final original = await GroupHtml.build(
        GroupHtml.document(c, d, '群聊', {}),
      );
      final change = ReportConfig(
        modules: YearModule.values.reversed,
        theme: ReportTheme.starry,
        title: '新标题',
        trend: Bucket.hour,
        top: 1,
        excluded: ['篮球'],
      );
      final next = await read(change);
      final out = GroupHtml.document(change, next, '群聊', {});
      expect(cache.scans, 1);
      expect(next.words.containsKey('篮球'), isFalse);
      expect(out['sections'][2]['data']['items'].length, 1);
      expect(out['sections'][3]['data']['unit'], 'hour');
      expect(jsonEncode(out), isNot(contains('"id":"first"')));
      expect(await GroupHtml.build(out), isNot(original));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await insert(end);
      expect((await read(c)).total, 4);
      expect(cache.scans, 2);
    },
  );
}
