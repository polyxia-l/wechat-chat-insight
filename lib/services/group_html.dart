import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'database_service.dart';
import 'group_year.dart';
import 'logger_service.dart';
import 'report_config.dart';
import 'report_file.dart';

String dateKey(DateTime d) => d.toIso8601String().substring(0, 10);

Future<GroupYear> _scan(
  String path,
  String room,
  DateTime start,
  DateTime end,
  String? dictionary,
) => Isolate.run(() async {
  logger.enableIsolateMode();
  final db = DatabaseService();
  await db.initialize(factory: databaseFactoryFfi);
  try {
    await db.connectDecryptedDatabase(path);
    final result = GroupYear(
      room,
      start.year,
      {
        for (final m in YearModule.values)
          if (m != YearModule.keywords || dictionary != null) m,
      },
      start: start,
      end: end,
      dictionary: dictionary == null
          ? const {}
          : const LineSplitter()
                .convert(dictionary)
                .map((s) => s.split(' ').first)
                .toSet(),
    );
    await for (final row in db.annualRows(
      room,
      start.year,
      start: start,
      end: end,
    )) {
      result.add(room, row.shard, row.message);
    }
    result.finishScan();
    return result;
  } finally {
    await db.close();
  }
});

/// Only aggregate counts survive a scan. Scope the last result to this editor.
class GroupReportCache {
  String? _key;
  GroupYear? _last;
  Map<String, int> _frequencies = {};
  String? _filter;
  int scans = 0;
  Future<String> _signature(
    String path,
    String room,
    DateTime start,
    DateTime end,
  ) async {
    final parts = <String>[];
    await for (final file in File(path).parent.list(followLinks: false)) {
      if (file is File &&
          RegExp(r'\.db(-wal)?$', caseSensitive: false).hasMatch(file.path)) {
        final s = await file.stat();
        parts.add(
          '${file.path}:${s.size}:${s.modified.microsecondsSinceEpoch}',
        );
      }
    }
    return jsonEncode([
      'm2-range-1',
      path,
      room,
      dateKey(start),
      dateKey(end),
      DateTime.now().timeZoneOffset.inMinutes,
      parts..sort(),
    ]);
  }

  Future<GroupYear> load(
    String path,
    String room,
    DateTime start,
    DateTime end,
    ReportConfig config, {
    bool refresh = false,
  }) async {
    final key = await _signature(path, room, start, end);
    final words = config.order.contains(YearModule.keywords);
    if (refresh ||
        key != _key ||
        _last == null ||
        (words && !_last!.modules.contains(YearModule.keywords))) {
      final dict = words
          ? await rootBundle.loadString('assets/segmentation/dict.txt')
          : null;
      final scanned = await _scan(path, room, start, end, dict);
      if (key != await _signature(path, room, start, end)) {
        throw StateError('备份正在更新，请稍后刷新统计。');
      }
      _last = scanned;
      _key = key;
      scans++;
      _frequencies = Map.of(scanned.words);
      _filter = null;
    }
    final excluded = config.exclusions.map((x) => x.toLowerCase()).toSet();
    final result = _last!;
    final filter = jsonEncode([words, excluded.toList()..sort()]);
    if (filter == _filter) return result;
    _filter = filter;
    result.words.clear();
    if (words) {
      result.words.addEntries(
        _frequencies.entries.where((e) => !excluded.contains(e.key)),
      );
    }
    return result;
  }
}

class GroupHtml {
  static String filename(String group, DateTime start, DateTime end) {
    final stem = String.fromCharCodes(
      group
          .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_')
          .trim()
          .runes
          .take(56),
    );
    return '${stem.isEmpty ? '群聊' : stem}_群聊报告_${dateKey(start)}_${dateKey(end)}.html';
  }

  static Map<String, dynamic> document(
    ReportConfig c,
    GroupYear d,
    String group,
    Map<String, String> names, {
    Map<String, String> avatars = const {},
  }) {
    final name = group.isEmpty || group.contains('@chatroom') ? '群聊' : group;
    final out = c.assemble(d, name, names);
    out['generated_at'] = DateTime.now().toIso8601String();
    if (d.first != DateTime.utc(d.year) ||
        d.last != DateTime.utc(d.year, 12, 31)) {
      out.remove('year');
      out['range'] = {'start': dateKey(d.first), 'end': dateKey(d.last)};
      if (c.title.trim().isEmpty) out['title'] = '群聊时光报告';
      if (c.subtitle.trim().isEmpty) out['subtitle'] = '这段时间，我们的群聊时光';
    }
    for (final s in out['sections']) {
      final data = s['data'] as Map;
      (s['config'] as Map).remove('excluded');
      if (s['id'] == 'ranking') {
        final items = data['items'] as List;
        data['other_members'] = d.members.length - items.length;
        final embedded = <String, int>{};
        for (final item in items) {
          final id = item.remove('id');
          final label = item['name'] as String?;
          if (label == null ||
              label.trim().isEmpty ||
              label == id ||
              label.contains('wxid_') ||
              label.contains('@chatroom')) {
            item['name'] = '匿名成员';
          } else if (!const {
            '匿名成员',
            '匿名',
            '未知身份',
            '未识别',
            '未识别成员',
          }.contains(label.trim())) {
            final uri = avatars[id];
            if (uri != null && uri.startsWith('data:image/jpeg;base64,')) {
              item['avatar'] = embedded.putIfAbsent(uri, () => embedded.length);
            }
          }
        }
        if (embedded.isNotEmpty) data['avatars'] = embedded.keys.toList();
      }
      if (s['id'] == 'trend' || s['id'] == 'calendar') {
        data['series'] = {
          for (final b in Bucket.values)
            if (b.name != data['unit'] &&
                b != (s['id'] == 'trend' ? Bucket.weekday : Bucket.hour))
              b.name: d.buckets[b]!,
        };
      }
    }
    return out;
  }

  static Future<String> build(Map<String, dynamic> document) async {
    final template = await rootBundle.loadString('assets/group_report.html');
    const token = '__REPORT_DATA__';
    if (!template.contains(token)) throw const FormatException('缺少报告模板占位符');
    final json =
        jsonEncode({
              ...document,
              'theme': ReportTheme.parse(document['theme']).name,
            })
            .replaceAll('<', r'\u003c')
            .replaceAll('>', r'\u003e')
            .replaceAll('&', r'\u0026')
            .replaceAll('\u2028', r'\u2028')
            .replaceAll('\u2029', r'\u2029');
    return template.replaceFirst(token, json);
  }

  static Future<void> save(
    String path,
    String html, {
    bool overwrite = false,
  }) async {
    if (!path.toLowerCase().endsWith('.html')) {
      throw const FormatException('请选择 HTML 文件');
    }
    final target = File(path);
    final tmp = await target.parent.createTemp('.report-');
    try {
      final next = File('${tmp.path}/report.html');
      await next.writeAsString(html, flush: true);
      await publishReport(next, path, overwrite);
    } finally {
      await tmp.delete(recursive: true);
    }
  }
}
