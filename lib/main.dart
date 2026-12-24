import 'widgets/dustoria.dart';
// 应用入口：处理 CLI 导出参数，创建全局 AppState 并启动 UI
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'cli/cli_export_runner.dart';
import 'providers/app_state.dart';
import 'pages/home_page.dart';
import 'services/config_service.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    unawaited(ConfigService().markLaunchCrashed());
  };

  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    unawaited(ConfigService().markLaunchCrashed());
    return false;
  };

  final cliRunner = CliExportRunner();
  final cliExitCode = await cliRunner.tryHandle(args);
  if (cliExitCode != null) {
    exit(cliExitCode);
  }

  runApp(const EchoTraceApp());
}

class EchoTraceApp extends StatelessWidget {
  const EchoTraceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final appState = AppState();
        // 异步初始化，避免阻塞界面渲染
        appState.initialize();
        return appState;
      },
      child: MaterialApp(
        title: '忆尘 Dustoria',
        debugShowCheckedModeBanner: false,
        theme: DustoriaColors.theme(),
        themeMode: ThemeMode.dark,
        home: const HomePage(),
      ),
    );
  }
}
