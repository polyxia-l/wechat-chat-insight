# M4-5 本地体验与验收清单

当前交付为本地 Windows Debug 版，等待用户验收。分支 feature/m4-5-report-polish，基线 9329e28441b2cfa35c348ed51793b42e1b278698。没有同步远程、合并或打包。

## 使用路径

1. 从项目根目录启动 build/windows/x64/runner/Debug/echotrace.exe，保留整个 Debug 目录。已有 Windows 版 Edge 或 Chrome 时无须新增安装。缺少浏览器时将其中之一安装到默认目录后重试。阅读 HTML 不需要运行 EchoTrace。
2. 直接体验可在「群聊年报 → 报告与导出 → 从 HTML 导出」选择项目同级 LocalReports/M45-121208/annual.html。选 PDF、整份长图或所需章节，图片可选高清分享。选择文件名和目录，观察进度，完成后打开文件或目录。原 HTML 不会因转换而更新。
3. 自行生成时沿用群聊选择、年度或自定义日期、主题和模块配置，生成 HTML 并保存。新生成的 HTML 出现在本机历史中。旧文件可单独导出，不会自动补录历史。PDF 和 PNG 通过保存目录管理。
4. 在历史中选择报告导出，或通过报告操作打开、定位、重新生成、移除记录。重新生成前需加载原备份与群聊。核对原日期、顺序、参数后刷新统计，建议另存新文件。移除索引保留原文件。仅有 HTML 无法恢复全部原始配置。
5. 分享前检查群名、昵称、关键词和统计信息。历史索引含本地路径及配置，按普通本机偏好设置存储，未加密。仅打开自己信任的 HTML。

## 验收重点

|工作包|建议亲自查看|已知边界|
|---|---|---|
|PDF|中文封面、图表、分页、热图日期和榜单续页|静态输出按已配置粒度展示，无气泡与悬停|
|PNG|整图、五章单图、高清清晰度、取消后旧文件|超长图片可能受手机相册或分享平台缩放限制|
|移动阅读|传输原 HTML 文件后用浏览器打开，点按热图和返回|模拟触控已查，真机仍待验收|
|管理|新建后重启查看历史，重新生成另存，移除后原文件可读|未用真实备份验收|
|性能与兼容|同一 HTML 连续转多种格式无需加载群聊|重新生成主动刷新统计，导出需要本机浏览器|

## 相对基线的文件清单

- lib/pages/group_year_page.dart 接入历史和重建，lib/pages/report_library.dart 提供管理、格式选择、进度及结果操作。
- lib/services/report_history.dart 负责索引、快照校验和配置恢复。lib/services/report_export.dart 负责浏览器任务及编码。lib/services/report_file.dart 处理安全落盘。lib/services/group_html.dart 接入共用保存流程。
- prototype/report-web/print.js 实现静态版式，pubspec.yaml 注册该资源。prototype/report-web/journey.css 负责窄屏和触控。assets/group_report.html 为更新的正式模板，prototype/report-web/index.html 与 prototype/report-web/sample.html 为同步生成的预览文件。
- test/report_editor_test.dart 调整控件定位。test/report_history_test.dart 覆盖历史与文件异常。test/report_export_test.dart 覆盖真实格式输出。test/report_boundaries_test.dart 覆盖压力、跨年及中断。
- reports/M4-5_Technical_Implementation.md 记录方案和实现，reports/M4-5_Test_Report.md 记录证据和限制，reports/M4-5_Feature_Acceptance.md 为本文。
