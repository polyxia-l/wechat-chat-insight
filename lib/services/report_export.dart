import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'report_file.dart';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:archive/archive.dart' show getCrc32;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Render only fresh HTML from the bundled template, never execute a selected file.
class ReportExport {
  bool cancelled = false;
  Process? _proc;
  WebSocket? _ws;
  int _seq = 0;
  final _pending = <int, Completer<Map>>{};
  void cancel() {
    cancelled = true;
    _proc?.kill();
  }

  void _check() {
    if (cancelled) throw StateError('已取消导出');
  }

  static String browserPath() {
    for (final key in ['ProgramFiles', 'ProgramFiles(x86)', 'LOCALAPPDATA']) {
      final dir = Platform.environment[key];
      if (dir == null) continue;
      for (final name in [
        r'Microsoft\Edge\Application\msedge.exe',
        r'Google\Chrome\Application\chrome.exe',
      ]) {
        final path = p.join(dir, name);
        if (File(path).existsSync()) return path;
      }
    }
    throw StateError('未找到浏览器，请安装 Chrome 或 Edge 到默认目录。');
  }

  Future<Map> _call(String method, [Map params = const {}]) async {
    _check();
    final id = ++_seq;
    final reply = Completer<Map>();
    _pending[id] = reply;
    _ws!.add(jsonEncode({'id': id, 'method': method, 'params': params}));
    try {
      final msg = await reply.future.timeout(const Duration(seconds: 90));
      if (msg['error'] != null) {
        throw StateError('浏览器无法完成 $method，请更新浏览器或缩短报告。');
      }
      return msg['result'] as Map;
    } finally {
      _pending.remove(id);
    }
  }

  Future<void> _launch(String profile, String browser) async {
    final proc = _proc = await Process.start(browser, [
      '--headless=new',
      '--no-first-run',
      '--no-default-browser-check',
      '--disable-extensions',
      '--disable-background-networking',
      '--disable-sync',
      '--disable-component-update',
      '--disable-breakpad',
      '--disable-crash-reporter',
      '--no-proxy-server',
      '--host-resolver-rules=MAP * ~NOTFOUND',
      '--user-data-dir=$profile',
      '--remote-debugging-address=127.0.0.1',
      '--remote-debugging-port=0',
      'about:blank',
    ]);
    unawaited(proc.stdout.drain<void>());
    unawaited(proc.stderr.drain<void>());
    final portFile = File(p.join(profile, 'DevToolsActivePort'));
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    client.findProxy = (_) => 'DIRECT';
    try {
      for (int i = 0; i < 120; i++) {
        _check();
        await Future<void>.delayed(const Duration(milliseconds: 125));
        if (!await portFile.exists()) continue;
        final port = int.tryParse(
          (await portFile.readAsString()).split('\n').first.trim(),
        );
        if (port == null) continue;
        final req = await client.getUrl(
          Uri.parse('http://127.0.0.1:$port/json/list'),
        );
        req.followRedirects = false;
        final pages =
            jsonDecode(await (await req.close()).transform(utf8.decoder).join())
                as List;
        final page = pages
            .where((v) => v['type'] == 'page' && v['url'] == 'about:blank')
            .firstOrNull;
        if (page == null) continue;
        final id = page['id'];
        final ws = _ws = await WebSocket.connect(
          'ws://127.0.0.1:$port/devtools/page/$id',
          customClient: client,
        );
        void lost() {
          for (final c in _pending.values) {
            if (!c.isCompleted) c.completeError(StateError('浏览器连接中断，请重新导出。'));
          }
        }

        ws.listen(
          (raw) {
            final msg = jsonDecode(raw as String) as Map;
            _pending.remove(msg['id'])?.complete(msg);
          },
          onError: (Object e) => lost(),
          onDone: lost,
        );
        return;
      }
      throw StateError('浏览器启动超时，请检查本机浏览器或策略限制。');
    } finally {
      client.close();
    }
  }

