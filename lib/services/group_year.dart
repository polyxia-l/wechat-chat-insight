import 'dart:math';
import '../models/message.dart';
import 'word_cloud_service.dart';

enum YearModule { total, trend, ranking, calendar, keywords }

enum Bucket { month, week, day, hour, weekday }

class GroupYear {
  final String room;
  final int year;
  final Set<YearModule> modules;
  final int top;
  final Set<String> excluded;
  Set<String> dictionary;
  final Map<int, int> types = {};
  final Map<String, int> members = {}, words = {};
  final Map<Bucket, List<int>> buckets = {};
  final Set<int> _servers = {};
  final Set<(String, int)> _locals = {};
  int duplicates = 0, notifications = 0, unknown = 0, total = 0;
  final DateTime first, last;
  int get months =>
      (last.year - first.year) * 12 + last.month - first.month + 1;
  int get days => last.difference(first).inDays + 1;
  static DateTime civil(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  void finishScan() {
    _servers.clear();
    _locals.clear();
    dictionary = const {};
  }

  GroupYear(
    this.room,
    this.year,
    Set<YearModule> selected, {
    DateTime? start,
    DateTime? end,
    this.top = 10,
    this.dictionary = const {},
    Set<String> excluded = const {},
  }) : first = civil(start ?? DateTime(year)),
       last = civil(end ?? DateTime(year, 12, 31)),
       modules = Set.unmodifiable(selected),
       excluded = excluded.map((s) => s.trim().toLowerCase()).toSet() {
    if (days < 1) throw const FormatException("结束日不能早于开始日");
    if (!room.endsWith('@chatroom') || top < 1 || modules.isEmpty) {
      throw ArgumentError('请选择群聊、模块和有效的排名数量');
    }
    buckets[Bucket.month] = List.filled(months, 0);
    buckets[Bucket.day] = List.filled(days, 0);
    buckets[Bucket.hour] = List.filled(24, 0);
    buckets[Bucket.weekday] = List.filled(7, 0);
    buckets[Bucket.week] = List.filled((days + first.weekday - 2) ~/ 7 + 1, 0);
  }

  void add(String sourceRoom, String shard, Message m) {
    if (sourceRoom != room) return;
    final date = m.createTimeDt;
    final day = civil(date).difference(first).inDays;
    if (day < 0 || day >= days) return;
    if (m.serverId != 0
        ? !_servers.add(m.serverId)
        : m.localId != 0 && !_locals.add((shard, m.localId))) {
      duplicates++;
      return;
    }
    if ({10000, 10002}.contains(m.localType)) {
      notifications++;
      return;
    }
    total++;
    types.update(m.localType, (n) => n + 1, ifAbsent: () => 1);
    buckets[Bucket.day]![day]++;
    buckets[Bucket.month]![12 * (date.year - first.year) +
        date.month -
        first.month]++;
    buckets[Bucket.week]![(day + first.weekday - 1) ~/ 7]++;
    buckets[Bucket.weekday]![date.weekday - 1]++;
    buckets[Bucket.hour]![date.hour]++;
    final sender = m.senderUsername?.trim() ?? '';
    if (sender.isEmpty || sender == room) {
      unknown++;
    } else {
      members.update(sender, (n) => n + 1, ifAbsent: () => 1);
    }
    if (modules.contains(YearModule.keywords) &&
        (m.isTextMessage || m.localType == 244813135921)) {
      for (final word in tokenize(m.displayContent)) {
        words.update(word, (n) => n + 1, ifAbsent: () => 1);
      }
    }
  }

  static final noise = RegExp(
    r'(?:https?://|www\.)\S+|[\w.-]+\.[a-z]{2,}(?:/\S*)?|\[[^\]]*\]|<[^>]*>|@\S+',
    caseSensitive: false,
  );
  static final chunks = RegExp(r'[\u3400-\u9fff]+|[a-z][a-z0-9]+');
  Iterable<String> tokenize(String text) sync* {
    for (final match in chunks.allMatches(
      text.toLowerCase().replaceAll(noise, ' '),
    )) {
      final part = match[0]!;
      if (part.codeUnitAt(0) < 128) {
        if (!excluded.contains(part)) yield part;
        continue;
      }
      int start = 0;
      while (start < part.length) {
        int end = min(part.length, start + 12);
        while (end > start + 1 &&
            !dictionary.contains(part.substring(start, end))) {
          end--;
        }
        final word = part.substring(start, end);
        start = end;
        if (word.length > 1 &&
            !excluded.contains(word) &&
            !WordCloudService.chineseStopwords.contains(word)) {
          yield word;
        }
      }
    }
  }

  List<MapEntry<String, int>> ordered(Map<String, int> values, int limit) {
    final list = values.entries.toList()
      ..sort(
        (a, b) => b.value == a.value
            ? a.key.compareTo(b.key)
            : b.value.compareTo(a.value),
      );
    return list.take(limit).toList();
  }

  Map<String, Object> result({
    Bucket trend = Bucket.month,
    Bucket heat = Bucket.day,
    int wordLimit = 30,
    int? takeMembers,
    Set<YearModule>? enabled,
  }) {
    if (members.values.fold(unknown, (a, b) => a + b) != total ||
        buckets.values.any((v) => v.reduce((a, b) => a + b) != total)) {
      throw StateError('消息数量核对失败');
    }
    final modules = enabled ?? this.modules;
    final top = takeMembers ?? this.top;
    final leaders = ordered(members, top);
    final tokens = ordered(words, wordLimit);
    return {
      'room': room,
      'year': year,
      'timezone': 'local',
      'duplicates': duplicates,
      'notifications': notifications,
      'count': total,
      'unknown': unknown,
      if (modules.contains(YearModule.total))
        'total': {
          'count': total,
          'daily': total / days,
          'monthly': total / months,
          'active': buckets[Bucket.day]!.where((n) => n > 0).length,
          'types': types.map((k, v) => MapEntry('$k', v)),
        },
      if (modules.contains(YearModule.trend))
        'trend': {'unit': trend.name, 'values': buckets[trend]!},
      if (modules.contains(YearModule.calendar))
        'calendar': {'unit': heat.name, 'values': buckets[heat]!},
      if (modules.contains(YearModule.ranking))
        'ranking': {
          'top': top,
          'others':
              total - unknown - leaders.fold<int>(0, (n, e) => n + e.value),
          'items': [
            for (final e in leaders)
              {'id': e.key, 'count': e.value, 'share': e.value / total},
          ],
        },
      if (modules.contains(YearModule.keywords))
        'keywords': {
          'limit': wordLimit,
          'items': [
            for (final e in tokens)
              {
                'word': e.key,
                'count': e.value,
                'weight': e.value / tokens.first.value,
              },
          ],
        },
    };
  }
}
