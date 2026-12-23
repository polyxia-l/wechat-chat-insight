# M4-4 独立 HTML 报告生成引擎交付说明

基线为 M4-3 Extra 的 93af835dd77367b890f3d8056bea590d5005f371。开发分支 feature/m4-4-html-report-engine。以下示例仅用于说明字段，不包含用户数据。

## 1. 技术架构

群聊年报编辑器 → ReportConfig 快照 → GroupReportCache → 后台 Isolate 只读连接当前备份 → DatabaseService.annualRows → GroupYear.add → ReportConfig.assemble → GroupHtml.document → GroupHtml.build → 本地文件。

复用现有个人和双人报告之外的群聊入口。assets/group_report.html 由已验收的 Extra 源文件生成，使用原有气泡、独立场景、云雾揭晓、返回和信件动画。每次仅挂载一个场景。

## 2. 接口与版本

M3 方案和导出文档各有独立职责。ReportConfig.toJson 仍使用 modules、parameters 并交给 ReportPresets 保存。交付的 HTML 只嵌入 assemble 结果的展示字段，读取 script#report。UTF-8，schema_version 固定字符串 1.0。下面是一个合法的单日、单模块空报告。

~~~json
{
  "schema_version":"1.0",
  "group":"示例群",
  "range":{"start":"2024-02-29","end":"2024-02-29"},
  "timezone":"local",
  "generated_at":"2024-03-01T10:00:00.000",
  "title":"群聊时光报告",
  "subtitle":"这段时间，我们的群聊时光",
  "theme":"light",
  "cover":"classic",
  "sections":[{"id":"total","config":{"show_types":true},"data":{"count":0,"daily":0.0,"monthly":0.0,"active":0,"types":{}}}],
  "notifications":0,
  "duplicates":0
}
~~~

## 3. 字段规范

- 根对象必填 schema_version、group 展示名、timezone（local）、generated_at 本地时间、title、subtitle、theme（light/dark/ocean）、cover（classic/centered/stripe）、sections、notifications 与 duplicates。完整自然年使用整数 year，其余使用首尾均包含的 range（YYYY-MM-DD），二者互斥。
- sections 是有序非空数组。每项含唯一 id、config、data。数组位置决定编号。仅启用项参与目录和信件解锁。
- total 配置 show_types。count 消息数、active 活跃日数为非负整数。daily、monthly 为非负均值。可选 types 从字符串类型码映射到条数，关闭时删除。
- trend 与 calendar 配置 unit。data.unit 与之相同，values 为该粒度的非负整数数组，series 是其余可选粒度到数组的映射。两者均含 month、week、day，趋势另有 hour（0–23），日历另有 weekday（周一至周日）。从范围首桶起连续排列。
- ranking 配置 top_n（1–1000）。top 为请求上限，items 按 M2 顺序包含 name、count、share（0–1）。others 表示其他成员消息量，other_members 表示榜外人数，unknown 表示未识别消息数。
- keywords 配置 limit（1–200）、stopwords（builtin）。data.limit 和有序 items，每项含 word、count、weight（相对最高频率）。用户排除词仅在本地生效。
- 不支持的版本、重复或空选择、非法参数由配置层拒绝。标题和副标题留空使用默认文案。成员无昵称或回退到内部标识时使用顺序代号。无消息返回零值和空榜，缺少数据时展示空态，不补造词频或成员。缺少附加序列时仅提供现有粒度。正式入口接受内部构造的对象，不提供任意 JSON 导入。

## 4. M2 接入

lib/services/database_service.dart 在现有 annualRows 增加可选起止日，沿用群专属表、只读分片、Name2Id 和游标分页。lib/services/group_year.dart 沿用服务器 ID 和分片本地 ID 去重、通知分离、成员核对、词典匹配与停用词。缓存保留各桶、成员和词频，先按 M2 分词再按用户排除词过滤。展示层只做格式和绘图。

## 5. M3 接入

lib/services/report_config.dart 复用参数校验、SharedPreferences 方案库和 assemble。现有保存、复制、设默认、恢复、排序、开关和主题入口保留。取榜上限和启用项在组装时按最新配置投影。群聊与日期仍是本次查询条件，不写入原方案。

## 6. 日期范围

