import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'group_year.dart';

enum CoverStyle { classic, centered, stripe }

enum ReportTheme {
  starry;

  // Legacy presets keep all non-theme fields. Never rewrite storage on read.
  static ReportTheme parse(Object? id) {
    if (id != null && id is! String) {
      throw const FormatException('报告主题格式错误');
    }
    return starry;
  }
}

class ReportConfig {
  final List<YearModule> order;
  final String title, subtitle;
  final CoverStyle cover;
  final ReportTheme theme;
  final Bucket trend, heat;
  final int top, wordLimit;
  final bool showTypes;
  final Set<String> exclusions;

  ReportConfig({
    Iterable<YearModule> modules = YearModule.values,
    this.title = '',
    this.subtitle = '',
    this.cover = CoverStyle.classic,
    this.theme = ReportTheme.starry,
    this.trend = Bucket.month,
    this.heat = Bucket.day,
    this.top = 10,
    this.wordLimit = 30,
    this.showTypes = true,
    Iterable<String> excluded = const [],
  }) : order = List.unmodifiable(modules),
       exclusions = Set.unmodifiable(
         excluded.map((s) => s.trim()).where((s) => s.isNotEmpty),
       ) {
    if (order.isEmpty || order.toSet().length != order.length) {
      throw const FormatException('请至少选择一个章节，章节不能重复');
    }
    if (top < 1 || top > 1000) throw const FormatException('成员排名请输入 1–1000');
    if (wordLimit < 1 || wordLimit > 200) {
      throw const FormatException('关键词数量请输入 1–200');
    }
    if (trend == Bucket.weekday || heat == Bucket.hour) {
      throw const FormatException('无效统计维度');
    }
  }

  String heading(String group, int year) =>
      title.trim().isEmpty ? '${group.trim()} $year 年度群聊报告' : title.trim();
  String get description =>
      subtitle.trim().isEmpty ? '这一年，我们的群聊时光' : subtitle.trim();
  Map<String, Object> params(YearModule module) => switch (module) {
    YearModule.total => {'show_types': showTypes},
    YearModule.trend => {'unit': trend.name},
    YearModule.calendar => {'unit': heat.name},
    YearModule.ranking => {'top_n': top},
    YearModule.keywords => {
      'limit': wordLimit,
      'excluded': exclusions.toList(),
      'stopwords': 'builtin',
    },
  };

  Map<String, Object> toJson() => {
    'schema_version': '1.0',
    'title': title,
    'subtitle': subtitle,
    'cover': cover.name,
    'theme': theme.name,
    'modules': order.map((m) => m.name).toList(),
    'parameters': {for (final m in YearModule.values) m.name: params(m)},
  };

  factory ReportConfig.fromJson(Map<String, dynamic> json) {
    if (json['schema_version'] != '1.0') {
      throw const FormatException('无法读取此版本的报告配置');
    }
    final p = json['parameters'] as Map;
    return ReportConfig(
      modules: (json['modules'] as List).cast<String>().map(
        YearModule.values.byName,
      ),
      title: json['title'] ?? '',
      subtitle: json['subtitle'] ?? '',
      cover: CoverStyle.values.byName(json['cover'] ?? 'classic'),
      theme: ReportTheme.parse(json['theme']),
      top: p['ranking']?['top_n'] ?? 10,
      wordLimit: p['keywords']?['limit'] ?? 30,
      showTypes: p['total']?['show_types'] ?? true,
      excluded: (p['keywords']?['excluded'] as List? ?? []).cast<String>(),
      trend: Bucket.values.byName(p['trend']?['unit'] ?? 'month'),
      heat: Bucket.values.byName(p['calendar']?['unit'] ?? 'day'),
    );
  }

  GroupYear engine(String room, int year, Set<String> dictionary) => GroupYear(
    room,
    year,
    order.toSet(),
    top: top,
    dictionary: dictionary,
    excluded: exclusions,
  );

  Map<String, dynamic> assemble(
    GroupYear data,
    String group,
    Map<String, String> names,
  ) {
    final raw = data.result(
      enabled: order.toSet(),
      takeMembers: top,
      trend: trend,
      heat: heat,
      wordLimit: wordLimit,
    );
    final sections = <Map<String, Object>>[];
    for (final m in order) {
      final payload = Map<String, dynamic>.from(raw[m.name] as Map);
      if (m == YearModule.total && !showTypes) payload.remove('types');
      if (m == YearModule.ranking) {
        for (final item in payload['items'] as List) {
          item['name'] = names[item['id']] ?? item['id'];
        }
        payload['unknown'] = data.unknown;
      }
      sections.add({'id': m.name, 'config': params(m), 'data': payload});
    }
    return {
      'schema_version': '1.0',
      'group': group,
      'year': data.year,
      'timezone': 'local',
      'title': heading(group, data.year),
      'subtitle': description,
      'cover': cover.name,
      'theme': theme.name,
      'sections': sections,
      'notifications': data.notifications,
      'duplicates': data.duplicates,
    };
  }
}

/// Store one versioned snapshot so the default cannot outlive its preset.
class ReportPresets {
  static const key = 'group_year_presets_v1';
  final Map<String, ReportConfig> plans;
  final String? primary;
  ReportPresets([Map<String, ReportConfig> entries = const {}, this.primary])
    : plans = Map.unmodifiable(entries);
  static Future<ReportPresets> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(key);
    if (value == null) return ReportPresets();
    final json = jsonDecode(value);
    if (json['version'] != 1) throw const FormatException('不支持此方案库版本');
    final plans = (json['plans'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, ReportConfig.fromJson(v)),
    );
    return ReportPresets(plans, json['primary']);
  }

  Future<ReportPresets> save(
    String name,
    ReportConfig config, {
    bool replace = false,
  }) {
    if (name.trim().isEmpty || (!replace && plans.containsKey(name.trim()))) {
      throw const FormatException('请填写未使用的方案名称');
    }
    return ReportPresets({...plans, name.trim(): config}, primary).persist();
  }

  Future<ReportPresets> remove(String name) => ReportPresets(
    {...plans}..remove(name),
    primary == name ? null : primary,
  ).persist();
  Future<ReportPresets> setDefault(String name) {
    if (!plans.containsKey(name)) throw const FormatException('方案不存在');
    return ReportPresets(plans, name).persist();
  }

  Future<ReportPresets> persist() async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(
      key,
      jsonEncode({'version': 1, 'primary': primary, 'plans': plans}),
    );
    if (!ok) throw StateError('方案保存失败');
    return this;
  }
}
