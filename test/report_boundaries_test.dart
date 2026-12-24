import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:echotrace/services/group_html.dart';
import 'package:echotrace/services/group_year.dart';
import 'package:echotrace/services/report_config.dart';
import 'package:echotrace/services/report_export.dart';
import 'package:echotrace/models/message.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Loopback extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const room = 'stress@chatroom';
  test('100,000 synthetic messages, 1,000 senders and replay', () {
    final result = GroupYear(room, 2025, YearModule.values.toSet());
    final at = DateTime(2025, 5, 15).millisecondsSinceEpoch ~/ 1000;
    final watch = Stopwatch()..start();
    for (int i = 1; i <= 100000; i++) {
      final m = Message.fromMap({
        'server_id': i,
        'local_id': i,
        'create_time': at + i,
        'local_type': 3,
        'sender_username': 'author-${i % 1000}',
        'message_content': '',
      });
      result.add(room, 'fixture', m);
      if (i % 100 == 0) result.add(room, 'fixture', m);
    }
    final d = result.result(takeMembers: 1000);
    expect((d['total'] as Map)['count'], 100000);
    expect((d['ranking'] as Map)['items'].length, 1000);
    expect(result.duplicates, 1000);
    debugPrint('100k aggregation ms ${watch.elapsedMilliseconds}');
  });
  test(
    'offline empty, cancellation, long cross-year report, overwrite guard',
    () async {
      final dir = await Directory.systemTemp.createTemp('print-boundary-');
      addTearDown(() => dir.delete(recursive: true));
      final data = GroupYear(
        room,
        2024,
        YearModule.values.toSet(),
        start: DateTime(2024, 12, 31),
        end: DateTime(2025, 1, 1),
      );
      final config = ReportConfig(
        top: 1000,
        title: '跨年 <&> "读书会"',
        theme: ReportTheme.starry,
      );
      final layout = await rootBundle.loadString(
        'prototype/report-web/print.js',
      );
      final target = '${dir.path}/测试.pdf';
      Future<void> write(
        Map<String, dynamic> d, {
        bool stop = false,
        bool replace = false,
      }) async {
        final html = await GroupHtml.build(d);
        final job = ReportExport();
        await HttpOverrides.runWithHttpOverrides(
          () => job.save(
            html: html,
            layout: layout,
            target: target,
            overwrite: replace,
            progress: (s) {
              debugPrint(s);
              if (stop && s.contains('排版')) job.cancel();
            },
          ),
          _Loopback(),
        );
      }

      final empty = GroupHtml.document(config, data, '示例群', {});
      await write(empty);
      final bytes = await File(target).readAsBytes();
      await expectLater(write(empty), throwsStateError);
      await expectLater(
        write(empty, stop: true, replace: true),
        throwsStateError,
      );
      expect(await File(target).readAsBytes(), bytes);
      final names = <String, String>{};
      for (int i = 1; i <= 1000; i++) {
        final id = 'test$i';
        names[id] = '长昵称 · 阅读与分享 <&> $i';
        data.add(
          room,
          'fixture',
          Message.fromMap({
            'server_id': i,
            'local_id': i,
            'create_time': DateTime(2025, 1, 1).millisecondsSinceEpoch ~/ 1000,
            'local_type': 3,
            'sender_username': id,
            'message_content': '',
          }),
        );
      }
      final d = GroupHtml.document(config, data, '示例群', names);
      expect(d['sections'][2]['data']['items'].length, 1000);
      await write(d, replace: true);
      expect(await File(target).length(), greaterThan(bytes.length));
    },
    skip:
        !Platform.isWindows || Platform.environment['ECHO_BROWSER_TEST'] != '1',
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
