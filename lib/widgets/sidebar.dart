import 'dustoria.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../providers/app_state.dart';

enum _UnsavedSettingsChoice { leave, save }

/// 侧边栏组件（可折叠）
class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  bool? manual;
  String _version = '';
  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _version = 'v${packageInfo.version}';
      });
    }
  }

  Future<_UnsavedSettingsChoice?> _confirmLeaveUnsavedSettings(
    BuildContext context,
  ) async {
    final result = await showDialog<_UnsavedSettingsChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('提示'),
        content: const SizedBox(width: 480, child: Text('您修改完设置后还未保存')),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, _UnsavedSettingsChoice.leave),
            child: const Text('仍然离开'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, _UnsavedSettingsChoice.save),
            child: const Text('保存配置并退出'),
          ),
        ],
      ),
    );
    return result;
  }

  Future<void> _handleNavigation(
    BuildContext context,
    AppState appState,
    String targetPage,
  ) async {
    if (appState.currentPage == targetPage) return;
    if (appState.currentPage == 'settings' && appState.hasUnsavedSettings) {
      final choice = await _confirmLeaveUnsavedSettings(context);
      if (choice == null) {
        return;
      }
      if (choice == _UnsavedSettingsChoice.leave) {
        appState.setHasUnsavedSettings(false);
        appState.setCurrentPage(targetPage);
        return;
      }
      final saved = await appState.requestSaveSettings(exitPage: targetPage);
      if (!saved) {
        return;
      }
      return;
    }
    appState.setCurrentPage(targetPage);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final w = MediaQuery.sizeOf(context).width;
    final compact = manual ?? w < 1040;
    final wide = w >= 1600
        ? 240.0
        : w >= 1200
        ? 224.0
        : 200.0;
    final motion = !MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: Duration(milliseconds: motion ? 200 : 0),
      curve: Curves.easeInOut,
      width: compact ? 72 : wide,
      color: DustoriaColors.gutter,
      padding: EdgeInsets.only(right: compact ? 8 : 10),
      child: LayoutBuilder(
        builder: (context, c) {
          final mini = c.maxWidth < 180, short = c.maxHeight < 660;
          Widget item(String id, String label, IconData icon) {
            final active = state.currentPage == id;
            return Tooltip(
              message: label,
              child: AnimatedContainer(
                duration: Duration(milliseconds: motion ? 140 : 0),
                height: short ? 42 : 44,
                margin: EdgeInsets.symmetric(
                  horizontal: mini
                      ? 8
                      : wide == 200
                      ? 10
                      : 14,
                ),
                padding: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: active
                      ? const LinearGradient(
                          colors: [Color(0x8af9dab2), Color(0x14f9dab2)],
                        )
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      gradient: active
                          ? const LinearGradient(
                              colors: [
                                Color(0xff534e60),
                                Color(0xff393c52),
                                Color(0xff2a3149),
                              ],
                            )
                          : null,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () =>
                          unawaited(_handleNavigation(context, state, id)),
                      child: Row(
                        mainAxisAlignment: mini
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: [
                          if (!mini) SizedBox(width: wide == 200 ? 14 : 20),
                          Icon(
                            icon,
                            size: 22,
                            color: active
                                ? DustoriaColors.title
                                : DustoriaColors.text,
                          ),
                          if (!mini) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: active
                                      ? DustoriaColors.soft
                                      : DustoriaColors.text,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return DecoratedBox(
            decoration: const BoxDecoration(gradient: DustoriaColors.nav),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Opacity(opacity: .17, child: NightSky()),
                Column(
                  children: [
                    SizedBox(
                      height: mini
                          ? 80
                          : short
                          ? 96
                          : 128,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          DustoriaMark(
                            mini
                                ? 36
                                : short
                                ? 54
                                : 76,
                          ),
                          if (!mini) Wordmark(short || wide == 200 ? 17 : 20),
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 18, endIndent: 18),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.only(top: short ? 7 : 15),
                        children: [
                          for (final entry in const [
                            ('chat', '聊天记录', Icons.chat_bubble_outline),
                            (
                              'group_year',
                              '群聊年报',
                              Icons.calendar_month_outlined,
                            ),
                            ('analytics', '数据分析', Icons.insert_chart_outlined),
                            ('export', '导出记录', Icons.file_download_outlined),
                            ('data_management', '数据管理', Icons.folder_outlined),
                          ]) ...[
                            item(entry.$1, entry.$2, entry.$3),
                            SizedBox(height: short ? 6 : 11),
                          ],
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SizedBox(height: short ? 12 : 35),
                    item('settings', '设置', Icons.settings_outlined),
                    SizedBox(height: short ? 19 : 44),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!mini) ...[
                          const SizedBox(width: 24),
                          Expanded(
                            child: Text(
                              _version,
                              style: const TextStyle(
                                fontSize: 12,
                                color: DustoriaColors.muted,
                              ),
                            ),
                          ),
                        ],
                        IconButton(
                          tooltip: compact ? '展开导航 $_version' : '折叠导航',
                          onPressed: () => setState(() => manual = !compact),
                          icon: Icon(
                            compact ? Icons.chevron_right : Icons.chevron_left,
                          ),
                          style: IconButton.styleFrom(
                            side: const BorderSide(color: Color(0x44f9dab2)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        if (!mini) const SizedBox(width: 16),
                      ],
                    ),
                    SizedBox(height: short ? 12 : 22),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