  Future<void> save({
    required String html,
    required String layout,
    required String target,
    String? module,
    bool hd = false,
    bool overwrite = false,
    String? browser,
    required void Function(String) progress,
  }) async {
    _check();
    final pdf = target.toLowerCase().endsWith('.pdf');
    if (!pdf && !target.toLowerCase().endsWith('.png')) {
      throw const FormatException('请选择 PDF 或 PNG 文件');
    }
    final file = File(target);
    if (!overwrite && await file.exists()) throw StateError('文件已存在，请另存为或确认覆盖。');
    final exe = browser ?? browserPath();
    final temp = await file.parent.createTemp('.echo-output-');
    Directory? profile;
    try {
      progress('正在启动本地浏览器…');
      profile = await Directory.systemTemp.createTemp('echo-print-');
      await _launch(profile.path, exe);
      await _call('Network.enable');
      await _call('Network.setBlockedURLs', {
        'urls': ['http://*', 'https://*', 'file://*'],
      });
      await _call('Emulation.setDeviceMetricsOverride', {
        'width': 794,
        'height': 1122,
        'mobile': false,
        'deviceScaleFactor': 1,
      });
      await _call('Emulation.setEmulatedMedia', {
        'features': [
          {'name': 'prefers-reduced-motion', 'value': 'reduce'},
        ],
      });
      final frame = (await _call(
        'Page.getFrameTree',
      ))['frameTree']['frame']['id'];
      progress('正在排版并绘制图表…');
      const boot = 'render(sample)';
      final marker = html.lastIndexOf(boot);
      if (marker < 0) throw const FormatException('模板不完整，请重新安装报告资源。');
      await _call('Page.setDocumentContent', {
        'frameId': frame,
        'html': html.replaceRange(marker, marker + boot.length, ''),
      });
      final arg = jsonEncode(module);
      final result = await _call('Runtime.evaluate', {
        'expression': '($layout)($arg,$pdf)',
        'returnByValue': true,
        'awaitPromise': true,
      });
      final info = result['result']?['value'];
      if (info is! Map) {
        final message = result['exceptionDetails']?['exception']?['description']
            ?.toString()
            .split('\n')
            .first;
        throw StateError(
          message != null &&
                  message.startsWith('Error: ') &&
                  message.length < 50
              ? message.substring(7)
              : '报告排版或图表加载失败，请检查内容并重试。',
        );
      }
      final output = File(p.join(temp.path, 'result'));
      if (pdf) {
        final pages = info['pages'];
        progress('正在生成 PDF · $pages 页');
        final stream = (await _call('Page.printToPDF', {
          'printBackground': true,
          'preferCSSPageSize': true,
          'marginTop': 0,
          'marginBottom': 0,
          'marginLeft': 0,
          'marginRight': 0,
          'transferMode': 'ReturnAsStream',
        }))['stream'];
        final sink = output.openWrite();
        try {
          while (true) {
            final chunk = await _call('IO.read', {
              'handle': stream,
              'size': 524288,
            });
            sink.add(base64Decode(chunk['data']));
            await sink.flush();
            if (chunk['eof'] == true) break;
          }
        } finally {
          await sink.close();
        }
        final bytes = await output.open();
        try {
          final length = await bytes.length();
          if (length < 512 || ascii.decode(await bytes.read(5)) != '%PDF-') {
            throw StateError('PDF 文件不完整');
          }
          await bytes.setPosition(length - 128);
          if (!latin1.decode(await bytes.read(128)).contains('%%EOF')) {
            throw StateError('PDF 写入中断');
          }
        } finally {
          await bytes.close();
        }
      } else {
        final height = info['height'] as int, scale = hd ? 2 : 1;
        final out = output.openSync(mode: FileMode.write);
        try {
          final png = _Png(out, 794 * scale, height * scale);
          for (int y = 0; y < height; y += 960) {
            final rows = min(960, height - y),
                index = y ~/ 960 + 1,
                count = (height / 960).ceil();
            progress('正在拼接 PNG · $index / $count');
            final shot = await _call('Page.captureScreenshot', {
              'format': 'png',
              'captureBeyondViewport': true,
              'clip': {
                'x': 0,
                'y': y,
                'width': 794,
                'height': rows,
                'scale': scale,
              },
            });
            final pixels = await _decode(
              shot['data'],
              794 * scale,
              rows * scale,
            );
            _check();
            png.add(pixels);
          }
          png.close();
        } finally {
          out.closeSync();
        }
      }
      _check();
      await publishReport(output, target, overwrite);
    } catch (e) {
      _check();
      rethrow;
    } finally {
      try {
        if (_ws?.readyState == WebSocket.open) {
          _ws!.add('{"id":0,"method":"Browser.close"}');
        }
      } catch (_) {}
      try {
        await _ws?.close().timeout(const Duration(seconds: 1));
      } catch (_) {}
      try {
        await _proc?.exitCode.timeout(const Duration(seconds: 2));
      } catch (_) {
        _proc?.kill();
      }
      for (final dir in [temp, ?profile]) {
        for (int i = 0; i < 5; i++) {
          try {
            await dir.delete(recursive: true);
            break;
          } on FileSystemException {
            await Future<void>.delayed(const Duration(milliseconds: 200));
          }
        }
      }
    }
  }
}

// Decode only one strip in a worker. PNG Sub filter keeps scanlines independent.
Future<Uint8List> _decode(String data, int w, int h) => Isolate.run(() {
  final image = img.decodePng(base64Decode(data));
  if (image == null || image.width != w || image.height != h) {
    throw StateError('截图尺寸异常，请改用标准分辨率。');
  }
  final rgb = image.getBytes(order: img.ChannelOrder.rgb);
  final stride = w * 3;
  final filtered = Uint8List((stride + 1) * h);
  for (int i = 0; i < h; i++) {
    final pos = (stride + 1) * i;
    filtered[pos] = 1;
    for (int x = 0; x < stride; x++) {
      final n = i * stride + x;
      filtered[pos + 1 + x] = rgb[n] - (x < 3 ? 0 : rgb[n - 3]);
    }
  }
  return filtered;
});

class _Png implements Sink<List<int>> {
  final RandomAccessFile file;
  late final Sink<List<int>> compression;
  _Png(this.file, int w, int h) {
    file.writeFromSync([137, 80, 78, 71, 13, 10, 26, 10]);
    chunk('IHDR', [...number(w), ...number(h), 8, 2, 0, 0, 0]);
    compression = ZLibEncoder(level: 3).startChunkedConversion(_Chunks(this));
  }
  Uint8List number(int n) =>
      (ByteData(4)..setUint32(0, n)).buffer.asUint8List();
  void chunk(String tag, List<int> data) {
    file.writeFromSync(number(data.length));
    file.writeFromSync(ascii.encode(tag));
    file.writeFromSync(data);
    file.writeFromSync(number(getCrc32(data, getCrc32(ascii.encode(tag)))));
  }

  @override
  void add(List<int> data) => compression.add(data);
  @override
  void close() {
    compression.close();
    chunk('IEND', []);
    file.flushSync();
  }
}

class _Chunks implements Sink<List<int>> {
  final _Png png;
  _Chunks(this.png);
  @override
  void add(List<int> data) {
    if (data.isNotEmpty) png.chunk('IDAT', data);
  }

  @override
  void close() {}
}
