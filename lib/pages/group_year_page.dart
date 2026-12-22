import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../services/group_year.dart';

const labels = ['年度消息总量', '年度活跃趋势', '消息数量排行榜', '年度活跃热力图', '年度关键词'];
const units = ['月', '周', '日', '小时', '星期'];
const green = Color(0xff078956);
const icons = [
  Icons.forum_outlined,
  Icons.show_chart,
  Icons.leaderboard_outlined,
  Icons.calendar_month_outlined,
  Icons.tag,
];
const typeNames = {
  1: '文本',
  3: '图片',
  34: '语音',
  43: '视频',
  47: '表情',
  42: '名片',
  48: '位置',
  49: '分享',
  244813135921: '引用',
};

class GroupYearPage extends StatefulWidget {
  final DatabaseService database;
  const GroupYearPage({super.key, required this.database});
  @override
  State<GroupYearPage> createState() => _GroupYearPageState();
}

class _GroupYearPageState extends State<GroupYearPage> {
  final selected = YearModule.values.toSet();
  final exclusions = TextEditingController();
  final limit = TextEditingController(text: '10');
  final wordLimit = TextEditingController(text: '30');
  int year = DateTime.now().year;
  Bucket trend = Bucket.month, heat = Bucket.day;
  bool showTypes = true, busy = false;
  String? room, notice;
  Map<String, String> rooms = {}, names = {};
  GroupYear? report;
  String? source;
  static Future<Set<String>>? lexicon;
  @override
  void dispose() {
    exclusions.dispose();
    limit.dispose();
    wordLimit.dispose();
    super.dispose();
  }

