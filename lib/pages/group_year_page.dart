import '../services/report_avatars.dart';
import '../widgets/dustoria.dart';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/group_html.dart';
import '../services/report_history.dart';
import 'report_library.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../services/group_year.dart';
import '../services/report_config.dart';

const labels = ['年度消息总量', '年度活跃趋势', '消息数量排行榜', '年度活跃热力图', '年度关键词'];
const units = ['月', '周', '日', '小时', '星期'];
const green = DustoriaColors.gold;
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
  ReportRecord? recent;
  Future<void> reports({bool latest = false}) async {
    if (locked) return;
    try {
      final list = await ReportHistory.load();
      if (!mounted) return;
      final item = await showDialog<ReportRecord>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            ReportLibrary(history: list, initial: latest ? recent : null),
      );
      if (!mounted) return;
      if (!list.entries.any((e) => e.path == lastFile)) {
        setState(() {
          lastFile = null;
          recent = null;
        });
      }
      if (item == null) return;
      final id = item.resolve(source, rooms.keys);
      if (widget.database.dbPath != source || !widget.database.isConnected) {
        throw StateError('请连接原备份并重新加载群聊。');
      }
      final from = DateTime.parse(item.start), to = DateTime.parse(item.end);
      apply(null, original: item.config);
      edited = true;
      room = id;
      year = from.year;
      custom =
          from == DateTime(year) &&
              to == DateTime(year, 12, 31) &&
              year <= DateTime.now().year
          ? null
          : DateTimeRange(start: from, end: to);
      lastFile = null;
      recent = null;
      await exportReport(recompute: true);
    } catch (e) {
      if (mounted) setState(() => notice = reportError(e));
    }
  }

  String? lastFile;
  String get period =>
      custom == null ? '$year' : '${dateKey(start)} — ${dateKey(end)}';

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
      if (path == recent?.path) {
        await readSnapshot(path, digest: recent?.digest);
      }
      if (!await File(path).exists() ||
          !await launchUrl(
            Uri.file(path),
            mode: LaunchMode.externalApplication,
          )) {
        throw StateError('无法打开，请检查文件是否存在及默认浏览器设置。');
      }
    } catch (e) {
      if (mounted) setState(() => notice = reportError(e));
    }
  }

  Future<void> exportReport({
    bool update = false,
    bool recompute = false,
  }) async {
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
      await run(false, refresh: update || recompute);
      if (!mounted || document == null) return;
      setState(() {
        busy = true;
        notice = '正在写入独立 HTML…';
      });
      final doc = document!;
      final config = snapshot();
      final html = await GroupHtml.build(doc);
      final record = ReportRecord(
        path: target,
        title: doc['title'],
        group: doc['group'],
        created: doc['generated_at'],
        start: dateKey(start),
        end: dateKey(end),
        sourceKey: reportHash(source!),
        roomKey: reportHash(room!),
        digest: reportHash(html),
        config: config,
      );
      await GroupHtml.save(target, html, overwrite: existing);
      lastFile = target;
      recent = record;
      notice = '已保存 · $target';
      try {
        await (await ReportHistory.load()).put(record);
      } catch (_) {
        notice = '文件已保存，但未写入历史 · $target';
      }
    } catch (e) {
      notice = reportError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  final title = TextEditingController();
  final subtitle = TextEditingController();
  ReportTheme theme = ReportTheme.starry;
  CoverStyle cover = CoverStyle.classic;
  ReportPresets? library;
  String? active;
  Map<String, dynamic>? document;
  bool writing = false;
  String get group => rooms[room] ?? '群聊';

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

  void apply(String? name, {ReportConfig? original}) {
    final c = original ?? library?.plans[name] ?? ReportConfig();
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

  static const ink = DustoriaColors.text,
      muted = DustoriaColors.muted,
      forest = DustoriaColors.title,
      mint = DustoriaColors.secondary,
      line = DustoriaColors.line,
      danger = DustoriaColors.error;
  static const descriptions = [
    '总数、日均、月均、活跃天数',
    '按时间统计消息',
    '成员消息量排名',
    '活跃时间分布',
    '高频词',
  ];
  YearModule? expanded;
  bool inspecting = false;
  final editorScroll = ScrollController(), previewScroll = ScrollController();
  bool get locked => busy || writing;
  bool invalid(TextEditingController c, int high) {
    final n = int.tryParse(c.text);
    return n == null || n < 1 || n > high;
  }

  String? get problem {
    if (selected.isEmpty) return '请至少启用一个模块';
    if (invalid(limit, 1000)) return '成员 Top N 请输入 1–1000';
    if (invalid(wordLimit, 200)) return '关键词数量请输入 1–200';
    return null;
  }

  String? get blocked =>
      problem ??
      (room == null
          ? '请先加载并选择群聊'
          : !widget.database.isConnected || widget.database.dbPath != source
          ? '连接已变化，请重新加载群聊'
          : null);
  String get displayGroup =>
      group.trim().isEmpty || group.contains('@chatroom') ? '群聊' : group;
  bool get wholeYear =>
      start == DateTime(start.year) && end == DateTime(start.year, 12, 31);
  String get titleHint =>
      wholeYear ? '$displayGroup ${start.year} 年度群聊报告' : '群聊时光报告';
  String get subtitleHint => wholeYear ? '这一年，我们的群聊时光' : '这段时间，我们的群聊时光';
  TextStyle style(double size, {Color color = ink, bool bold = false}) =>
      TextStyle(
        fontFamily: 'HarmonyOS Sans SC',
        fontFamilyFallback: const ['Microsoft YaHei UI'],
        color: color,
        fontSize: size,
        height: 1.38,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      );
  Widget caption(String s) => Text(s, style: style(13, color: muted));
  Widget box(Widget child, {double pad = 16}) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(
      MediaQuery.sizeOf(context).height < 650 ? min(12.0, pad) : pad,
    ),
    decoration: BoxDecoration(
      color: DustoriaColors.raised,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
  Widget label(String text, Widget field, {Widget? action}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(text, style: style(14, bold: true))),
          ?action,
        ],
      ),
      const SizedBox(height: 8),
      field,
    ],
  );
  Widget pair(
    Widget a,
    Widget b, {
    double at = 600,
    int left = 1,
    int right = 1,
  }) => LayoutBuilder(
    builder: (context, c) =>
        c.maxWidth < at * MediaQuery.textScalerOf(context).scale(1)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 14), b],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: left, child: a),
              const SizedBox(width: 16),
              Expanded(flex: right, child: b),
            ],
          ),
  );
  Widget badge(String text, {double size = 22}) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(shape: BoxShape.circle, color: forest),
    child: FittedBox(
      child: Text(
        text,
        style: style(13, bold: true, color: DustoriaColors.surface),
      ),
    ),
  );
  Widget section(int n, String text, String note, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: 14,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              badge('$n'),
              const SizedBox(width: 8),
              Text(text, style: style(20, bold: true)),
            ],
          ),
          caption(note),
        ],
      ),
      const SizedBox(height: 8),
      child,
      SizedBox(height: MediaQuery.sizeOf(context).height < 650 ? 12 : 20),
    ],
  );
  Widget action(
    IconData icon,
    String text,
    VoidCallback? onTap, {
    bool tint = false,
  }) => OutlinedButton.icon(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      visualDensity: VisualDensity.standard,
      textStyle: style(14, bold: true),
      backgroundColor: tint ? mint : DustoriaColors.raised,
      foregroundColor: forest,
      disabledForegroundColor: muted,
      side: BorderSide(color: tint ? DustoriaColors.gold : line),
      minimumSize: const Size(110, 40),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    ),
    icon: Icon(icon, size: 18),
    label: Text(text),
  );
  Future<void> choosePlan(String? name) async {
    bool dirty = edited;
    if (dirty) {
      try {
        dirty =
            jsonEncode(snapshot()) !=
            jsonEncode(library?.plans[active] ?? ReportConfig());
      } on FormatException {
        dirty = true;
      }
    }
    if (dirty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(name == null ? '恢复默认配置？' : '加载其他方案？'),
          content: Text(
            name == null ? '将重置外观、章节和参数，保留群聊和日期。' : '未保存的配置将被替换，群聊和日期保持不变。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('继续'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    apply(name);
  }

  Widget toolbar() => LayoutBuilder(
    builder: (context, c) {
      final plans = library?.plans.keys ?? const <String>[];
      final controls = Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PopupMenuButton<String>(
            enabled: plans.isNotEmpty,
            tooltip: active ?? '加载本地方案',
            onSelected: choosePlan,
            itemBuilder: (_) => [
              for (final s in plans)
                PopupMenuItem(
                  value: s,
                  child: Text('${library?.primary == s ? '★ ' : ''}$s'),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              constraints: const BoxConstraints(minHeight: 40, maxWidth: 165),
              decoration: BoxDecoration(
                color: DustoriaColors.surface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.folder_open_outlined,
                    size: 18,
                    color: green,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      active ?? '加载方案',
                      style: style(14, color: plans.isEmpty ? muted : ink),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.expand_more, size: 17, color: muted),
                ],
              ),
            ),
          ),
          action(
            Icons.save_outlined,
            active != null && edited ? '保存修改' : '保存方案',
            library == null || problem != null ? null : () => manage('save'),
            tint: true,
          ),
          action(Icons.restart_alt, '恢复默认', () => choosePlan(null)),
          action(Icons.history, '报告与导出', () => reports()),
          if (active != null)
            PopupMenuButton<String>(
              tooltip: '管理方案',
              onSelected: manage,
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'new',
                  enabled: problem == null,
                  child: const Text('另存为新方案'),
                ),
                const PopupMenuItem(value: 'copy', child: Text('复制已保存方案')),
                const PopupMenuItem(value: 'default', child: Text('设为默认')),
                const PopupMenuItem(value: 'delete', child: Text('删除方案')),
              ],
            ),
        ],
      );
      final w = c.maxWidth / MediaQuery.textScalerOf(context).scale(1);
      final name = Text('群聊年报', style: style(28, bold: true));
      final intro = caption('生成专属于你们的微信年度报告');
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          if (w >= 1060)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [name, const SizedBox(width: 16), intro],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, if (w >= 780) intro],
            ),
          controls,
        ],
      );
    },
  );
  Widget dropdown<T>(
    T? value,
    String hint,
    Map<T, String> entries,
    ValueChanged<T?> onChanged,
  ) => Container(
    constraints: const BoxConstraints(minHeight: 40),
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: DustoriaColors.raised,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: DustoriaColors.secondary),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        isExpanded: true,
        isDense: true,
        value: value,
        style: style(14),
        menuMaxHeight: 360,
        borderRadius: BorderRadius.circular(12),
        itemHeight: null,
        icon: const Icon(Icons.expand_more, size: 18),
        hint: Text(
          hint,
          style: style(14, color: muted),
          overflow: TextOverflow.ellipsis,
        ),
        selectedItemBuilder: (_) => [
          for (final s in entries.values)
            Tooltip(
              message: s,
              child: Text(s, overflow: TextOverflow.ellipsis),
            ),
        ],
        items: [
          for (final e in entries.entries)
            DropdownMenuItem(
              value: e.key,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(e.value),
              ),
            ),
        ],
        onChanged: onChanged,
      ),
    ),
  );
  Widget basics() {
    final counts = <String, int>{};
    for (final v in rooms.values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    return box(
      pair(
        label(
          '选择微信群聊',
          dropdown(room, rooms.isEmpty ? '请先加载群聊' : '请选择群聊', {
            for (final e in rooms.entries)
              e.key: counts[e.value]! > 1 ? '${e.value} · ${e.key}' : e.value,
          }, (v) => change(() => room = v)),
          action: TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 24),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: forest,
            ),
            onPressed: () => run(true),
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(rooms.isEmpty ? '加载群聊' : '刷新群聊'),
          ),
        ),
        label(
          '统计时间范围',
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 118,
                child: dropdown(
                  custom == null ? year : null,
                  '自定义',
                  {for (int i = DateTime.now().year; i >= 2011; i--) i: '$i 年'},
                  (v) => change(() {
                    year = v!;
                    custom = null;
                  }),
                ),
              ),
              caption('或'),
              action(
                Icons.date_range_outlined,
                '自定义日期',
                pickDates,
                tint: custom != null,
              ),
              if (custom != null) caption(period),
            ],
          ),
          action: const SizedBox(height: 20),
        ),
        left: 45,
        right: 55,
      ),
    );
  }

  Widget input(TextEditingController field, String hint) => TextField(
    controller: field,
    maxLines: null,
    style: style(14),
    onChanged: (_) => change(() {}),
    decoration: InputDecoration(hintText: hint),
  );
  Widget choice(
    String name,
    bool checked,
    VoidCallback onTap, {
    Color? swatch,
  }) => Semantics(
    selected: checked,
    button: true,
    child: Material(
      color: checked ? mint : DustoriaColors.raised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: checked ? green : line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 72),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (swatch != null) ...[
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: swatch,
                    shape: BoxShape.circle,
                    border: Border.all(color: DustoriaColors.secondary),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                name,
                style: style(14, bold: checked, color: checked ? forest : ink),
              ),
              if (checked) ...[
                const SizedBox(width: 4),
                const Icon(Icons.check, size: 16, color: forest),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  Widget appearance() => box(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pair(
          label('报告标题', input(title, titleHint)),
          label('副标题', input(subtitle, subtitleHint)),
        ),
        const SizedBox(height: 16),
        pair(
          label(
            '封面模板',
            LayoutBuilder(
              builder: (context, c) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in CoverStyle.values)
                    SizedBox(
                      width: min(104.0, (c.maxWidth - 16) / 3),
                      child: Semantics(
                        selected: v == cover,
                        button: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => change(() => cover = v),
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: motion(120),
                                height: 56,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: v == cover ? green : line,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    sample(v, true),
                                    if (v == cover)
                                      const Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: CircleAvatar(
                                          radius: 9,
                                          backgroundColor: green,
                                          child: Icon(
                                            Icons.check,
                                            color: DustoriaColors.surface,
                                            size: 14,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ['经典', '居中', '色带'][v.index],
                                style: style(
                                  13,
                                  color: v == cover ? forest : muted,
                                  bold: v == cover,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          label(
            '报告主题',
            const Row(
              children: [
                DustoriaMark(32),
                SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Dustoria Starry｜忆尘星空主题',
                    style: TextStyle(
                      color: DustoriaColors.title,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          at: 600,
        ),
      ],
    ),
  );

  Duration motion(int ms) => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: ms);
  Widget sample(CoverStyle v, bool mini) {
    final centered = v == CoverStyle.centered, stripe = v == CoverStyle.stripe;
    const paper = Color(0xff0b1329),
        accent = Color(0xfff9dab2),
        text = Color(0xfff0e4d1);
    final align = centered ? TextAlign.center : TextAlign.left;
    return ClipRRect(
      borderRadius: BorderRadius.circular(mini ? 6 : 12),
      child: Stack(
        children: [
          const Positioned.fill(child: NightSky()),
          CustomPaint(
            painter: _Landscape(paper, accent, v),
            child: LayoutBuilder(
              builder: (_, b) => Container(
                constraints: BoxConstraints(minHeight: b.maxWidth * 9 / 16),
                alignment: centered
                    ? Alignment.topCenter
                    : Alignment.centerLeft,
                padding: EdgeInsets.fromLTRB(
                  mini ? 7 : 14,
                  mini ? 8 : 14,
                  mini ? 7 : 14,
                  mini ? 10 : 36,
                ),
                child: FractionallySizedBox(
                  widthFactor: centered ? 0.93 : .68,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: centered
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: mini
                        ? [
                            for (final w in [.42, .84, .64])
                              FractionallySizedBox(
                                widthFactor: w,
                                child: Container(
                                  height: 3,
                                  margin: const EdgeInsets.only(bottom: 3),
                                  color: text.withValues(
                                    alpha: w == .84 ? 0.9 : .48,
                                  ),
                                ),
                              ),
                          ]
                        : [
                            Text(
                              '$displayGroup · ${wholeYear ? start.year : period}',
                              textAlign: align,
                              style: style(
                                12,
                                color: stripe ? text : accent,
                                bold: true,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              title.text.trim().isEmpty
                                  ? titleHint
                                  : title.text.trim(),
                              textAlign: align,
                              style: style(18, color: text, bold: true),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              subtitle.text.trim().isEmpty
                                  ? subtitleHint
                                  : subtitle.text.trim(),
                              textAlign: align,
                              style: style(13, color: text),
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String summary(YearModule m) => switch (m) {
    YearModule.total => showTypes ? '类型分布开' : '类型分布关',
    YearModule.trend => '按${units[trend.index]}',
    YearModule.calendar => '按${units[heat.index]}',
    YearModule.ranking => invalid(limit, 1000) ? '待填写' : 'Top ${limit.text}',
    YearModule.keywords =>
      invalid(wordLimit, 200)
          ? '待填写'
          : '${wordLimit.text} 个 · 排除 ${exclusions.text.split(RegExp(r'[,，、\s]+')).where((s) => s.isNotEmpty).toSet().length} 词',
  };
  void move(int from, int to) {
    if (from < 0 || from >= selected.length || to < 0 || locked) return;
    final items = selected.toList();
    to = min(to, items.length - 1);
    if (from == to) return;
    change(() {
      items.insert(to, items.removeAt(from));
      selected
        ..clear()
        ..addAll(items);
    });
  }

  Widget handle(int i, bool preview) {
    final enabled = i < selected.length;
    return Tooltip(
      message: enabled ? '拖动排序 · ↑ ↓ 移动' : '启用后可排序',
      child: CallbackShortcuts(
        bindings: {
          if (enabled && i > 0)
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                move(i, i - 1),
          if (enabled && i < selected.length - 1)
            const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                move(i, i + 1),
        },
        child: Focus(
          canRequestFocus: enabled,
          child: Builder(
            builder: (ctx) => Semantics(
              label: '调整章节顺序',
              onIncrease: enabled && i < selected.length - 1
                  ? () => move(i, i + 1)
                  : null,
              onDecrease: enabled && i > 0 ? () => move(i, i - 1) : null,
              child: ReorderableDragStartListener(
                index: i,
                enabled: enabled,
                child: MouseRegion(
                  cursor: enabled
                      ? SystemMouseCursors.grab
                      : SystemMouseCursors.basic,
                  child: Container(
                    width: 32,
                    height: 36,
                    color: Focus.of(ctx).hasFocus ? mint : null,
                    child: Icon(
                      preview
                          ? Icons.drag_indicator
                          : Icons.drag_indicator_rounded,
                      size: 20,
                      color: enabled ? muted : line,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget chapters(bool preview) {
    final items = [
      ...selected,
      if (!preview) ...YearModule.values.where((m) => !selected.contains(m)),
    ];
    // Recreate both shrink-wrapped lists together after a reorder so that
    // neither sliver retains a dragged row from the previous sequence.
    return ReorderableListView.builder(
      key: ValueKey((preview, selected.map((item) => item.name).join(','))),
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: items.length,
      onReorderItem: move,
      proxyDecorator: (_, index, animation) => Material(
        elevation: 4,
        shadowColor: green.withValues(alpha: .28),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        color: DustoriaColors.base,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(Icons.drag_indicator, color: green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  labels[items[index].index],
                  style: style(14, bold: true),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
      itemBuilder: (_, i) {
        final m = items[i],
            enabled = selected.contains(m),
            open = expanded == m && enabled;
        return Material(
          key: ValueKey(m),
          color: open ? DustoriaColors.base : DustoriaColors.raised,
          child: preview
              ? Container(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.sizeOf(context).height < 780
                        ? 37
                        : 44,
                  ),
                  child: Row(
                    children: [
                      badge('${i + 1}', size: 24),
                      const SizedBox(width: 12),
                      Expanded(child: Text(labels[m.index], style: style(14))),
                      handle(i, true),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (i != 0) const Divider(height: 1, color: line),
                    Row(
                      children: [
                        handle(i, false),
                        Checkbox(
                          value: enabled,
                          activeColor: green,
                          visualDensity: VisualDensity.compact,
                          onChanged: (v) => change(() {
                            if (v!) {
                              selected.add(m);
                            } else {
                              selected.remove(m);
                              if (open) expanded = null;
                            }
                          }),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: enabled
                                ? () =>
                                      setState(() => expanded = open ? null : m)
                                : null,
                            child: LayoutBuilder(
                              builder: (context, c) {
                                final w =
                                    c.maxWidth /
                                    MediaQuery.textScalerOf(context).scale(1);
                                final name = Text(
                                  labels[m.index],
                                  style: style(
                                    15,
                                    color: enabled ? ink : muted,
                                    bold: true,
                                  ),
                                );
                                final detail = Text(
                                  enabled ? summary(m) : '未启用',
                                  style: style(
                                    13,
                                    color: enabled ? forest : muted,
                                  ),
                                );
                                return Container(
                                  constraints: BoxConstraints(
                                    minHeight: w < 414 ? 70 : 56,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Row(
                                    children: [
                                      if (w > 290) ...[
                                        Icon(
                                          icons[m.index],
                                          size: 20,
                                          color: enabled ? green : muted,
                                        ),
                                        const SizedBox(width: 10),
                                      ],
                                      if (w < 414)
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [name, detail],
                                          ),
                                        )
                                      else ...[
                                        SizedBox(width: 132, child: name),
                                        Expanded(
                                          child: w > 555
                                              ? caption(descriptions[m.index])
                                              : const SizedBox(),
                                        ),
                                        detail,
                                      ],
                                      const SizedBox(width: 8),
                                      AnimatedRotation(
                                        turns: open ? 0.5 : 0,
                                        duration: motion(160),
                                        child: Icon(
                                          Icons.expand_more,
                                          color: enabled ? muted : line,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: motion(160),
                      alignment: Alignment.topCenter,
                      child: open
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  caption(descriptions[m.index]),
                                  const SizedBox(height: 10),
                                  options(m),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget number(TextEditingController field, String text) {
    final high = field == limit ? 1000 : 200;
    return SizedBox(
      width: 186,
      child: TextField(
        controller: field,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => change(() {}),
        decoration: InputDecoration(
          labelText: text,
          errorText: invalid(field, high) ? '请输入 1–$high' : null,
          helperText: '范围 1–$high',
        ),
      ),
    );
  }

  Widget options(YearModule m) {
    if (m == YearModule.total) {
      return FilterChip(
        label: const Text('消息类型分布'),
        selected: showTypes,
        onSelected: (v) => change(() => showTypes = v),
      );
    }
    if (m == YearModule.ranking) return number(limit, '成员 Top N');
    if (m == YearModule.keywords) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          number(wordLimit, '关键词数量'),
          const SizedBox(height: 14),
          TextField(
            controller: exclusions,
            minLines: 2,
            maxLines: null,
            onChanged: (_) => change(() {}),
            decoration: const InputDecoration(
              labelText: '排除词',
              hintText: '用逗号、顿号或空格分隔',
            ),
          ),
        ],
      );
    }
    final isTrend = m == YearModule.trend;
    final choices = isTrend
        ? [Bucket.month, Bucket.week, Bucket.day, Bucket.hour]
        : [Bucket.day, Bucket.month, Bucket.week, Bucket.weekday];
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final b in choices)
          choice(
            units[b.index],
            (isTrend ? trend : heat) == b,
            () => change(() {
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

  Widget controls({bool narrow = false}) {
    final export = FilledButton.icon(
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.standard,
        backgroundColor: forest,
        foregroundColor: DustoriaColors.surface,
        disabledBackgroundColor: DustoriaColors.secondary,
        disabledForegroundColor: DustoriaColors.muted,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: blocked == null && !locked ? () => exportReport() : null,
      icon: const Icon(Icons.file_download_outlined, size: 20),
      label: Text(
        lastFile == null ? '生成 HTML 报告' : '另存为新报告',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!narrow) ...[
          const Divider(color: line, height: 16),
          caption('报告包含群名、成员昵称、头像及所选统计，分享前请核对。'),
        ],
        if (narrow) caption('报告包含群名、成员昵称、头像及所选统计，分享前请核对。'),
        if (busy) const LinearProgressIndicator(),
        if (notice != null)
          SelectableText(
            notice!,
            style: style(
              13,
              color: busy || notice!.startsWith('已') ? forest : danger,
            ),
          ),
        if (problem != null)
          Text(
            selected.isEmpty ? '请勾选需要生成的章节' : '请检查统计参数',
            style: style(13, color: danger),
          ),
        if (blocked != null && notice == null && problem == null)
          caption(blocked!),
        const SizedBox(height: 8),
        if (narrow)
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              action(
                Icons.visibility_outlined,
                '查看结构',
                () => setState(() => inspecting = true),
              ),
              export,
            ],
          )
        else
          export,
        if (lastFile != null)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: () => openFile(lastFile!),
                child: const Text('打开报告'),
              ),
              TextButton(
                onPressed: () => reports(latest: true),
                child: const Text('导出 PDF / PNG'),
              ),
              PopupMenuButton<String>(
                tooltip: '文件操作',
                onSelected: (v) {
                  if (v == 'update') {
                    exportReport(update: true);
                  } else {
                    locateReport(lastFile!).catchError((Object e) {
                      if (mounted) setState(() => notice = reportError(e));
                    });
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'update',
                    enabled: blocked == null,
                    child: const Text('重新统计并覆盖'),
                  ),
                  const PopupMenuItem(value: 'folder', child: Text('打开所在目录')),
                ],
              ),
            ],
          ),
      ],
    );
  }

  Widget preview(bool narrow) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.visibility_outlined, color: green, size: 21),
            const SizedBox(width: 8),
            Expanded(child: Text('报告结构预览', style: style(20, bold: true))),
            if (narrow)
              IconButton(
                tooltip: '关闭预览',
                onPressed: () => setState(() => inspecting = false),
                icon: const Icon(Icons.close),
              ),
          ],
        ),
        const SizedBox(height: 10),
        sample(cover, false),
        const SizedBox(height: 6),
        if (selected.isEmpty) caption('至少选择一个章节') else chapters(true),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.flag_outlined, size: 19, color: muted),
            const SizedBox(width: 14),
            caption('结尾页'),
          ],
        ),
      ],
    );
    return box(
      LayoutBuilder(
        builder: (context, c) {
          final scrollAll =
              c.maxHeight < 455 ||
              (lastFile != null && c.maxHeight < 650) ||
              (notice?.length ?? 0) > 100 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.2;
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  key: const PageStorageKey('year-preview'),
                  controller: previewScroll,
                  child: Column(children: [content, if (scrollAll) controls()]),
                ),
              ),
              if (!scrollAll) controls(),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    editorScroll.dispose();
    previewScroll.dispose();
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
      final avatars = selected.contains(YearModule.ranking)
          ? await ReportAvatars.load(
              db,
              data.ordered(data.members, config.top).map((e) => e.key).toList(),
            )
          : const <String, String>{};
      if (!mounted) return;
      if (db.dbPath != source) throw StateError('连接已变化，请重新加载。');
      document = GroupHtml.document(
        config,
        data,
        group,
        names,
        avatars: avatars,
      );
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
        final section = (document!['sections'] as List).firstWhere(
          (s) => s['id'] == 'ranking',
        );
        final items = section['data']['items'] as List;
        final photos = section['data']['avatars'] as List? ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: const Color(0xff35496a),
                      foregroundImage: item['avatar'] == null
                          ? null
                          : MemoryImage(
                              base64Decode(
                                (photos[item['avatar']] as String)
                                    .split(',')
                                    .last,
                              ),
                            ),
                      child: const Icon(
                        Icons.person,
                        size: 20,
                        color: Color(0xffdce4ef),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${item["name"]}    ${item["count"]} 条    ${(100 * item["share"]).toStringAsFixed(2)}%',
                      ),
                    ),
                  ],
                ),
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

  Widget editor() {
    final data = report;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(1, '基础设置', '选择群聊和统计时间范围', basics()),
        section(2, '报告外观', '设置标题、封面与主题', appearance()),
        section(3, '统计内容', '勾选章节，拖动排序，点击行编辑参数', box(chapters(false), pad: 8)),
        if (problem != null)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(problem!, style: style(14, color: danger)),
              for (final m in [YearModule.ranking, YearModule.keywords])
                if (m == YearModule.ranking
                    ? invalid(limit, 1000)
                    : invalid(wordLimit, 200))
                  TextButton(
                    onPressed: () => change(() {
                      if (m == YearModule.ranking) {
                        limit.text = '10';
                      } else {
                        wordLimit.text = '30';
                      }
                    }),
                    child: Text(
                      m == YearModule.ranking ? '恢复 Top 10' : '恢复 30 个词',
                    ),
                  ),
            ],
          ),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            action(
              Icons.query_stats,
              '统计预览',
              blocked == null ? () => run(false) : null,
              tint: true,
            ),
            action(
              Icons.refresh,
              '刷新统计',
              blocked == null ? () => run(false, refresh: true) : null,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (data != null)
          Text(
            '${data.total == 0 ? '区间无普通消息' : '普通消息 ${data.total} 条'} · 通知 ${data.notifications} 条 · 已去重 ${data.duplicates} 条',
          ),
        if (data != null && document != null) ...[
          const Divider(height: 36),
          Text(document!['title'], style: style(20, bold: true)),
          Text(document!['subtitle']),
          for (final section in document!['sections']) ...[
            const SizedBox(height: 16),
            Text(
              labels[YearModule.values.byName(section['id']).index],
              style: style(16, bold: true),
            ),
            output(data, YearModule.values.byName(section['id'])),
          ],
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: c, width: w),
    );
    final local = Theme.of(context).copyWith(
      hoverColor: DustoriaColors.hover,
      splashColor: mint,
      highlightColor: DustoriaColors.selected,
      inputDecorationTheme: InputDecorationThemeData(
        isDense: true,
        constraints: const BoxConstraints(minHeight: 40),
        filled: true,
        fillColor: DustoriaColors.base,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        enabledBorder: border(DustoriaColors.secondary),
        focusedBorder: border(green, 2),
        errorBorder: border(danger),
        focusedErrorBorder: border(danger, 2),
        hintStyle: style(14, color: muted),
      ),
    );
    return Theme(
      data: local,
      child: Material(
        color: DustoriaColors.surface,
        child: DefaultTextStyle(
          style: style(14),
          child: IgnorePointer(
            ignoring: locked,
            child: ExcludeFocus(
              excluding: locked,
              child: LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth >= 1280, narrow = c.maxWidth < 1000;
                  final pad = wide
                      ? 32.0
                      : narrow
                      ? 12.0
                      : 20.0;
                  final width = min(c.maxWidth - 2 * pad, 1560.0);
                  final side = (width * .30).clamp(
                    wide ? 360.0 : 288.0,
                    wide ? 400.0 : 360.0,
                  );
                  final show = narrow && inspecting;
                  final short =
                      c.maxHeight < 630 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.35;
                  final head = Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: SizedBox(width: double.infinity, child: toolbar()),
                  );
                  final body = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          key: const PageStorageKey('year-editor'),
                          controller: editorScroll,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (short) head,
                              editor(),
                              if (narrow && (short || notice != null))
                                controls(narrow: true),
                            ],
                          ),
                        ),
                      ),
                      if (narrow && !short && notice == null)
                        controls(narrow: true),
                    ],
                  );
                  return Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: width,
                      padding: EdgeInsets.symmetric(vertical: wide ? 22 : 14),
                      child: Column(
                        children: [
                          if (!short && !show) head,
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: show
                                      ? CallbackShortcuts(
                                          bindings: {
                                            const SingleActivator(
                                              LogicalKeyboardKey.escape,
                                            ): () => setState(
                                              () => inspecting = false,
                                            ),
                                          },
                                          child: Focus(
                                            autofocus: true,
                                            child: preview(true),
                                          ),
                                        )
                                      : body,
                                ),
                                if (!narrow) ...[
                                  SizedBox(width: wide ? 24 : 16),
                                  SizedBox(width: side, child: preview(false)),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Landscape extends CustomPainter {
  final Color paper, accent;
  final CoverStyle cover;
  _Landscape(this.paper, this.accent, this.cover);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint();
    canvas.save();
    canvas.scale(w / 300, h / 170);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 300, 170),
      p..color = paper.withValues(alpha: .42),
    );
    if (cover == CoverStyle.stripe) {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 202, 170),
        p..color = paper.withValues(alpha: .7),
      );
      canvas.drawRect(const Rect.fromLTWH(202, 0, 2, 170), p..color = accent);
    }
    canvas.translate(
      cover == CoverStyle.centered ? 234 : 220,
      cover == CoverStyle.centered ? 108 : 78,
    );
    canvas.scale(.74);
    canvas.drawPath(
      Path()
        ..moveTo(0, 15)
        ..lineTo(73, 0)
        ..lineTo(30, 44)
        ..lineTo(26, 23)
        ..close(),
      p..color = accent,
    );
    canvas.drawPath(
      Path()
        ..moveTo(24, 23)
        ..lineTo(73, 0)
        ..lineTo(34, 30)
        ..lineTo(30, 44)
        ..close(),
      p..color = paper,
    );
    canvas.drawPath(
      Path()
        ..moveTo(34, 30)
        ..lineTo(73, 0)
        ..lineTo(54, 45)
        ..close(),
      p..color = Color.lerp(accent, Colors.white, .28)!,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Landscape old) =>
      old.paper != paper || old.accent != accent || old.cover != cover;
}
