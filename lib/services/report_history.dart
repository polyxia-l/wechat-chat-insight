import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'report_config.dart';
import 'group_year.dart';

String reportHash(String text) => sha256.convert(utf8.encode(text)).toString();

/// Local metadata only. The raw database path and room ID are never persisted.
class ReportRecord {
  final String path,
      title,
      group,
      created,
      start,
      end,
      sourceKey,
      roomKey,
      digest;
  final ReportConfig config;
  ReportRecord({
    required this.path,
    required this.title,
    required this.group,
    required this.created,
    required this.start,
    required this.end,
    required this.sourceKey,
    required this.roomKey,
    required this.digest,
    required this.config,
  });
  factory ReportRecord.fromJson(Map j) => ReportRecord(
    path: j['path'],
    title: j['title'],
    group: j['group'],
    created: j['created'],
    start: j['start'],
    end: j['end'],
    sourceKey: j['source'],
    roomKey: j['room'],
    digest: j['digest'],
    config: ReportConfig.fromJson(j['config']),
  );
  Map toJson() => {
    'path': path,
    'title': title,
    'group': group,
    'created': created,
    'start': start,
    'end': end,
    'source': sourceKey,
    'room': roomKey,
    'digest': digest,
    'config': config.toJson(),
  };
  String resolve(String? source, Iterable<String> rooms) {
    if (source == null || reportHash(source) != sourceKey) {
      throw StateError('请先连接原备份并加载群聊。');
    }
    return rooms.firstWhere(
      (r) => reportHash(r) == roomKey,
      orElse: () => throw StateError('未找到原群聊，请重新加载群聊。'),
    );
  }
}

class ReportHistory {
  static const key = 'group.reports.v1';
  final SharedPreferences prefs;
  final List<ReportRecord> entries;
  ReportHistory._(this.prefs, this.entries);
  static Future<ReportHistory> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ReportHistory._(prefs, [
      for (final item in prefs.getStringList(key) ?? <String>[])
        ReportRecord.fromJson(jsonDecode(item)),
    ]);
  }

  Future<void> put(ReportRecord record) => _store([
    record,
    ...entries.where((e) => e.path.toLowerCase() != record.path.toLowerCase()),
  ]);
  Future<void> forget(ReportRecord record) =>
      _store(entries.where((e) => e != record).toList());
  Future<void> _store(List<ReportRecord> next) async {
    if (!await prefs.setStringList(
      key,
      next.map((e) => jsonEncode(e.toJson())).toList(),
    )) {
      throw StateError('无法保存本地历史记录');
    }
    entries
      ..clear()
      ..addAll(next);
  }
}

/// Read only the report payload. Never load scripts from an imported document.
Future<Map<String, dynamic>> readSnapshot(String path, {String? digest}) async {
  final f = File(path);
  if (!await f.exists()) throw StateError('文件不存在或已移动，请重新选择文件或重新生成。');
  if (await f.length() > 64 * 1024 * 1024) {
    throw StateError('报告超过 64 MB，请缩短统计区间。');
  }
  final text = await f.readAsString();
  if (digest != null && digest != reportHash(text)) {
    throw StateError('报告已被修改或损坏，请重新生成。');
  }
  const marker = '<script type="application/json" id="report">';
  final begin = text.indexOf(marker);
  if (begin < 0) throw const FormatException('未找到报告');
  final stop = text.indexOf('</script>', begin + marker.length);
  if (stop < 0 || !text.trimRight().endsWith('</html>')) {
    throw const FormatException('报告不完整');
  }
  final doc = jsonDecode(text.substring(begin + marker.length, stop));
  if (doc is! Map<String, dynamic> ||
      doc['schema_version'] != '1.0' ||
      doc['sections'] is! List ||
      doc['sections'].isEmpty ||
      doc['sections'].length > 5) {
    throw const FormatException('不支持的报告');
  }
  final range = doc['range'];
  if (doc['title'] is! String ||
      doc['group'] is! String ||
      (doc['year'] is! int &&
          (range is! Map ||
              DateTime.tryParse(range['start'].toString()) == null ||
              DateTime.tryParse(range['end'].toString()) == null))) {
    throw const FormatException('报告信息不完整');
  }
  final ids = <String>{};
  for (final s in doc['sections']) {
    if (s is! Map ||
        s['data'] is! Map ||
        s['config'] is! Map ||
        !YearModule.values.any((m) => m.name == s['id']) ||
        !ids.add(s['id'])) {
      throw const FormatException('报告章节损坏');
    }
    final data = s['data'];
    if (data.isNotEmpty) {
      final ok = switch (s['id']) {
        'trend' || 'calendar' =>
          data['unit'] is String &&
              data['values'] is List &&
              data['values'].every((v) => v == null || v is num),
        'total' => data['count'] is num,
        'ranking' || 'keywords' =>
          data['items'] is List &&
              data['items'].every((row) => row is Map && row['count'] is num),
        _ => false,
      };
      if (!ok) throw const FormatException('统计数据不完整');
    }
    if (data['unit'] != null &&
        !Bucket.values.any((b) => b.name == data['unit'])) {
      throw const FormatException('时间维度损坏');
    }
  }
  return doc;
}

String reportError(Object e) {
  if (e is StateError) return e.message;
  if (e is FormatException) return '文件损坏或格式不受支持，请使用忆尘 Dustoria 或原 EchoTrace 独立 HTML 报告。';
  if (e is FileSystemException) {
    return switch (e.osError?.errorCode) {
      2 || 3 => '路径不存在，请选择其他保存目录。',
      5 => '没有写入权限，请选择其他目录。',
      32 || 33 => '文件正在使用，请关闭占用程序或另存为。',
      80 || 183 => '文件已存在，请更换名称或确认覆盖。',
      112 || 39 => '磁盘空间不足，请更换保存目录。',
      _ => '文件读写失败，请检查路径、权限、占用和磁盘空间。',
    };
  }
  return '导出中断，请检查浏览器、可用空间和文件权限后重试。';
}