  void change(VoidCallback fn) => setState(() {
    fn();
    report = null;
    notice = null;
  });
  Future<void> run(bool load) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    change(() => busy = true);
    final db = widget.database;
    try {
      if (!db.isConnected || db.mode != DatabaseMode.decrypted) {
        throw StateError('请在设置中连接微信备份数据库，再加载群聊。');
      }
      if (load) {
        final sessions = await db.getSessions();
        rooms = {
          for (final s in sessions)
            if (s.username.endsWith('@chatroom'))
              s.username: s.displayName ?? s.username,
        };
        source = db.dbPath;
        room = null;
        if (rooms.isEmpty) notice = '备份中没有群聊。';
        return;
      }
      if (room == null || db.dbPath != source) throw StateError('请重新加载并选择群聊。');
      final n = int.tryParse(limit.text) ?? 0;
      final k = int.tryParse(wordLimit.text) ?? 0;
      if (selected.contains(YearModule.ranking) && (n < 1 || n > 1000)) {
        throw StateError('成员排名请输入 1–1000。');
      }
      if (selected.contains(YearModule.keywords) && (k < 1 || k > 200)) {
        throw StateError('关键词数量请输入 1–200。');
      }
      final useWords = selected.contains(YearModule.keywords);
      final excluded = exclusions.text.split(RegExp(r'[,，、\s]+')).toSet();
      final dictionary = useWords
          ? await (lexicon ??= rootBundle
                .loadString('assets/segmentation/dict.txt')
                .then(
                  (s) => s
                      .split('\n')
                      .map((line) => line.split(' ').first)
                      .toSet(),
                ))
          : <String>{};
      final data = GroupYear(
        room!,
        year,
        selected,
        top: max(1, n),
        dictionary: dictionary,
        excluded: excluded,
      );
      await for (final row in db.annualRows(room!, year)) {
        if (!mounted) return;
        data.add(room!, row.shard, row.message);
      }
      data.result(trend: trend, heat: heat, wordLimit: max(k, 1));
      if (selected.contains(YearModule.ranking)) {
        names = await db.getDisplayNames(
          data.ordered(data.members, n).map((e) => e.key).toList(),
        );
      }
      if (db.dbPath != source) throw StateError('连接已变化，请重新加载。');
      report = data;
    } on StateError catch (e) {
      notice = e.message;
    } catch (_) {
      notice = '读取失败，请检查备份是否完整、可读，并重新加载群聊。';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget number(TextEditingController field, String label) => SizedBox(
    width: 112,
    child: TextField(
      controller: field,
      onChanged: (_) => change(() {}),
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(isDense: true, labelText: label),
    ),
  );
  Widget options(YearModule m) {
    switch (m) {
      case YearModule.total:
        return FilterChip(
          label: const Text('消息类型分布'),
          selected: showTypes,
          onSelected: (v) => change(() => showTypes = v),
        );
      case YearModule.ranking:
        return number(limit, '成员 Top N');
      case YearModule.keywords:
        return Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            number(wordLimit, '关键词数量'),
            SizedBox(
              width: 260,
              child: TextField(
                controller: exclusions,
                onChanged: (_) => change(() {}),
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: '排除词 · 逗号或空格分隔',
                ),
              ),
            ),
          ],
        );
      default:
        final isTrend = m == YearModule.trend;
        final choices = isTrend
            ? [Bucket.month, Bucket.week, Bucket.day, Bucket.hour]
            : [Bucket.day, Bucket.month, Bucket.week, Bucket.weekday];
        return Wrap(
          spacing: 6,
          children: [
            for (final b in choices)
              ChoiceChip(
                label: Text(units[b.index]),
                selected: (isTrend ? trend : heat) == b,
                onSelected: (_) => change(() {
                  if (isTrend) {
                    trend = b;
                  } else {
                    heat = b;
                  }
                }),
              ),
          ],
        );
    }
  }

  String bucketLabel(GroupYear data, Bucket b, int i) {
    if (b == Bucket.day) {
      final date = data.first.add(Duration(days: i));
      return '${date.month}/${date.day}';
    }
    if (b == Bucket.weekday) return '星期${'一二三四五六日'[i]}';
    if (b == Bucket.hour) return '$i:00';
    return b == Bucket.month ? '${i + 1}月' : '第${i + 1}周';
  }

  Widget chart(GroupYear data, Bucket b, bool calendar) {
    final values = data.buckets[b]!;
    final peak = max(1, values.reduce(max));
    if (calendar) {
      final daily = b == Bucket.day;
      if (daily) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('周一至周日 · 每列一周 · 悬停查看数量'),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                height: 102,
                child: Wrap(
                  direction: Axis.vertical,
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    for (int i = 1 - data.first.weekday; i < values.length; i++)
                      if (i < 0)
                        const SizedBox.square(dimension: 13)
                      else
                        Tooltip(
                          message:
                              '${bucketLabel(data, b, i)} · ${values[i]} 条',
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              color: values[i] == 0
                                  ? const Color(0xffeef2f0)
                                  : Color.lerp(
                                      const Color(0xffb5f6d5),
                                      green,
                                      values[i] / peak,
                                    ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 3,
            runSpacing: 3,
            children: [
              for (int i = 0; i < values.length; i++)
                Tooltip(
                  message: '${bucketLabel(data, b, i)} · ${values[i]} 条',
                  child: Container(
                    width: 65,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: values[i] == 0
                          ? const Color(0xffeef2f0)
                          : Color.lerp(
                              const Color(0xffc1f5d6),
                              green,
                              values[i] / peak,
                            ),
                    ),
                    child: Text(
                      '${bucketLabel(data, b, i)}\n${values[i]}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: values[i] / peak > .55
                            ? Colors.white
                            : Colors.black87,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Text('0 — ${values.reduce(max)} 条 · 悬停查看数量'),
        ],
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < values.length; i++)
            SizedBox(
              width: 62,
              child: Column(
                children: [
                  Text('${values[i]}'),
                  Container(
                    width: 24,
                    height: 2 + 90 * values[i] / peak,
                    color: green,
                  ),
                  Text(bucketLabel(data, b, i)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget output(GroupYear data, YearModule m) {
    switch (m) {
      case YearModule.total:
        return Wrap(
          spacing: 20,
          runSpacing: 8,
          children: [
            Text('全年 ${data.total} 条'),
            Text('日均 ${(data.total / data.days).toStringAsFixed(2)}'),
            Text('月均 ${(data.total / 12).toStringAsFixed(2)}'),
            Text(
              '活跃 ${data.buckets[Bucket.day]!.where((n) => n > 0).length} 天',
            ),
            if (showTypes)
              for (final e in data.types.entries)
                Text('${typeNames[e.key] ?? '其他类型 #${e.key}'} · ${e.value}'),
          ],
        );
      case YearModule.trend:
        return chart(data, trend, false);
      case YearModule.calendar:
        return chart(data, heat, true);
      case YearModule.ranking:
        final leaders = data.ordered(data.members, data.top);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, e) in leaders.indexed)
              Text(
                '${i + 1}.  ${names[e.key] ?? e.key}    ${e.value} 条    ${(100 * e.value / data.total).toStringAsFixed(2)}%',
              ),
            Text(
              '其他成员 ${data.total - data.unknown - leaders.fold<int>(0, (s, e) => s + e.value)} 条 · 未知身份 ${data.unknown} 条 · 已核对总量',
            ),
          ],
        );
      case YearModule.keywords:
        final words = data.ordered(data.words, int.parse(wordLimit.text));
        if (words.isEmpty) return const Text('没有符合条件的关键词');
        return Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final (i, e) in words.indexed)
              Text(
                '${i + 1}. ${e.key} ×${e.value}',
                style: TextStyle(
                  color: green,
                  fontSize: 13 + 14 * e.value / words.first.value,
                ),
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = report;
    return IgnorePointer(
      ignoring: busy,
      child: ListView(
        padding: const EdgeInsets.all(28),
        children: [
          const Text(
            '群聊年报',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text('按本机时间统计完整自然年，周一开始。系统与撤回通知单列，成员占比以全年普通消息为分母。'),
          const SizedBox(height: 20),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => run(true),
                icon: const Icon(Icons.refresh),
                label: const Text('加载群聊'),
              ),
              SizedBox(
                width: 240,
                child: DropdownButton<String>(
                  isExpanded: true,
                  hint: const Text('选择微信备份中的群聊'),
                  value: room,
                  items: [
                    for (final e in rooms.entries)
                      DropdownMenuItem(
                        value: e.key,
                        child: Text(
                          rooms.values.where((v) => v == e.value).length > 1
                              ? '${e.value} · ${e.key}'
                              : e.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => change(() => room = v),
                ),
              ),
              DropdownButton<int>(
                value: year,
                items: [
                  for (int i = DateTime.now().year; i >= 2011; i--)
                    DropdownMenuItem(value: i, child: Text('$i 年')),
                ],
                onChanged: (v) => change(() => year = v!),
              ),
              ElevatedButton.icon(
                onPressed: selected.isEmpty || room == null
                    ? null
                    : () => run(false),
                icon: const Icon(Icons.play_arrow),
                label: const Text('生成统计'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (busy) const LinearProgressIndicator(),
          if (notice != null)
            Text(notice!, style: const TextStyle(color: Colors.deepOrange)),
          if (data != null)
            Text(
              '${data.total == 0 ? '全年无普通消息' : '普通消息 ${data.total} 条'} · 通知 ${data.notifications} 条 · 已去重 ${data.duplicates} 条',
            ),
          for (final m in YearModule.values)
            Card(
              margin: const EdgeInsets.only(top: 10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 228,
                          child: Row(
                            children: [
                              Checkbox(
                                value: selected.contains(m),
                                onChanged: (v) => change(() {
                                  if (v!) {
                                    selected.add(m);
                                  } else {
                                    selected.remove(m);
                                  }
                                }),
                              ),
                              Icon(icons[m.index], color: green),
                              const SizedBox(width: 10),
                              Text(
                                labels[m.index],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (selected.contains(m)) options(m),
                      ],
                    ),
                    if (data != null && selected.contains(m)) ...[
                      const Divider(),
                      output(data, m),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
