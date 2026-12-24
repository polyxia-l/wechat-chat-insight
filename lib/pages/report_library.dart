import '../widgets/dustoria.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';
import '../services/group_html.dart';
import '../services/group_year.dart';
import '../services/report_export.dart';
import '../services/report_history.dart';

const _accent = DustoriaColors.gold;
const _labels = ['年度消息总量', '年度活跃趋势', '消息数量排行榜', '年度活跃热力图', '年度关键词'];

Future<bool> confirmReport(
  BuildContext context,
  String title,
  String body,
  String ok,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ok),
          ),
        ],
      ),
    ) ??
    false;

Future<void> locateReport(String path) async {
  if (!await Directory(p.dirname(path)).exists()) {
    throw StateError('目录已移动，请检查保存位置。');
  }
  if (!await launchUrl(
    Uri.directory(p.dirname(path)),
    mode: LaunchMode.externalApplication,
  )) {
    throw StateError('无法打开目录，请手动访问文件位置。');
  }
}

class ReportLibrary extends StatefulWidget {
  const ReportLibrary({super.key, required this.history, this.initial});
  final ReportHistory history;
  final ReportRecord? initial;
  @override
  State<ReportLibrary> createState() => _ReportLibraryState();
}

class _ReportLibraryState extends State<ReportLibrary> {
  String? path, result, warning, progress;
  Map<String, dynamic>? snapshot;
  String kind = 'pdf';
  bool hd = false, working = false;
  ReportExport? job;
  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    if (item != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) guard(() => select(item.path, item.digest));
      });
    }
  }

  @override
  void dispose() {
    job?.cancel();
    super.dispose();
  }

  Future<void> guard(Future<void> Function() task) async {
    if (working || !mounted) return;
    setState(() {
      working = true;
      warning = null;
    });
    try {
      await task();
    } catch (e) {
      warning = reportError(e);
    } finally {
      job = null;
      progress = null;
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> select(String file, [String? hash]) async {
    final payload = await readSnapshot(file, digest: hash);
    snapshot = payload;
    path = file;
    kind = 'pdf';
    result = null;
  }

  Future<void> browse() async {
    final selected = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['html'],
      dialogTitle: '选择已保存的忆尘 Dustoria HTML',
    );
    final file = selected?.files.single.path;
    if (file != null) await select(file);
  }

  Future<void> open(String file, [String? hash]) async {
    if (hash != null) await readSnapshot(file, digest: hash);
    if (!await File(file).exists() ||
        !await launchUrl(
          Uri.file(file),
          mode: LaunchMode.externalApplication,
        )) {
      throw StateError('无法打开，请检查文件位置和默认程序。');
    }
  }

  Future<void> export() async {
    final pdf = kind == 'pdf';
    final ext = pdf ? 'pdf' : 'png';
    final module = pdf || kind == 'all' ? null : kind;
    final suffix = module == null
        ? ''
        : '_${_labels[YearModule.values.byName(module).index]}';
    final chosen = await FilePicker.platform.saveFile(
      dialogTitle: '保存报告',
      fileName: '${p.basenameWithoutExtension(path!)}$suffix.$ext',
      type: FileType.custom,
      allowedExtensions: [ext],
    );
    if (chosen == null || !mounted) return;
    final target = chosen.toLowerCase().endsWith('.$ext')
        ? chosen
        : '$chosen.$ext';
    final exists = await File(target).exists();
    if (!mounted ||
        exists && !await confirmReport(context, '覆盖已有文件？', target, '确认覆盖')) {
      return;
    }
    if (!mounted) return;
    final task = job = ReportExport();
    setState(() {
      progress = '正在准备本地快照…';
      result = null;
    });
    await task.save(
      html: await GroupHtml.build(snapshot!),
      layout: await rootBundle.loadString('prototype/report-web/print.js'),
      target: target,
      module: module,
      hd: hd,
      overwrite: exists,
      progress: (s) {
        if (mounted) setState(() => progress = s);
      },
    );
    result = target;
  }

  Future<void> handle(ReportRecord item, String action) async {
    switch (action) {
      case 'open':
        await open(item.path, item.digest);
      case 'locate':
        await locateReport(item.path);
      case 'export':
        await select(item.path, item.digest);
      case 'remove':
        if (await confirmReport(
          context,
          '移除历史记录？',
          '仅删除本地索引和重建配置，保留原报告文件。',
          '移除记录',
        )) {
          await widget.history.forget(item);
        }
      case 'refresh':
        if (await confirmReport(
              context,
              '恢复原配置并重新统计？',
              '将替换编辑器当前内容。请先加载原备份的群聊。统计后可另存为新报告。',
              '恢复并统计',
            ) &&
            mounted) {
          Navigator.pop(context, item);
        }
    }
  }

  Widget historyView() {
    final records = widget.history.entries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '历史报告 · ${records.length}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => guard(browse),
              icon: const Icon(Icons.folder_open),
              label: const Text('从 HTML 导出'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: records.isEmpty
              ? const Center(
                  child: Text(
                    '生成 HTML 后，报告将显示在这里。\n也可以选择已有的离线报告导出 PDF 或 PNG。',
                    textAlign: TextAlign.center,
                    style: TextStyle(height: 1.8),
                  ),
                )
              : ListView.separated(
                  itemCount: records.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, i) {
                    final record = records[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.description_outlined,
                        color: _accent,
                      ),
                      title: Text(
                        record.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${record.group}   ·   ${record.start} — ${record.end}',
                          ),
                          Text(
                            '生成于 ${record.created.replaceFirst('T', ' ').split('.').first}',
                          ),
                          Tooltip(
                            message: record.path,
                            child: Text(
                              p.basename(record.path),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      onTap: () => guard(() => handle(record, 'export')),
                      trailing: PopupMenuButton<String>(
                        tooltip: '报告操作',
                        onSelected: (v) => guard(() => handle(record, v)),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'export',
                            child: Text('导出 PDF / PNG'),
                          ),
                          PopupMenuItem(value: 'open', child: Text('打开 HTML')),
                          PopupMenuItem(value: 'locate', child: Text('打开所在目录')),
                          PopupMenuItem(value: 'refresh', child: Text('重新生成')),
                          PopupMenuItem(value: 'remove', child: Text('移除记录')),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget formats() {
    final doc = snapshot!;
    final sections = doc['sections'] as List;
    return ListView(
      children: [
        Text(
          doc['title'].toString(),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(p.basename(path!), style: const TextStyle(color: _accent)),
        const SizedBox(height: 24),
        DropdownButtonFormField<String>(
          initialValue: kind,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: '导出内容',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(value: 'pdf', child: Text('PDF · A4 分页报告')),
            const DropdownMenuItem(value: 'all', child: Text('PNG · 整份长图')),
            for (final s in sections)
              DropdownMenuItem(
                value: s['id'],
                child: Text(
                  'PNG · ${_labels[YearModule.values.byName(s['id']).index]}',
                ),
              ),
          ],
          onChanged: (v) => setState(() {
            kind = v!;
            result = null;
          }),
        ),
        const SizedBox(height: 12),
        if (kind != 'pdf')
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('高清分享'),
            subtitle: Text(
              hd ? '宽 1588 像素 · 超长图片可能超出聊天软件限制' : '宽 794 像素 · 适合屏幕阅读',
            ),
            value: hd,
            onChanged: (v) => setState(() {
              hd = v;
              result = null;
            }),
          ),
        const Text('使用所选 HTML 的统计快照，无需重新读取微信。由本机 Edge 或 Chrome 离线排版。'),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            minimumSize: const Size(0, 46),
          ),
          onPressed: () => guard(export),
          icon: const Icon(Icons.file_download_outlined),
          label: Text(kind == 'pdf' ? '导出 PDF' : '导出 PNG'),
        ),
        if (result != null) ...[
          const SizedBox(height: 16),
          SelectableText('已保存到 ${result!}'),
          Wrap(
            children: [
              TextButton(
                onPressed: () => guard(() => open(result!)),
                child: const Text('打开文件'),
              ),
              TextButton(
                onPressed: () => guard(() => locateReport(result!)),
                child: const Text('打开所在目录'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !working,
    child: Dialog(
      backgroundColor: DustoriaColors.raised,
      child: SizedBox(
        width: 640,
        height: 550,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (snapshot != null)
                    IconButton(
                      onPressed: working
                          ? null
                          : () => setState(() {
                              snapshot = null;
                              warning = null;
                              result = null;
                            }),
                      icon: const Icon(Icons.arrow_back),
                      tooltip: '返回历史',
                    ),
                  const Expanded(
                    child: Text(
                      '报告与导出',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: working ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: '关闭',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: progress != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(progress!),
                            const SizedBox(height: 18),
                            const LinearProgressIndicator(color: _accent),
                            TextButton(
                              onPressed: job!.cancel,
                              child: const Text('取消导出'),
                            ),
                          ],
                        ),
                      )
                    : IgnorePointer(
                        ignoring: working,
                        child: snapshot == null ? historyView() : formats(),
                      ),
              ),
              if (warning != null)
                Text(
                  warning!,
                  style: const TextStyle(color: DustoriaColors.error),
                ),
              const Divider(),
              const Text(
                '报告含群名、昵称和关键词，请注意分享范围。历史与配置仅保存在本机。',
                style: TextStyle(fontSize: 13, color: DustoriaColors.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
