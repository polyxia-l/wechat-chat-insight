import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/group_html.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../services/group_year.dart';
import '../services/report_config.dart';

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
  final cache = GroupReportCache();
  int namesScan = -1;
  DateTimeRange? custom;
  DateTime get start => custom?.start ?? DateTime(year);
  DateTime get end => custom?.end ?? DateTime(year, 12, 31);
  final history = <String>[];
  String? lastFile;
  String get period =>
      custom == null ? '$year' : '${dateKey(start)} — ${dateKey(end)}';
  String get defaultTitle => custom == null ? '$group $year 年度群聊报告' : '群聊时光报告';
  String get defaultSub => custom == null ? '这一年，我们的群聊时光' : '这段时间，我们的群聊时光';

  Future<void> pickDates() async {
    final dates = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2011),
      cancelText: '取消',
      confirmText: '确定',
      fieldStartLabelText: '开始日期',
      fieldEndLabelText: '结束日期',
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: DateTimeRange(start: start, end: end),
      helpText: '选择统计区间（含首尾两天）',
      saveText: '确定',
    );
    if (dates != null && mounted) {
      change(() {
        year = dates.start.year;
        custom =
            dates.start == DateTime(year) &&
                dates.end == DateTime(year, 12, 31) &&
                year <= DateTime.now().year
            ? null
            : dates;
      });
    }
  }

  Future<void> openFile(String path) async {
    try {
      if (!await File(path).exists() ||
          !await launchUrl(
            Uri.file(path),
            mode: LaunchMode.externalApplication,
          )) {
        throw StateError('open');
      }
    } catch (_) {
      if (mounted) setState(() => notice = '无法打开，请检查文件是否存在及默认浏览器设置。');
    }
  }

  Future<void> exportReport({bool update = false}) async {
    if (busy || room == null) return;
    String? path = update ? lastFile : null;
    try {
      path ??= await FilePicker.platform.saveFile(
        dialogTitle: '保存离线报告',
        fileName: GroupHtml.filename(
          group.contains("@chatroom") ? "群聊" : group,
          start,
          end,
        ),
        type: FileType.custom,
        allowedExtensions: ['html'],
      );
      if (path == null || !mounted) return;
      final target = path.toLowerCase().endsWith('.html') ? path : '$path.html';
      final existing = await File(target).exists();
      if (existing) {
        if (!mounted) return;
        final yes = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('覆盖此报告？'),
            content: Text(target),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('确认覆盖'),
              ),
            ],
          ),
        );
        if (yes != true) return;
      }
      if (!mounted) return;
      await run(false, refresh: update);
      if (!mounted || document == null) return;
      setState(() {
        busy = true;
        notice = '正在写入独立 HTML…';
      });
      await GroupHtml.save(
        target,
        await GroupHtml.build(document!),
        overwrite: existing,
      );
      lastFile = target;
      history.remove(target);
      history.insert(0, target);
      if (history.length > 10) history.removeLast();
      notice = '已保存 · $target';
    } catch (_) {
      notice = '报告保存失败，请检查文件权限、文件名、可用空间或另存为。';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  final title = TextEditingController();
  final subtitle = TextEditingController();
  ReportTheme theme = ReportTheme.light;
  CoverStyle cover = CoverStyle.classic;
  ReportPresets? library;
  String? active;
  Map<String, dynamic>? document;
  bool writing = false;
  String get group => rooms[room] ?? '群聊';
  String get heading =>
      title.text.trim().isEmpty ? defaultTitle : title.text.trim();

  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final saved = await ReportPresets.load();
      if (!mounted) return;
      setState(() => library = saved);
      if (saved.primary != null && !edited) apply(saved.primary);
    } catch (_) {
      if (mounted) setState(() => notice = '无法读取本地方案，已保留原文件。');
    }
  }

  bool edited = false;
  ReportConfig snapshot() {
    return ReportConfig(
      modules: selected,
      title: title.text,
      subtitle: subtitle.text,
      theme: theme,
      cover: cover,
      showTypes: showTypes,
      trend: trend,
      heat: heat,
      top: int.tryParse(limit.text) ?? 0,
      wordLimit: int.tryParse(wordLimit.text) ?? 0,
      excluded: exclusions.text.split(RegExp(r'[,，、\s]+')),
    );
  }

  void apply(String? name) {
    final c = library?.plans[name] ?? ReportConfig();
    change(() {
      active = name;
      selected
        ..clear()
        ..addAll(c.order);
      title.text = c.title;
      subtitle.text = c.subtitle;
      cover = c.cover;
      theme = c.theme;
      trend = c.trend;
      heat = c.heat;
      showTypes = c.showTypes;
      limit.text = c.top.toString();
      wordLimit.text = c.wordLimit.toString();
      exclusions.text = c.exclusions.join('，');
    });
    edited = false;
  }

  Future<void> manage(String action) async {
    if (writing || library == null) return;
    final store = library!;
    final name = active;
    setState(() => writing = true);
    try {
      if (action == 'default') {
        library = await store.setDefault(name!);
      } else if (action == 'delete') {
        final yes = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('删除方案「$name」？'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('删除'),
              ),
            ],
          ),
        );
        if (yes != true) return;
        library = await store.remove(name!);
        active = null;
      } else {
        final copy = action == 'copy';
        final c = copy ? store.plans[name]! : snapshot();
        String? target = name;
        if (name == null || copy || action == 'new') {
          String draft = copy ? '$name 副本' : '';
          target = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(copy ? '复制方案' : '另存新方案'),
              content: TextFormField(
                initialValue: draft,
                autofocus: true,
                maxLength: 48,
                decoration: const InputDecoration(labelText: '方案名称'),
                onChanged: (v) => draft = v,
                onFieldSubmitted: (v) => Navigator.pop(ctx, v.trim()),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, draft.trim()),
                  child: const Text('保存'),
                ),
              ],
            ),
          );
          if (target == null) return;
        }
        library = await store.save(
          target!,
          c,
          replace: action == 'save' && name != null,
        );
        if (!mounted) return;
        active = target;
        if (copy) apply(target);
        edited = false;
      }
      if (mounted) setState(() => notice = '方案已更新');
    } on FormatException catch (e) {
      if (mounted) setState(() => notice = e.message);
    } catch (_) {
      if (mounted) setState(() => notice = '保存失败，请检查本地存储。');
    } finally {
      if (mounted) setState(() => writing = false);
    }
  }

  Widget toolbar() => Wrap(
    spacing: 10,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text(
        '群聊年报',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
      ),
      SizedBox(
        width: 170,
        child: DropdownButton<String>(
          isExpanded: true,
          value: active,
          hint: const Text('加载本地方案'),
          items: [
            for (final name in library?.plans.keys ?? <String>[])
              DropdownMenuItem(
                value: name,
                child: Text(
                  '${name == library?.primary ? '★ ' : ''}$name',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: apply,
        ),
      ),
      OutlinedButton.icon(
        onPressed: library == null ? null : () => manage('save'),
        icon: const Icon(Icons.save_outlined, size: 18),
        label: Text(
          active == null
              ? '保存方案'
              : edited
              ? '保存修改'
              : '保存方案',
        ),
      ),
      if (active != null)
        PopupMenuButton<String>(
          tooltip: '管理方案',
          onSelected: manage,
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'new', child: Text('另存为新方案')),
            PopupMenuItem(value: 'copy', child: Text('复制已保存方案')),
            PopupMenuItem(value: 'default', child: Text('设为默认')),
            PopupMenuItem(value: 'delete', child: Text('删除方案')),
          ],
        ),
      TextButton(onPressed: () => apply(null), child: const Text('恢复默认')),
    ],
  );

  Widget appearance() => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: title,
              onChanged: (_) => change(() {}),
              decoration: InputDecoration(
                labelText: '报告标题',
                hintText: defaultTitle,
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: subtitle,
              onChanged: (_) => change(() {}),
              decoration: InputDecoration(
                labelText: '副标题',
                hintText: defaultSub,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
      Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('封面'),
          DropdownButton<CoverStyle>(
            value: cover,
            items: [
              for (final c in CoverStyle.values)
                DropdownMenuItem(
                  value: c,
                  child: Text(['经典', '居中', '色带'][c.index]),
                ),
            ],
            onChanged: (v) => change(() => cover = v!),
          ),
          const Text('主题'),
          for (final t in ReportTheme.values)
            ChoiceChip(
              label: Text(['浅色', '深色', '海蓝'][t.index]),
              selected: t == theme,
              onSelected: (_) => change(() => theme = t),
            ),
        ],
      ),
    ],
  );

  Widget preview() {
    final items = selected.toList();
    final color = [
      const Color(0xffe0f6ec),
      const Color(0xff20283a),
      const Color(0xff075884),
    ][theme.index];
    final ink = theme == ReportTheme.light
        ? const Color(0xff11573d)
        : Colors.white;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '报告结构预览',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            border: cover == CoverStyle.stripe
                ? const Border(
                    left: BorderSide(width: 9, color: Color(0xff29bf99)),
                  )
                : null,
          ),
          child: DefaultTextStyle(
            style: TextStyle(color: ink, fontSize: 13),
            textAlign: cover == CoverStyle.centered
                ? TextAlign.center
                : TextAlign.start,
            child: Column(
              crossAxisAlignment: cover == CoverStyle.centered
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text('封面   /   $group · $period'),
                const SizedBox(height: 12),
                Text(
                  heading,
                  style: TextStyle(
                    color: ink,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle.text.trim().isEmpty
                      ? defaultSub
                      : subtitle.text.trim(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          items.isEmpty ? '请至少启用一个模块' : '拖动右侧手柄调整章节顺序',
          style: TextStyle(
            color: items.isEmpty ? Colors.deepOrange : Colors.black54,
          ),
        ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: items.length,
          onReorderItem: (from, to) => change(() {
            items.insert(to, items.removeAt(from));
            selected
              ..clear()
              ..addAll(items);
          }),
          itemBuilder: (_, i) => Material(
            key: ValueKey(items[i]),
            color: Colors.white,
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: Text(
                '${i + 1}',
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              title: Text(labels[items[i].index]),
              trailing: ReorderableDragStartListener(
                index: i,
                child: const MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Icon(Icons.drag_indicator),
                ),
              ),
            ),
          ),
        ),
        const Divider(),
        const Text('结尾页'),
      ],
    );
  }

  @override
  void dispose() {
    title.dispose();
    subtitle.dispose();
    exclusions.dispose();
    limit.dispose();
    wordLimit.dispose();
    super.dispose();
  }

  void change(VoidCallback fn) => setState(() {
    fn();
    edited = true;
    document = null;
    report = null;
    notice = null;
  });
  Future<void> run(bool load, {bool refresh = false}) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      document = null;
      report = null;
      notice = load ? '正在加载群聊…' : '正在核对备份并汇总消息…';
    });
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
        notice = rooms.isEmpty ? '备份中没有群聊。' : null;
        return;
      }
      if (room == null || db.dbPath != source) throw StateError('请重新加载并选择群聊。');
      final config = snapshot();
      final data = await cache.load(
        source!,
        room!,
        start,
        end,
        config,
        refresh: refresh,
      );
      if (!mounted) return;
      if (namesScan != cache.scans) {
        names = {};
        namesScan = cache.scans;
      }
      if (selected.contains(YearModule.ranking)) {
        final missing = data
            .ordered(data.members, config.top)
            .map((e) => e.key)
            .where((id) => !names.containsKey(id))
            .toList();
        if (missing.isNotEmpty) {
          final resolved = await db.getDisplayNames(missing);
          for (final id in missing) {
            names[id] = resolved[id] ?? id;
          }
        }
      }
      if (db.dbPath != source) throw StateError('连接已变化，请重新加载。');
      document = GroupHtml.document(config, data, group, names);
      report = data;
      notice = null;
    } on FormatException catch (e) {
      notice = e.message;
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
              width: 205,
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
      return dateKey(date);
    }
    if (b == Bucket.weekday) return '星期${'一二三四五六日'[i]}';
    if (b == Bucket.hour) return '$i:00';
    return b == Bucket.month
        ? dateKey(
            DateTime.utc(data.first.year, data.first.month + i),
          ).substring(0, 7)
        : '第${i + 1}周';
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
            Text('合计 ${data.total} 条'),
            Text('日均 ${(data.total / data.days).toStringAsFixed(2)}'),
            Text('月均 ${(data.total / data.months).toStringAsFixed(2)}'),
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
        final leaders = data.ordered(data.members, int.parse(limit.text));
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
    final editor = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
              width: 182,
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
              value: custom == null ? year : null,
              hint: const Text('自定义'),
              items: [
                for (int i = DateTime.now().year; i >= 2011; i--)
                  DropdownMenuItem(value: i, child: Text('$i 年')),
              ],
              onChanged: (v) => change(() {
                year = v!;
                custom = null;
              }),
            ),
            OutlinedButton.icon(
              onPressed: pickDates,
              icon: const Icon(Icons.date_range),
              label: Text(custom == null ? '自定义日期' : period),
            ),
            ElevatedButton.icon(
              onPressed: selected.isEmpty || room == null
                  ? null
                  : () => run(false),
              icon: const Icon(Icons.play_arrow),
              label: const Text('统计预览'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        appearance(),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: room == null || selected.isEmpty
                  ? null
                  : () => exportReport(),
              icon: const Icon(Icons.save_alt),
              label: Text(lastFile == null ? '生成 HTML 报告' : '另存为新报告'),
            ),
            TextButton(
              onPressed: room == null ? null : () => run(false, refresh: true),
              child: const Text('刷新统计'),
            ),
            if (lastFile != null) ...[
              OutlinedButton(
                onPressed: () => openFile(lastFile!),
                child: const Text('打开报告'),
              ),
              TextButton(
                onPressed: room == null
                    ? null
                    : () => exportReport(update: true),
                child: const Text('重新统计并覆盖'),
              ),
            ],
            if (history.isNotEmpty)
              PopupMenuButton<String>(
                onSelected: openFile,
                itemBuilder: (_) => [
                  for (final f in history)
                    PopupMenuItem(value: f, child: Text(f)),
                ],
                child: const Text('本次导出记录'),
              ),
          ],
        ),
        const Text(
          '仅使用已连接的本地备份。报告包含群名、成员昵称及所选统计，分享前请核对。',
          style: TextStyle(fontSize: 12),
        ),
        if (busy) const LinearProgressIndicator(),
        if (notice != null)
          SelectableText(
            notice!,
            style: TextStyle(
              color: busy || notice!.startsWith('已')
                  ? green
                  : Colors.deepOrange,
            ),
          ),
        if (data != null)
          Text(
            '${data.total == 0 ? '区间无普通消息' : '普通消息 ${data.total} 条'} · 通知 ${data.notifications} 条 · 已去重 ${data.duplicates} 条',
          ),
        for (final m in YearModule.values)
          Card(
            margin: const EdgeInsets.only(top: 10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 220,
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
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (selected.contains(m)) options(m),
                    ],
                  ),
                ],
              ),
            ),
          ),

        if (data != null && document != null) ...[
          const Divider(height: 36),
          Text(
            document!['title'],
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(document!['subtitle']),
          for (final section in document!['sections']) ...[
            const SizedBox(height: 16),
            Text(
              labels[YearModule.values.byName(section['id']).index],
              style: Theme.of(context).textTheme.titleMedium,
            ),
            output(data, YearModule.values.byName(section['id'])),
          ],
        ],
      ],
    );
    return IgnorePointer(
      ignoring: busy || writing,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            toolbar(),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final panel = Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: preview(),
                  );
                  if (box.maxWidth < 840) {
                    return SingleChildScrollView(
                      child: Column(
                        children: [editor, const SizedBox(height: 16), panel],
                      ),
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: SingleChildScrollView(child: editor)),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 260,
                        child: SingleChildScrollView(child: panel),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
