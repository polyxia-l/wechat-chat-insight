# Dustoria Starry｜忆尘星空主题本地交付

2026-12-25 · M4.6 报告端 · 待用户验收

## 本地使用

从 m3 运行 build/windows/x64/runner/Release/echotrace.exe，进入「群聊年报」，选择群聊、区间、封面与章节，生成新报告。旧版 Debug 窗口如仍在运行，注意区分。也可直接打开 prototype/report-web/sample.html 查看虚构数据，index.html 另含演示设置。

## 工程保护与方法

- 基线为 feature/m4-5-report-polish，HEAD 2fc259135b2584301888598ada011a1c9b8e176d。开始前保留已有桌面改造及未跟踪资源，按工作树文件 SHA-256 与本轮前副本对照。结束时 Git 短状态有 45 个已修改条目、6 个未跟踪条目（目录折叠，包含此前工作）。暂存区为空，未切分支、提交、推送或发布。
- 读取 frontend-skill，应用于构图、色板和响应式；读取 wechat-report-design 及配套约束，保留报告数据契约和已验收交互。读取 playwright-interactive，按其真实浏览器、截图与交互检查流程执行。内置 Node REPL 启动报系统错误 3，改用工程已安装的 Playwright 和本机 Chrome 运行本地脚本。未安装外部字体、插件或前端框架。
- 本地对照、脚本、日志和截图在工作树同级的 LocalReports/StarryV2。该目录含私人数据，不可公开或整体分享。交付文件中不列群标识、头像内容和聊天记录。

## 单主题与历史行为

ReportTheme 只有 starry。原 light、dark、ocean、缺省、null 和未知字符串读取为 starry；非法类型和未知协议版本仍拒绝。保留 schema 1.0，预设正常保存时写新值，不启动批量迁移。自定义范围沿用原文档字段。GroupHtml.build 浅拷贝后规范化主题，历史 HTML 原件仍显示自身内嵌样式，用报告库重新导出才采用新主题，未写回旧文件。

Flutter 配置页显示唯一主题，保留经典、居中、色带。原 Logo 派生图、现有独立星空背景、金色飞机 SVG、ECharts 及许可均在本地打包。三种构建分别为 node bundle.mjs、附加 --clean、附加 --template。保留 CSP、占位符和原有转义方式。

## 外观与功能保护

封面采用深蓝云山、金色航迹、暖白标题与细金边入口。全屏点击保持原监听。目录沿用拨雾、解锁及返回；章节调整外围阅读遮罩、色板、标题和页脚；感谢页保留信件、落款、飞行折纸、三个出口。热力图亮度分五档，趋势与日历柱使用独立强调色。印刷样式复用内嵌背景、字标和同一色板，不改分页、导出尺寸或分片算法。

规范引用章节宽度 1040，原样式层叠后在 1366×768 实测为 1000。按模块保护要求沿用实际宽度。前后 article 尺寸依次为总量 1000×379、趋势 1000×396、榜单 1000×451、日历 1000×350、关键词 1000×360。before 和 after 下 layout.json 完全相同，记录非头像、非 SVG 的标签及类序列、容器尺寸及条宽。此对照不代表像素完全一致。事件和动画时序另以源代码及正常、减弱动效两种流程核对，未给总量或榜单添加新入场动画。

## 榜单与隐私

按原 Top N 排序取成员稳定 ID，调用 getAvatarUrls 分批查找键，只读 CachedNetworkImage 已有缓存。无昵称匹配，不下载头像。限制源文件 4 MiB、800 万像素；本地等比方裁并重编码 96×96 JPEG，移除来源元信息。投影到报告前移除 ID，同一缩略图只存入 ranking.data.avatars 一次，item.avatar 指向下标。未附图时兼容原数据。匿名、缺失、不可读、损坏等回退为默认人像，未识别总量仍单独统计。头像替代数字，前三名仅有金边。静态排版等候图片解码，失效移除图片层。报告含昵称、头像及统计，分享前请审阅。

## 实测记录

