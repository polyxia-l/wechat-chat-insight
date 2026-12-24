import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:echotrace/services/group_html.dart';
import 'package:echotrace/services/report_export.dart';
import 'package:image/image.dart' as img;

class LocalBrowser extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('cancel before start preserves output', () async {
    final job = ReportExport()..cancel();
    await expectLater(
      job.save(html: '', layout: '', target: 'unused.png', progress: (_) {}),
      throwsStateError,
    );
  });
  test(
    'offline Chromium PDF and segmented PNG from one fixture',
    () async {
      final data =
          jsonDecode(
                await File(
                  'prototype/report-web/data/demo-report.json',
                ).readAsString(),
              )
              as Map<String, dynamic>;
      final html = await GroupHtml.build(data);
      final layout = await rootBundle.loadString(
        'prototype/report-web/print.js',
      );
      final folder = Platform.environment['ECHO_SAMPLES'] == null
          ? await Directory.systemTemp.createTemp('report-test-')
          : await Directory(
              Platform.environment['ECHO_SAMPLES']!,
            ).create(recursive: true);
      if (Platform.environment['ECHO_SAMPLES'] == null) {
        addTearDown(() => folder.delete(recursive: true));
      }
      final dir = folder.path;
      await GroupHtml.save('$dir/annual.html', html);
      for (final f in [
        'annual.pdf',
        'annual.png',
        for (final item in data['sections']) item['id'] + '.png',
      ]) {
        final module = f.startsWith('annual') ? null : f.split('.').first;
        final file = File('$dir/$f');
        await HttpOverrides.runWithHttpOverrides(
          () => ReportExport().save(
            html: html,
            layout: layout,
            target: file.path,
            module: module,
            hd: module == 'total',
            progress: print,
          ),
          LocalBrowser(),
        );
        expect(await file.length(), greaterThan(2048));
        if (module != null) {
          final image = img.decodePng(await file.readAsBytes())!;
          expect(image.width, module == 'total' ? 1588 : 794);
        }
      }
    },
    skip:
        !Platform.isWindows || Platform.environment['ECHO_BROWSER_TEST'] != '1',
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
