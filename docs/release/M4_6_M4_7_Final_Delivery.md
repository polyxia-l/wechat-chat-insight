# 忆尘 Dustoria M4.6 + M4.7

基线 2fc2591。沿用已实现的桌面夜蓝主题和 V2 星空报告。原始四元素 Logo、透明标志、报告缩略图、Windows 图标和独立夜景均在 assets/brand。保留三种封面、全屏点击、探索和感谢页。唯一主题 starry，旧 light、dark、ocean 读取时映射，保留标题、参数、顺序及日期。旧 HTML 原件保留原外观。

榜单按稳定身份查本地缓存，去重嵌入 JPEG，匿名和坏图回退人像，前三金边。保留 Top N、占比、条宽及展开。统计引擎、图表初始化、动画和分页沿用原实现。五章尺寸及结构对照、离线移动和头像导出详见 [星空交付记录](../brand/Dustoria_Starry_Report_Theme_Delivery.md)。

独立群聊分析的导航、路由、七个页面及专属服务已移除，源码搜索无入口残留。保留聊天与导出共享成员接口。README 更新功能说明。

沿用 M4.6 已读取的 frontend-skill 色板与布局、wechat-report-design 数据契约和 playwright-interactive 浏览器流程。整合时复用本机 Chrome 与项目 Playwright 脚本。

## 回归

- Windows Release 编译成功，指定运行目录启动后窗口响应正常。
- 24 项通过，覆盖桌面布局、搜索、五模块、历史预设、编辑、头像异常与重名、HTML、PDF、整图及五种单模块 PNG。另用真实备份重跑统计对账、历史摘要与四种输出，命中两张缓存头像。真实文件在工作树外。
- 桌面未逐页手动验收。四档实际 Windows 分辨率与三档系统缩放组合未完整实测，需在 M5 补测。缓存缺图显示默认头像。可进入 M5 验收。

## 文件

A 新增，M 修改，D 删除。

- M	README.md
- A	assets/brand/desktop/night.png
- A	assets/brand/icon/dustoria.ico
- A	assets/brand/logo/dustoria.png
- A	assets/brand/report/mark.png
- A	assets/brand/source/dustoria-original.webp
- M	assets/group_report.html
- A	docs/brand/Dustoria_Starry_Report_Theme_Delivery.md
- A	docs/brand/Dustoria_Starry_Report_Theme_Spec.md
- A	docs/brand/Dustoria_Visual_Design_Spec.md
- A	docs/brand/M4_6_Brand_Redesign_Delivery.md
- M	lib/main.dart
- M	lib/pages/analytics_page.dart
- M	lib/pages/chat_export_page.dart
- M	lib/pages/chat_page.dart
- M	lib/pages/chat_timeline_page.dart
- M	lib/pages/data_management_page.dart
- D	lib/pages/group_active_hours_page.dart
- D	lib/pages/group_chat_analysis_page.dart
- D	lib/pages/group_chat_detail_page.dart
- D	lib/pages/group_media_stats_page.dart
- D	lib/pages/group_member_chart_page.dart
- D	lib/pages/group_members_page.dart
- D	lib/pages/group_ranking_page.dart
- M	lib/pages/group_year_page.dart
- M	lib/pages/home_page.dart
- M	lib/pages/report_library.dart
- M	lib/pages/settings_page.dart
- M	lib/pages/welcome_page.dart
- D	lib/services/group_chat_service.dart
- M	lib/services/group_html.dart
- A	lib/services/report_avatars.dart
- M	lib/services/report_config.dart
- M	lib/services/report_history.dart
- M	lib/widgets/chat_session_item.dart
- M	lib/widgets/decrypt_progress_overlay.dart
- A	lib/widgets/dustoria.dart
- M	lib/widgets/emoji_message_widget.dart
- M	lib/widgets/image_message_widget.dart
- M	lib/widgets/message_bubble.dart
- M	lib/widgets/privacy_agreement_dialog.dart
- M	lib/widgets/sidebar.dart
- M	lib/widgets/voice_message_widget.dart
- M	prototype/report-web/bundle.mjs
- M	prototype/report-web/data/demo-report.json
- M	prototype/report-web/data/ranges.json
- M	prototype/report-web/index.html
- M	prototype/report-web/journey.css
- M	prototype/report-web/journey.js
- M	prototype/report-web/landscape.svg
- M	prototype/report-web/preview.js
- M	prototype/report-web/print.js
- M	prototype/report-web/report.css
- M	prototype/report-web/report.js
- M	prototype/report-web/sample.html
- M	pubspec.yaml
- A	test/dustoria_layout_test.dart
- M	test/group_html_test.dart
- A	test/report_avatars_test.dart
- M	test/report_boundaries_test.dart
- M	test/report_config_test.dart
- M	test/report_editor_test.dart
- M	test/report_history_test.dart
- M	windows/runner/Runner.rc
- M	windows/runner/main.cpp
- M	windows/runner/resources/app_icon.ico
- A	docs/release/M4_6_M4_7_Final_Delivery.md
