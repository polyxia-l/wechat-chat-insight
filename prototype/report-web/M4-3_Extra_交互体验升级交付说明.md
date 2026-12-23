# M4-3 Extra · 从气泡到一封信

基于 15185ef7169723ccc1cd2bdb8b3e841c594e6279 增量开发。旧版长页说明和截图保留作历史参考。本轮只改 prototype/report-web，全部为虚构数据。

## 1. 改造范围
沿用原插画、字体、主题、封面、数据及五套统计视图。新增 journey.js 管理场景、访问记录和进度，journey.css 控制动画与响应式布局。bundle.mjs 负责内嵌。无新库。

## 2. 页面结构
[封面](screenshots/extra/cover.png) → [气泡目录](screenshots/extra/bubbles.png) ↔ 任意统计场景。完成探索后从目录进入信件。main 一次仅挂载一个场景。切换前销毁旧图表，进入后再绘图。

## 3. 动态封面
复用 landscape.svg。天空、插画、标题、日期和操作分层入场。三朵云以不同周期往返，太阳改变光晕，纸飞机轻微起伏和转动，气泡错时浮动。山路保持静止。

## 4. 解锁
按 sections 顺序生成问号按钮，鼠标、触屏、键盘均可激活。首次点击播放[拨云](screenshots/extra/mist.png)，两片雾分散、问号淡出、标题显现，约 1.26 秒后自动切换。Set 按模块 ID 记录已揭晓项。再次点击直接阅读。后退打断未完成动画时取消定时器。

## 5. 全屏阅读
- [总量](screenshots/extra/total.png) 展示总数、日均、月均、活跃天数、类型和排除信息。
- [趋势](screenshots/extra/trend.png) 可切换月、周、日、小时，支持读数、长序列缩放和明细。
- [排行](screenshots/extra/ranking.png) 保留原始排序、占比、其他成员及未知项，可展开全部返回成员。
- [日历](screenshots/extra/calendar.png) 按日查看或切换月、周、星期。
- [关键词](screenshots/extra/keywords.png) 保留词云、频数、权重和明细榜单。

## 6. 转场和返回
常规淡出 220 毫秒、淡入 360 毫秒。左上角返回探索或使用浏览器后退。目录恢复上次按钮焦点和滚动位置。统计详情在重进时恢复默认粒度与折叠状态。

## 7. 读信条件
默认五项全部完成后[读信入口](screenshots/extra/unlocked.png)开放。精简配置只要求所有启用项。返回目录、重新探索、返回首页均保留解锁，重新探索会回到目录起点。刷新或应用新预览配置开启新一轮，不写入本地存储。

## 8. 信件动画
[飞机](screenshots/extra/flight.png)沿弧线飞入，四个裁切面逐步变为[打开的信封](screenshots/extra/envelope.png)，信纸从中展开，标题、正文、落款和出口依次出现。[稳定画面](screenshots/extra/thanks.png)。减少动态效果模式跳过折叠和等待，保留短淡入。

## 9. 手机与视觉检查
桌面采用错落横排，手机用两侧与中央交错布局。[手机目录](screenshots/extra/mobile.png) · [已揭晓](screenshots/extra/mobile-open.png) · [读信](screenshots/extra/mobile-thanks.png)。较长内容在当前场景内纵向阅读，日历可横向滑动。

Windows Edge 离线检查覆盖 1366×800、原生窗口、390×844 和 320×660 窄屏。桌面非顺序探索、五个悬停及返回、浏览器后退、解锁中断、重复读信、长昵称展开、日趋势提示、深色居中跨年单模块、手机触控及减少动态效果均有实际操作。已修正标题断行、深色雾边和首屏间距。手机为模拟视口。

## 10. 离线使用
双击 index.html 体验带设置版本，或单独复制 sample.html 阅读无设置版。无需网络、数据库或桌面软件。修改原型源码后在依赖已安装的本目录分别运行 node bundle.mjs 和 node bundle.mjs --clean 生成两份文件。

## 11. 兼容性
JSON 原样保留，沿用 schema_version 1.0、全部主题、封面和虚构范围扩展。report.js 保留原统计渲染函数，浏览器不重新聚合消息。ECharts 5.6.0 和既有许可仍嵌入文件。

## 12. 范围之外
没有接入真实数据、持久化阅读记录、开发后端或 Flutter 集成。未在实体手机及其他浏览器全面验收。M4-4 尚未开始。
