import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:echotrace/services/database_service.dart';
import 'package:echotrace/services/logger_service.dart';
import 'package:echotrace/models/chat_session.dart';
import 'package:echotrace/providers/app_state.dart';
import 'package:echotrace/pages/home_page.dart';
import 'package:echotrace/widgets/sidebar.dart';
import 'package:echotrace/widgets/dustoria.dart';
import 'package:echotrace/widgets/chat_session_item.dart';

class _Local extends DatabaseService {
  int reads = 0;
  @override
  bool get isConnected => true;
  @override
  Future<List<ChatSession>> getSessions({int? limit}) async {
    reads++;
    return [
      for (int i = 0; i < 12; i++)
        ChatSession.fromMap({
          'username': 'fixture$i@chatroom',
          'last_timestamp': 1701000000,
          'summary': '超长摘要🌙' * 32,
        })..displayName = "阅读小组$i${' abc 测试' * 10}",
    ];
  }
}

class _State extends AppState {
  final _local = _Local();
  @override
  _Local get databaseService => _local;
  @override
  bool get isConfigured => true;
  @override
  bool isAvatarCached(String username) => true;
}

void main() {
  testWidgets(
    'Desktop shell preserves session search and density across widths and DPI',
    (t) async {
      SharedPreferences.setMockInitialValues({'privacy_accepted': true});
      PackageInfo.setMockInitialValues(
        appName: 'Dustoria',
        packageName: 'echotrace',
        version: '3.1.0',
        buildNumber: '1',
        buildSignature: '',
      );
      logger.enableIsolateMode();
      final state = _State()..setCurrentPage('chat');
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: DustoriaColors.theme(),
            home: const HomePage(),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final size in const [
        Size(1920, 1080),
        Size(1600, 900),
        Size(1366, 768),
        Size(1280, 720),
        Size(1278, 692),
        Size(1100, 680),
        Size(960, 600),
        Size(800, 600),
      ]) {
        for (final ratio in [1.0, 1.25, 1.5]) {
          t.view.devicePixelRatio = ratio;
          t.view.physicalSize = size * ratio;
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          final nav = size.width >= 1600
              ? 240
              : size.width >= 1200
              ? 224
              : size.width >= 1040
              ? 200
              : 72;
          final list = size.width >= 1600
              ? 336
              : size.width >= 1200
              ? 304
              : size.width >= 1040
              ? 288
              : size.width >= 900
              ? 272
              : 248;
          expect(t.getSize(find.byType(Sidebar)).width, nav);
          expect(t.getTopLeft(find.byType(DustoriaScene)).dx, nav + list);
          expect(t.getSize(find.byType(ChatSessionItem).first).height, 80);
          expect(t.getSize(find.byType(CircleAvatar).first).width, 48);
        }
      }
      expect(state.databaseService.reads, 1);
      await t.tap(find.byTooltip('搜索'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'nonexistent');
      await t.pump(const Duration(milliseconds: 250));
      await t.pumpAndSettle();
      expect(find.byType(ChatSessionItem), findsNothing);
      await t.tap(find.byTooltip('关闭搜索'));
      await t.pumpAndSettle();
      expect(find.byType(ChatSessionItem), findsWidgets);
      await t.tap(find.byTooltip('刷新'));
      await t.pumpAndSettle();
      expect(state.databaseService.reads, 2);
      await t.tap(find.byIcon(Icons.chevron_right));
      await t.pumpAndSettle();
      expect(t.getSize(find.byType(Sidebar)).width, 200);
      await t.tap(find.byIcon(Icons.chevron_left));
      await t.pumpAndSettle();
      expect(t.getSize(find.byType(Sidebar)).width, 72);
    },
  );
}
