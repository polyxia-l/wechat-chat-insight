# M4-5 技术方案与实施记录

## 开发前方案 · 2026-12-24

基线 9329e28441b2cfa35c348ed51793b42e1b278698，干净工作树，独立分支 feature/m4-5-report-polish。M4-4 的 GroupYear、ReportConfig.assemble、GroupReportCache、GroupHtml 已接入五模块，单文件模板和 HTML 保存、覆盖及外部打开均已存在。原编辑器只保留本次会话最近十个路径，当前浏览器只挂载一个场景，直接打印会漏章。

1. 沿用 M2 聚合、M3 配置和 schema 1.0。以已保存的 HTML 数据快照作为静态导出输入。只取 JSON，用应用内置模板重新注入，绝不执行所选文件中的脚本。历史索引仅在本地保存路径、摘要、来源标识和重建配置。删除索引保留文件。恢复时核对备份与群聊并强制刷新，另存为优先。
2. 在本机探测 Chrome / Edge，独立临时浏览器配置、仅回环调试端口，离线渲染。使用现有 SVG、CSS、ECharts 与五种组件构建印刷版。A4 按实际 DOM 尺寸分页，图表整块，明细跨页带标题，封面保留纸飞机和山景。PNG 分页截取并逐段编码，限制单次内存。单模块沿用同一版式。输出先写临时文件并检查，确认后替换。进度和取消放在独立任务对话框。
3. 保持已验收的封面、气泡与感谢页，优化手机表格、热图滚动、点击区域与图表宽度。测试重点为虚构样例全链、跨年、空值、长数据、一致性、文件异常、实际浏览器和桌面启动。未具备的系统和设备单列。
4. 复用既有依赖。EchoTrace 为 MIT，ECharts 为 Apache-2.0，image、archive 和 file_picker 为 MIT，crypto、path、shared_preferences、url_launcher 为 Dart / Flutter BSD 系列。浏览器由用户本机提供，未再分发。避免引入独立 PDF 排版框架或第二套统计代码。

## 实施结果与维护

- GroupYearPage 在 HTML 保存后写入 ReportHistory。SharedPreferences 保存源和群的散列、起止日、标题、群名、生成时间、路径、文件摘要及配置。readSnapshot 最多读取 64 MB，历史条目比对摘要，外部导入只能检查结构和已知字段，不证明作者身份。
- ReportLibrary 将快照交还 GroupHtml.build。ReportExport 运行临时无头浏览器，通过本地 WebSocket 发送页面内容和 print.js，限制网络资源。无外部服务。HTML 缓存沿用原统计链路，静态转换不查库，不另存格式缓存。
- 静态版复用五章绘制逻辑，宽 794 CSS 像素，分页高度 1122。按行测量榜单和关键词，图表与数值明细分开排版。PDF 通过 Page.printToPDF 流写出。PNG 每次捕获至多 960 CSS 像素高度，标准与高清分别为 1 倍和 2 倍，分块解码、过滤并连续压缩写入。内存仍受浏览器 DOM 和图表数量影响。
- 同目录临时输出，完成校验后经 publishReport 调用 Windows MoveFileEx 发布，覆盖须明确允许。取消时结束专用浏览器，清理任务文件。检测不到浏览器、超时、文件冲突等情况提供提示。
- 未新增依赖。若维护网页样式，在 prototype/report-web 下分别使用 node bundle.mjs、带 --clean 和带 --template 的命令更新样例、预览和正式模板。预览随现有源码同步零值序列和月份标签处理。print.js 仅供桌面静态导出，不随独立 HTML 增加浏览器依赖。