|核验|结果|
|---|---|
|Windows|flutter build windows --release --no-pub 成功，已启动并检查「忆尘 Dustoria」窗口响应。运行目录中的模板与工程 SHA-256 一致。未制作安装包。|
|分析与回归|目标 Dart 分析无问题。outputs.log 中 24 项通过，含预设读写、旧文档重建、模块组合与顺序、日期边界、编辑器拖动、历史、离线导出、缓存与重名成员等。hd2.log 中另一次互补倍率测试 2 项通过。首次并行高清测试因 sqlite3.dll 被占用，待上一进程结束后串行通过。|
|Chrome 离线|三种封面、双击进入、五个气泡、五章返回、趋势切换、日历选择、关键词交互、榜单展开收起、滚动、信件与三个出口走通。另测正常动效单章、拖动、历史前进后退、触摸模拟、损坏及匿名头像。浏览器检查未发现外部请求。|
|响应式|320×568、390×844、780×900、781×900、844×390、1366×768、1920×1080。三封面使用长群名及标题、空副标题、跨年日期，检查横向越界和入口裁切，榜单展开正常。为浏览器模拟视口，未做多台真机验收。|
|真实样本|对一份本地群聊备份生成匿名化展示名的报告，保留统计及头像。测试进程以本机缓存索引和文件读取回调替代原生路径插件，实际关联到 1 张头像。核对日计数及成员汇总、缓存和重新扫描、历史摘要，再生成 HTML、18 页 PDF、整图及单榜 PNG。移动副本断网展开榜单，确认头像解码宽度 96；PDF 检出 96×96 头像，整图及单榜像素抽查一致。|
|示例输出|13 页 PDF 无空白文本页，检查榜单页。初版 PDF 默认头像缺图，改为 CSS 渐变轮廓后已复核。整图 794×13201 和 1588×26402。五个模块各输出 794、1588 两种宽度，检查尺寸、无透明通道及分片边缘抽样，未见整行白缝或内存失败。|

### 证据索引

相对 LocalReports/StarryV2，演示截图见 after/ 下 classic、centered、stripe、contents、total、trend、ranking、expanded、calendar、keywords、thanks、motion、phone-ranking 等 PNG。output-pdf.png 为实际 PDF 第 4 页渲染，long.png 为浏览器打开导出长图的截图，outputs/annual.html、annual.pdf、annual.png 为完整示例，hd/ 下有另一倍率。私人榜单截图 checked-ranking-view.png 只供本机查看。

## 限制与待验收

- 只显示本机已有且能可靠映射的图片。未缓存成员不联网补图。真实样本仅一次缓存命中，多人重名对应关系以合成测试覆盖。没有在桌面逐项手动操作真实群聊，实际桌面缓存插件命中率仍待用户确认。
- 真实导出走 Dart 服务与本地浏览器。未逐页逐像素人工验收所有文件、全部系统字体回退或每种底色的对比度；导航长按阈值以原实现保留。旧 HTML 不自动换肤。
- 本地测试过程曾产生多份私有输出，均在工作树之外。未对微信数据库、解密、统计、历史数据或 M5 作开发改动。

## 本轮文件清单

服务层负责配置兼容、头像缓存和安全投影，配置页负责固定主题、预览与生成调用。report-web 包含样式、SVG、数据样例、交互入口、打印与离线包。assets/group_report.html 是产出的正式模板。test 下为回归与头像测试。按本轮开始前的工作树对比，共 24 个文件（含本文档）。

- assets/group_report.html
- docs/brand/Dustoria_Starry_Report_Theme_Delivery.md
- lib/pages/group_year_page.dart
- lib/services/group_html.dart
- lib/services/report_avatars.dart
- lib/services/report_config.dart
- prototype/report-web/bundle.mjs
- prototype/report-web/data/demo-report.json
- prototype/report-web/data/ranges.json
- prototype/report-web/index.html
- prototype/report-web/journey.css
- prototype/report-web/journey.js
- prototype/report-web/landscape.svg
- prototype/report-web/preview.js
- prototype/report-web/print.js
- prototype/report-web/report.css
- prototype/report-web/report.js
- prototype/report-web/sample.html
- test/group_html_test.dart
- test/report_avatars_test.dart
- test/report_boundaries_test.dart
- test/report_config_test.dart
- test/report_editor_test.dart
- test/report_history_test.dart
