import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:echotrace/services/report_config.dart';
import 'package:echotrace/services/group_year.dart';
import 'package:echotrace/models/message.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'theme migration changes only the theme and leaves source untouched',
    () {
      final expected = ReportConfig(
        title: '星空',
        subtitle: '回忆',
        cover: CoverStyle.centered,
        modules: YearModule.values.reversed,
        top: 17,
        trend: Bucket.hour,
        excluded: ['例'],
      ).toJson();
      for (final value in [
        'light',
        'dark',
        'ocean',
        'starry',
        'unrecognized',
        null,
      ]) {
        final preset = {...expected, 'theme': value};
        expect(ReportConfig.fromJson(preset).toJson(), expected);
        expect(preset['theme'], value);
      }
      expect(
        () => ReportConfig.fromJson({...expected, 'theme': 42}),
        throwsFormatException,
      );
    },
  );
  test('each choice, all combinations and reversed order reach output', () {
    for (int mask = 1; mask < 32; mask++) {
      final modules = YearModule.values.reversed
          .where((m) => mask & (1 << m.index) != 0)
          .toList();
      final c = ReportConfig(modules: modules);
      final output = c.assemble(
        c.engine('sample@chatroom', 2024, {}),
        '读书会',
        {},
      );
      expect(
        (output['sections'] as List).map((s) => s['id']),
        modules.map((m) => m.name),
      );
      expect(output['title'], '读书会 2024 年度群聊报告');
      expect(jsonDecode(jsonEncode(output)), output);
    }
  });
  test('validate versions, dimensions, limits and empty selection', () {
    for (final action in [
      () => ReportConfig(modules: []),
      () => ReportConfig(top: 0),
      () => ReportConfig(wordLimit: 201),
      () => ReportConfig(heat: Bucket.hour),
      () => ReportConfig(trend: Bucket.weekday),
      () => ReportConfig(modules: [YearModule.total, YearModule.total]),
      () => ReportConfig.fromJson({'schema_version': '2.0'}),
    ]) {
      expect(action, throwsFormatException);
    }
    final old = ReportConfig().toJson()..remove('theme');
    expect(ReportConfig.fromJson(old).theme, ReportTheme.starry);
  });
  test('stored parameters drive actual M2 results and cover', () async {
    final config = ReportConfig(
      title: '春天',
      subtitle: '相聚',
      cover: CoverStyle.stripe,
      theme: ReportTheme.starry,
      modules: YearModule.values.reversed,
      top: 1,
      wordLimit: 1,
      excluded: ['花园'],
      trend: Bucket.hour,
      heat: Bucket.weekday,
      showTypes: false,
    );
    await ReportPresets().save('周报', config);
    final c = (await ReportPresets.load()).plans['周报']!;
    expect(c.toJson(), config.toJson());
    final data = c.engine('sample@chatroom', 2024, {'花园', '梦想'});
    for (int i = 1; i <= 2; i++) {
      data.add(
        data.room,
        'a',
        Message.fromMap({
          'local_id': i,
          'sender_username': 'member$i',
          'local_type': 1,
          'message_content': '花园 梦想',
          'create_time': DateTime(2024).millisecondsSinceEpoch ~/ 1000,
        }),
      );
    }
    final report = c.assemble(data, '读书会', {'member1': '甲'});
    expect(report['theme'], 'starry');
    expect(report['cover'], 'stripe');
    expect(report['title'], '春天');
    expect(report['subtitle'], '相聚');
    final s = report['sections'];
    expect(s[0]['data']['items'].single['word'], '梦想');
    expect(s[1]['data']['values'].length, 7);
    expect(s[2]['data']['items'].single['name'], '甲');
    expect(s[3]['data']['values'].length, 24);
    expect(s[4]['data'].containsKey('types'), false);
  });
  test('copy, update, default, delete and reload', () async {
    var store = await ReportPresets().save('A', ReportConfig());
    store = await store.save('B', store.plans['A']!);
    store = await store.setDefault('B');
    store = await store.save('A', ReportConfig(top: 22), replace: true);
    expect((await ReportPresets.load()).primary, 'B');
    expect(store.plans['B']!.top, 10);
    expect(() => store.save('B', ReportConfig()), throwsFormatException);
    await store.remove('B');
    final restored = await ReportPresets.load();
    expect(restored.primary, isNull);
    expect(restored.plans['A']!.top, 22);
  });
}