使用设备本地日历日。查询条件为开始日零点及之后、结束日次日零点之前，时间戳单位为秒。先解析本地年月日，再以 UTC 同名日期计算日序以规避夏令时长度差，不转移消息所属时区。周一分周，首尾周只计范围内消息。日均除以含首尾的日历日数，月均除以覆盖的不同自然月数。零消息日/月参与分母。部分月份只取实际覆盖的消息。日期选择器范围 2011 至 2100。

## 7. 缓存与刷新

lib/services/group_html.dart 中的 GroupReportCache 仅保留当前编辑页最近一组汇总。键含算法版本、连接路径、群、起止日期、本地时差和备份目录内 DB/WAL 文件大小及修改时间。扫描前后检查一致性。未分词时首次启用关键词需要补扫。TOP N、粒度、排除词、排序及外观由现有汇总投影。昵称按扫描批次和成员复用。离开编辑页释放缓存，不写聊天正文或明文缓存文件。

相同时间戳及大小的替换可能不会自动发现。备份更新后可用「刷新统计」或「重新统计并覆盖」强制重读。更新限于现有备份，不执行微信同步或重新解密。

## 8. 模板与注入

在 prototype/report-web 执行 npm ci 后运行 node bundle.mjs --template 可重新生成已纳入 Flutter assets 的模板。模板不读取样例 JSON，不含开发设置。嵌入 CSS、SVG、JavaScript、ECharts 和许可声明。GroupHtml.build 用 jsonEncode 后转义尖括号、&、U+2028/U+2029，再替换唯一数据占位符。前端对动态文本转义或使用 textContent。保留原 CSP。

## 9. 离线阅读

复制单个 .html 文件即可双击打开，无需 Flutter、HTTP、微信、网络或额外资源。点击气泡自动揭晓进入，返回保留进度，全部启用模块揭晓后可读信。刷新重置阅读状态。

## 10. 文件与更新

选择位置后首次保存独占创建文件，已有文件需确认。覆盖先在同目录临时写入，再重命名替换。支持打开、另存、强制重算覆盖及当前编辑页最近十条导出路径。结束本次编辑后仍可在文件管理器中保存和打开成品。

## 11. Flutter 使用

启动 Windows Debug 版本，进入「群聊年报」。在设置中连接已有本地备份，加载群聊并选择一项，选择年份或自定义日期，配置模块和参数，按需统计预览，点「生成 HTML 报告」。选择保存位置，成功后使用「打开报告」。耗时扫描运行于独立 Isolate，页面展示进度和错误。未选群聊时生成按钮禁用。

## 12. 隐私

本轮验证用群名和成员代号替代真实名称。正式编辑器导出可含群名、昵称、标题和高频词。导出文件未加密，关键词也可能敏感，分享前务必审阅。未导出原始消息对象、内部成员 ID、数据库路径、密钥或排除词列表。真实文件、截图、检查脚本和日志均在仓库外。原型 JSON 仍仅用于开发预览。

## 13. 实际验证

- flutter test --no-pub，33 项通过。覆盖 M2 群隔离、去重、分词、M3 方案保存重载及编辑器、新增闰年、跨年、周一边界、末秒、空态、特殊字符、改主题标题顺序与 TOP N、模拟新增消息后重新扫描、独占新建及覆盖。
- 对修改的编辑器、统计类、配置类、HTML 服务及新增测试运行 dart analyze，无诊断。flutter build windows --debug --no-pub 成功，已确认 Windows 窗口、加载群聊和生成入口，桌面资源模板校验一致。
- 本机真实备份只读生成一份 2026 报告。按最近会话顺序选择有可展示数据的群。第二次遍历核对每日计数及成员计数，检查关键词非空、缓存命中和强制刷新。报告由本地验证入口调用与桌面相同的 Dart 引擎生成。
- Edge 断网上下文实测五个场景、两组粒度切换、关键词明细、浏览器后退、解锁及读信。没有检测到外部 HTTP 请求或 JavaScript 异常。

## 14. 限制

未通过真实桌面文件对话框逐项演练另存、取消和覆盖。文件行为已通过临时文件测试。未改动真实备份以制造更新。未人工复核每个词的语义、验证所有浏览器或实体手机。未加入永久历史库、实时同步、云服务或 M4-5 功能。
