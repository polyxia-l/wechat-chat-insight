# M4.6 忆尘 Dustoria 本地交付

2026-12-24 · Windows Debug · 等待用户验收

## 1. 启动与范围

从 Git 根目录打开 `build/windows/x64/runner/Debug/echotrace.exe`。保留同目录的 DLL、data 等资源。默认入口仍为群聊年报，进入聊天记录且未选择会话时显示星空。设置页信息图标可打开关于对话框。沿用上游内部名称、包名及 3.1.0 版本号。没有生成安装器、快捷方式或 Release。

基线为 feature/m4-5-report-polish 的 2fc259135b2584301888598ada011a1c9b8e176d，父提交 9329e28441b2cfa35c348ed51793b42e1b278698。开始时只有用户的 Dustoria_Visual_Design_Spec.md 未跟踪，和所附副本的 SHA-256 一致。未改动该规范，未切分支、提交、推送或合并。所有本次修改保留在工作区。

## 2. 资源和主题

|资源|用途和处理|
|---|---|
|assets/brand/source/dustoria-original.webp|用户原图 308 × 250，按原字节保存，不作运行背景|
|assets/brand/logo/dustoria.png|250 × 210 透明图，以原像素减去暗底，保留月弧、沙漏、书本、飞机和轨迹。无 AI 重绘|
|assets/brand/icon/dustoria.ico|16、20、24、32、40、48、64、128、256 九档。Runner 同字节副本，原资源编号不变|
|assets/brand/desktop/night.png|独立生成的无字星空山谷图 1374 × 1145，导航低透明度复用，底部居中裁切，加载失败显示夜蓝底。没有使用会话样图作为背景|
|assets/brand/report/mark.png|宽 96 的原标志派生图，打包时转为内嵌资源，无外部请求|

参考依据为原始 Logo、星空样图、项目设计规范、既有界面及源码。当前附件未另附白色聊天页原图，参考了旧版实际界面记录。没有新增字体或运行依赖。沿用 HarmonyOS Sans SC，字标采用本机 SimSun 和 Georgia 及回退。正式发行前仍需确认字体及原图的再分发许可。

lib/widgets/dustoria.dart 集中定义 DustoriaColors、Material 3 主题、Wordmark、DustoriaMark、NightSky 和 DustoriaScene。深夜蓝用于底面和层级，暖金用于选择、操作、标题。消息语义独立，自方蓝、对方深蓝。品牌空景位于右栏，入场淡入，选中会话后移除，覆盖层仍享有原优先级。

## 3. 桌面、报告和兼容性

- Sidebar 保留七个入口、版本读取和未保存设置守卫。默认宽度 240、224、200 或 72，列表宽度 336、304、288、272 或 248。标准列表行高 80、头像直径 48，日期和摘要限宽。小于 720 的客户区提供横向滚动。窄窗手动展开仍占据布局宽度，未实现参考建议中的悬浮覆盖模式。
- 群聊年报保留原控件与预览主题，历史对话框仅换肤。分析、导出、管理、设置、时间线、欢迎页和隐私与进度层采用暗色主题或局部样式。配置键、缓存、M2/M3、解密和数据库服务不变。report_history.dart 只改格式错误提示。
- bundle.mjs 将 Logo 内嵌到品牌区，journey.js 更新标题和落款。print.js 在隐藏交互页头前复用图标，加入静态封面和章节标识。原有图表、动效、打印尺寸、分页、PNG 拼接和 HTML 注入保持原实现。旧 HTML 不会被改写。
- Windows 标题、图标、显示语言版本资源、关于信息同步。path_provider_windows 2.3.0 固定查询英文资源的 CompanyName 与 ProductName。中文 080404b0 对外显示忆尘 Dustoria，040904e4 中的存储标识保留 echotrace，防止 SharedPreferences 改目录。直接读取英文区块的工具仍可能显示旧名。读取实际生成的 EXE 验证 FileDescription 和 ProductName 为忆尘 Dustoria，InternalName 为 echotrace。

## 4. 本地回归

|检查|结果|
|---|---|
|Flutter 构建|flutter build windows --debug --no-pub 最终通过，22.5 秒。实际启动 Windows 窗口并回到聊天未选状态|
|原生操作|走访七个导航入口，检查年报、设置、关于、数据分析、导航收展、真实头像和摘要、搜索输入和关闭恢复、刷新、会话选择及工具入口。数据分析使用已有缓存，未重新分析|
|布局|test/dustoria_layout_test.dart 在真实 HomePage 组件树使用合成会话。1920×1080、1600×900、1366×768、1280×720、1278×692、1100×680、960×600、800×600 各模拟 1、1.25、1.5 像素比，共 24 组。核对列边界、长文字、行高、头像、搜索空结果、清除、刷新计数及折叠展开。未修改 Windows 系统缩放|
|报告专项|最终 22 项通过。包含原有 21 项及新增布局测试。验证合成 SQLite、配置、历史索引读写与移除、覆盖保护、取消、空值、长榜单、五张单图、PDF 及整图|
|真实备份|独立本机临时用例复用已解密备份及原服务，按最近活跃且具有有效统计的群选择完整年度，群名和成员用通用标签。getSessions、getMessages、按日与成员计数交叉校验、缓存复用与强制刷新、快照读取通过。生成真实 HTML、14 页 PDF 和 794 × 14000 PNG。未写入用户历史索引，真实关键词仍可能敏感|
|离线与视觉|Playwright 在 Edge 断网上下文检查真实 HTML 标题、图标、五个气泡、趋势图 ECharts 实例和后退。检查样例桌面与窄屏封面。样例与 M4-5 的内嵌 JSON 完全相同，PDF 仍为 13 页，长图仍为 794 × 13201，五个模块单图尺寸不变。两份 PDF 每页均有新品牌文字|
|静态检查|git diff --check 通过。变更 Dart 文件分析 0 错误、1 警告、53 条提示。analytics_page.dart 原有 onError 分支未返回列表，未擅自调整业务代码|

