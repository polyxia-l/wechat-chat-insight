# M4-5 报告专项测试记录

## 范围与复现

Windows 11 家庭中文版 10.0.26300。仅用虚构群、临时 SQLite、模拟偏好设置和 demo-report.json。未连接个人微信库。工作目录为项目 Git 根目录。PowerShell 复现命令如下。

```powershell
$env:ECHO_BROWSER_TEST='1'
flutter test --no-pub -r expanded test/group_html_test.dart test/group_year_test.dart test/report_config_test.dart test/report_editor_test.dart test/report_history_test.dart test/report_export_test.dart test/report_boundaries_test.dart
flutter build windows --debug --no-pub
```

必须设置浏览器测试开关并使用 Windows，否则实际导出测试会跳过。最后一次专项运行 21 项通过，0 失败，约 15 秒。变更的 10 个 Dart 文件静态分析无问题。Windows Debug 构建通过，未做全仓回归或发布构建。

## 自动化实测

|项目|证据与结果|
|---|---|
|group_year、group_html|五模块、空值、跨群、去重、未知身份、时间边界及小型合成数据库、缓存、单文件注入与保存覆盖通过|
|report_config、report_editor|组合顺序、参数驱动、校验、拖动编辑、方案存取、恢复默认通过。禁用模块会移至末尾，测试改为每轮关闭首个启用项|
|report_history|跨年起止、主题、排除词、模块顺序保存后读回，错误来源被拒绝。模拟索引在 Widget 中显示并确认移除，文件仍在。摘要不符、损坏及缺失文件被拒绝。模拟系统错误码 112 和 32 对应磁盘空间与文件占用|
|report_export|实际本机浏览器导出 PDF、长图、五章单图，PNG 解码核对宽度。启动前取消被拒绝|
|report_boundaries|10 万条非文本合成消息、千名发送者和额外 1,000 次重复输入，结果 100,000 条，去重 1,000 次，聚合 1,132 ms。仅为内存单次测量，不含数据库与分词|
|分页和文件安全|空区间排版 6 页。跨年、特殊字符、千名长昵称榜单排版 94 页，覆盖后文件变大。未授权同名写入被阻止，排版阶段取消后原 PDF 字节完全一致。压力样例页数为排版器报告值|

## 实际操作与格式核对

Windows 客户端进入群聊年报 → 报告与导出，历史空态可见。从 HTML 导出选择 annual.html，通过系统保存对话框另存 desktop-check.pdf。窗口显示保存位置和两个打开入口。独立读取桌面端输出共 13 页，每页有文本，五组数字均能找到。

同一虚构快照的 annual.html 约 1.11 MB，annual.pdf 约 582 KB，13 页 A4，约 595 × 842 pt。annual.png 为 794 × 13201。检查了 HTML 快照、PDF 文本与页面、长图及各章图片。以下是跨格式抽查，未逐个像素或逐条明细比对。

|模块|核对值|单图及像素|
|---|---|---|
|消息总量|132,982|total.png 1588 × 1686|
|月趋势|2026 年 1 月 6,773|trend.png 794 × 773|
|成员榜|山野 20,080，占 15.1%|ranking.png 794 × 1031|
|热力图|1 月 1 日 0、2 日 239、11 日 248|calendar.png 794 × 7440|
|关键词|周末 1,994，权重 1|keywords.png 794 × 1993|

样例和桌面截图保存在 Git 根目录的同级 LocalReports/M45-121208，未纳入版本控制。

## 兼容性与未验证项

- 本机 Chrome 159.0.8154.113、Edge 159.0.4402.78 进行离线窄屏检查，分别覆盖 360 × 800 和 390 × 844。Chrome 320 × 640 走通封面、气泡、五章、返回与感谢页。检查趋势粒度切换、榜单详情、点按热图 1 月 11 日读数 248、关键词。页面无整体横向溢出，热图内部允许横移。修正选中标签悬停时的对比度。
- 以上为 Windows 浏览器模拟触控。未实测 Windows 10、Android 真机 Chrome、iOS Safari 或系统文件预览器。未实际移除中文字体、制造磁盘满、文件锁、权限拒绝、图表故障或浏览器策略封锁。
- 进度和取消验证到任务回调，未手动逐个点按取消与异常弹窗。历史打开外部程序、定位目录、连接原备份整条重新生成流程未实测。配置还原、来源匹配和统计刷新分别检查，不能替代真实环境验收。
- 未测峰值内存、超长高清整图上限或全量真实数据库速度。没有运行与本轮无关的应用测试。