复现专项测试（PowerShell，在仓库根目录）

```powershell
$env:ECHO_BROWSER_TEST='1'
flutter test --no-pub -r expanded test/dustoria_layout_test.dart test/group_html_test.dart test/group_year_test.dart test/report_config_test.dart test/report_editor_test.dart test/report_history_test.dart test/report_export_test.dart test/report_boundaries_test.dart
```

## 5. 已知限制与验收建议

1. 发现原有缓存刷新用例间歇失败。首轮 20 通过、1 失败，重跑 21 通过，布局联跑时再次失败。隔离探针三轮中一轮文件大小及时间均未变，新增消息后读到 3 而非 4，另外两轮时间改变后通过。GroupReportCache 的签名使用文件大小和时间。本轮未更改该逻辑或放宽测试。更新备份后如有疑问请使用原刷新统计操作。建议另行授权处理缓存失效。
2. 启动出现原有异常退出提示，测试选择安全模式跳过启动自动连接，随后从聊天记录入口正常读取备份。未追查历史提示原因，未重新测试解密，未验证正常启动自动解密、全部媒体或批量操作、旧历史完整重建、所有模态和设置保存失败路径。
3. Windows 只实际运行在本机现有缩放下。24 组为 Flutter 布局仿真，不能替代真实多显示器、系统 DPI 和放大文字。未逐档肉眼确认任务栏图标。原标志有效宽约 216 像素，高 DPI 可能偏软，16 像素图标的书页和轨迹细节有限。背景与样图的云层、星点及流星细节有差异。
4. 真实截图和报告仅留在仓库外。涉及群名、昵称、头像、路径、统计或关键词，请勿直接公开。未修改系统配置，未上传 GitHub。

## 6. 证据位置

相对 Git 根目录为 `../LocalReports/Dustoria46/`。desktop-final.jpg 为最终主界面，collapsed.jpg 为折叠，sessions.jpg 为刷新后会话列表，selected-final.jpg 为选中会话，editor.jpg 为年报，analysis.jpg 为数据分析，settings.jpg 为设置，html.png 和 pdf.png 为虚构样例实际浏览器截图与 PDF 首页渲染。demo/ 存放虚构格式样例。private.html、private.pdf、private.png 为本地真实数据输出。其余过程截图仅供本地排查。

## 7. 本轮文件清单

M 表示已修改，A 表示新建且未暂存。规范文件不计入本轮新增。

```text
 M assets/group_report.html
 M lib/main.dart
 M lib/pages/analytics_page.dart
 M lib/pages/chat_export_page.dart
 M lib/pages/chat_page.dart
 M lib/pages/chat_timeline_page.dart
 M lib/pages/data_management_page.dart
 M lib/pages/group_chat_analysis_page.dart
 M lib/pages/group_year_page.dart
 M lib/pages/home_page.dart
 M lib/pages/report_library.dart
 M lib/pages/settings_page.dart
 M lib/pages/welcome_page.dart
 M lib/services/report_history.dart
 M lib/widgets/chat_session_item.dart
 M lib/widgets/decrypt_progress_overlay.dart
 M lib/widgets/emoji_message_widget.dart
 M lib/widgets/image_message_widget.dart
 M lib/widgets/message_bubble.dart
 M lib/widgets/privacy_agreement_dialog.dart
 M lib/widgets/sidebar.dart
 M lib/widgets/voice_message_widget.dart
 M prototype/report-web/bundle.mjs
 M prototype/report-web/index.html
 M prototype/report-web/journey.js
 M prototype/report-web/print.js
 M prototype/report-web/sample.html
 M pubspec.yaml
 M windows/runner/Runner.rc
 M windows/runner/main.cpp
 M windows/runner/resources/app_icon.ico
 A assets/brand/desktop/night.png
 A assets/brand/icon/dustoria.ico
 A assets/brand/logo/dustoria.png
 A assets/brand/report/mark.png
 A assets/brand/source/dustoria-original.webp
 A lib/widgets/dustoria.dart
 A test/dustoria_layout_test.dart
 A docs/brand/M4_6_Brand_Redesign_Delivery.md
```
