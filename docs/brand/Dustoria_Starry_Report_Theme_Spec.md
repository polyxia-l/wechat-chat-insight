# Dustoria Starry｜忆尘星空主题

群聊报告视觉实施规范 · M3 工作树 · 设计交接稿

## 1. 项目背景与范围

忆尘 Dustoria 是免费、开源、本地优先的微信聊天记录分析工具。品牌标语为 Stories hidden in the dust of time. 本规范覆盖群聊报告编辑预览、独立 HTML 和报告库导出。沿用微信数据库 → GroupYear → ReportConfig.assemble → GroupHtml → 独立 HTML → ReportExport 的链路。统计、数据协议、隐私处理与导出引擎沿用现行实现。

依据为本次三联图 A、docs/brand/Dustoria_Visual_Design_Spec.md、docs/brand/M4_6_Brand_Redesign_Delivery.md 和下列源码。采用 frontend-skill 的整幅构图、单一视觉焦点、内容顺序和动效检查，采用 wechat-report-design 的数据契约、离线资源和五模块约束。品牌新方向优先。B–E 未单独附图，旧界面以源码为准，Logo 依据品牌交付记录定位。

下文新增尺寸、颜色、素材、断点细化和新 ID 均为 **建议值，待实际实施与用户验收**。标为现行的数值来自源码。网页尺寸单位为 CSS px，Flutter 预览按逻辑像素等比缩放。

## 2. 主题定位与参考图

视觉主张是用安静的深蓝夜空承载一年消息，以一条暖金航迹串起封面、探索、统计与来信。每页只设一个视觉焦点。封面读年份与标题，目录寻找气泡，章节读数据，结尾读信。动效沿用现有飞行、拨雾和展开三个叙事节点。

|图 A 区域|构图观察|实施取舍|
|---|---|---|
|左侧约 819 × 956|字标靠左上，正文从约 14% 宽处起排，年份最大。右下飞机沿弧线飞向右上，底部云山汇聚在低位暖光|整幅背景，左侧文字留白，飞机与标题分区。保留动态标题与日期|
|右上约 808 × 499|返回靠左，字标居中。编号与时间引出标题，榜单占主体。月光在右上，山脊贴底|共用章节外壳，保护现有榜单行、条宽和展开。图中名次、比例和条长仅供观察|
|右下约 808 × 451|深色信纸居中，右上星芒，落款靠右，三个操作集中在下方|保留信件动画，中央操作用实金色，云光退到纸面外|

三联图的白色拼接缝与外框属于展示排版。正文保持单章节路由。所有标题、群名、日期、正文与数值取自现有报告。避免高饱和蓝紫、霓虹、全屏模糊、重复插画和额外装饰卡片。

## 3. 颜色与组件 Token

在 report.css 的 :root 建立唯一色板，设置 color-scheme: dark。保留现行变量作为语义别名，供 CSS、SVG 和 css(k) 读取。颜色取品牌夜空与金色锚点，针对报告阅读提高辅助文字亮度。

|Token|值|用途|
|---|---|---|
|--bg / --sky|#0B1329 / #1E2A47|不透明页面底、夜空中段|
|--deep / --raised|#10192D / #202C45|深层底、菜单与抬升面|
|--card / --panel|#172644 / rgba(23,38,68,.92)|实底提示框、粘性标签 / 章节外壳与信纸|
|--edge / --line|#C9A97E66 / #3B4862|1px 外框 / 内部分隔与图表网格|
|--ink / --secondary / --muted|#F0E4D1 / #E4EAF2 / #ADB9D1|标题正文 / 数据与说明 / 日期、页脚、坐标|
|--primary / --gold / --on-gold|#F9DAB2 / #D8B477 / #10192D|主强调、数字 / 装饰与次强调 / 浅色底文字|
|--pop / --lime|#85C9E2 / #B5D9D3|辅助图形、旧变量兼容。场景按用途局部覆盖|
|--chart-main / --chart-alt / --area|#F4C884 / #85C9E2 / #4E789B|趋势线、日历柱、面积渐变起点|
|--track / --bar-fill / --rank-medal|#394762 / #EAC28C / #F9DAB2|条轨、填充、前三徽章|
|--h0 至 --h4|#34425D、#48658A、#628EBA、#81BDD5、#B6E5EE|热力图零值至最高档，保持亮度递增|
|--focus / --error / --warning|#FFE4BF / #FFABA5 / #FFD28D|焦点、错误、警示|
|--shadow / --glow|0 18px 48px #03081740 / 0 0 16px #EFD0AB29|外壳阴影 / 入口局部柔光|

正文、日期、图表标签在实际合成底上对比度至少 4.5:1，大字、焦点和关键图形至少 3:1。以最亮云层处复核，必要时增加局部深蓝遮罩。热力图相邻档位另查灰阶辨识，保留日期和数值反馈。浅色徽章、选中标签与实金按钮使用 --on-gold。检查全局 hover 规则和局部选中规则的优先级。

|操作|默认|悬停|按压|
|---|---|---|---|
|返回、次操作|#172644 / #F0E4D1，1px #C9A97E66|#263957 / #F9DAB2|#10192D / #F9DAB2|
|主操作|#F9DAB2 / #10192D|#FFE4BF / #10192D|#D8B477 / #10192D|
|封面入口|#10192D99 / #F9DAB2，1px #D8B477|#263957 / #FFE4BF|#10192D / #F9DAB2|

按钮高度至少 44，横向内边距 18，胶囊圆角 999。键盘焦点 2px 实线外偏 4。禁用信件入口用 --muted 和深底，保留进度文案。状态变化只调整颜色和已有光效。

## 4. 字体与节奏

正文使用 Segoe UI、Microsoft YaHei、PingFang SC、SimHei、sans-serif。封面年份和主标题使用 Georgia、Songti SC、SimSun、serif，缺字时回退正文栈。保留模块内现行字体、字号和行高，外壳字号限定在对应选择器。日期采用等宽数字。字体随系统离线可用性回退。

|部位|桌面 / 窄屏|字重与行高|
|---|---|---|
|封面字标|28 / 20|700，1.2|
|群名与副标题|23 / 17|500，1.5|
|年份 / 跨期标记|120 / 58，跨期 46 / 23|400，1.1|
|封面标题|64 / 34|700，1.25|
|日期、章节编号|17、14 / 14、13|500，1.5，字距 .05em|
|章节标题、描述|34、17 / 26、15|700、400，1.25、1.6|
|信件标题、正文、落款|36、18、15 / 26、16、14|700、400、600，正文 1.95|
|导航与操作|15 / 14|600，1.4|

使用 4px 基础间距，常用 8、12、16、24、32、48。模块内部继续使用原有间距。窄屏、短屏和长标题优先采用既有流式字号限制。

## 5. 背景与原始品牌资产

由后至前为不透明夜蓝、静态星尘、云海远山、阅读遮罩、内容。底色自 #0B1329 过渡至 #1E2A47，低处雾蓝 #7A7392，地平线局部 #FDE5C4。星点直径 1–2，每 100 × 100 约 1–3 点，透明度 15–45%，少量 3px 金星。正文区减半。装饰层 aria-hidden、pointer-events: none，置于页面独立层，避免给图表祖先加滤镜或变换。

保留 assets/brand/report/mark.png 的内嵌方式。品牌交付记录注明它是原标志的 96px 派生图，母版 assets/brand/logo/dustoria.png 为 250 × 210。核对沙漏、书本、月弧、纸飞机及轨迹，等比 contain，四边留白至少可见宽的 6%。高清输出如需更高分辨率，直接内嵌原透明母版。现行 .brand img 为 34 × 34，调整封面可见宽约 44，内页约 30。字标保留原生文本。严禁重绘或用场景飞机替代。

优先在 prototype/report-web/landscape.svg 的 1440 × 800 画布调整夜景。保留 .scene、.fly、飞机锚点、现有缩放和动画挂点。将日轮转为低位云光，删除旧绿色植被外观。注意 scenery() 复制首个 SVG 并移除 .fly、带 transform 的 g、虚线轨迹和特定黄色组，再裁为 0 345 1440 455。若新增云山分组，明确按场景角色保留或移除，验证目录和感谢页无残留飞机、无断开的渐变引用。

若采用绘制的云海素材，建议横版 2880 × 1600、竖版 1600 × 2400，底部横带 2880 × 720，透明 WebP 或 PNG，按实际裁切选用。只提供无字、无界面、无 Logo 的背景。通过 bundle.mjs 内嵌 data URI，避免外链、运行时 fetch 和跨页重复编码。现行 CSP 允许 data/blob 图片。保持系统字体，若另行授权嵌入字体须核对许可、体积与 CSP。资源缺失时仍有完整深色底。

## 6. 封面

现行 journey.js 的 cover() 从 r.group、r.title、r.subtitle、r.year 或 r.range 生成 .intro。沿用默认标题末尾换行和自定义标题转义。时间以实际起止日呈现，跨期 stamp 显示年月范围。空副标题不补文案。保留 .cover-entry 链接及箭头。

- classic 全屏铺底，品牌左上距边 5–9%，正文左起 11–14%，宽约 46%，首行位于高度 18–21%。群名至年份 24，年份至标题 12，标题至副标题 24，日期间距 20，入口上距 32。年份用 #F9DAB2 至 #C9A97E 的轻渐变，纯色兜底。标题暖白。入口用细金边及唯一柔光。
- 飞机置于右侧约 84% 宽、60% 高处，宽约 13% 视口。航迹 1–2px，底部云山约占 24–30% 高度。宽屏保留右侧安静负空间。移动端让飞机进入正文下方，留出完整标题与入口。
- centered 保留居中对齐和下方留景，飞机移向右下。stripe 保留侧条辨识，以深蓝半透明面和 2px 金边取代大面积亮色，清理 .intro * 的继承色冲突。三种布局共用同一主题。
- 现行断点为 780/781、宽高比 6/5、横屏高度 540、窄屏 360/340。沿用安全区和 ResizeObserver 的 --shape-x，检查 100dvh 与 100svh 下的浏览器工具栏变化。长群名允许折行，日期按单个日期分组换行。短屏优先缩小留景，必要时自然纵向滚动，防止标题和入口被裁切。

## 7. 探索目录、头部与章节外壳

现行流程是 cover → contents → 单个 story → contents → end。每次挂载替换 main。按 sections 顺序显示有效章节，编号和总数动态计算。保留已有说明、进度、排除通知与重复消息页脚。生产打包继续替换演示标记。

目录 #explore 使用静态星空和底部云山。保留 .sky 的 1–5 个气泡排布、问号、雾层及信件解锁条件。未探索 .shell 改为 #426084 至 #203351，问号暖白，尾部同色。已探索及 opening 使用暖金底深蓝字。雾层降低至约 40%，保持遮罩和拨雾动画。单独设置气泡色，避免随热力图档位变化。

桌面头部高约 64，左右留白 4%，#progress 左对齐，.brand 居中，返回探索为深蓝胶囊。目录保留报告首页入口。现行 780 以下隐藏非封面字标，建议宽度足够时改为同行紧凑布局，空间不足时保留原隐藏行为，优先保障返回操作。预览设置仅留在预览环境。

章节使用 body[data-view=story] 的夜空底，右上月光只占边缘约 15%，底部山脊约 10%。保留现行 main section.chapter 的 min(1040px,90%) 和移动端 91% 宽度，核对层叠实际生效值。首行距顶沿用 88–150，短桌面 86，安全区另计。编号、标题、描述和 article 左对齐，间距 8、10、22。页脚上距 22，底部留 28。章节切换使用现有淡出、挂载与回顶。长列表随页面自然延伸，背景只在底部收束。

只给 .chapter article 设置 --panel、1px 内描边、24px 圆角、--shadow。移动端圆角 18。用 inset 阴影避免占用内容宽度。保留现行 clamp(20px,3vw,46px) 内边距、排行榜纵向 15 和总量纵向 clamp(28px,8vh,90px) 及其移动端覆盖。禁用新增裁剪、固定高度、嵌套滚动和全局动画重置。空态使用同一外壳。

## 8. 五个统计模块保护矩阵

现行 story() 在 article 内分派 total、ranking、keywords 或 plot。允许替换颜色值及颜色变量引用。冻结内部 DOM、尺寸、排列、计算、事件、动画触发与时序。保持现行空值、零值、未知身份、范围外空格的区别。

|模块|现行实现与保护范围|配色接入|
|---|---|---|
|年度消息总量|total() 的 .summary、.metrics、可选 .types。保留总数、日均、月均、活跃天数、类型及未知 ID。当前函数直接写入 num(d.count)，未见独立计数器。沿用实际入场效果，禁止补写计数动画|总数 --primary，指标 --ink，说明 --muted。首条金色，其余蓝色，条轨 --track|
|年度活跃趋势|plot() 与 draw() 按数据生成单位切换、日期轴、SVG 折线、面积、提示、明细。超过 40 点的 slider、24 点符号阈值、320 高度、网格、切换销毁和重建均保留|读取 --chart-main、--area、--card、--muted、--line。若现有 --primary 与 --h2 不能满足对比，仅调整颜色取值，保持 init 与 setOption 结构|
|消息数量排行榜|ranking() 保留 items 顺序、首五行、其余 details、Top N、匿名回退、其他成员及未识别统计。条宽按首名计数归一，占比使用 share。保留前三 leader 和首名 first、移动网格与原有入场表现|前三徽章金底深字，首名 #FFE4BF。条轨 --track，首名亮金，其余 --bar-fill。保持现行行高、列宽和条宽计算|
|年度活跃热力图|calendar 的 day 走 heat()，周一对齐、跨月、闰日、滚动、粘性标签、图例与点击/悬停/聚焦输出。其他单位走 plot() 柱图。保留 ceil(v/max×4) 和 null 透明|--h0 至 --h4 同时用于单元格和图例，粘性标签用实底 --card。柱图用 --chart-alt|
|年度关键词|keywords() 保留权重字号、交错 order、换行、初始词、悬停/焦点/点击、output 和全部关键词列表。保留 .2s 位移过渡|沿用 nth-child 规则，默认暖金、每三项淡蓝、每四项暖白。按现行选择器优先级复核重叠项|

颜色耦合重点为 report.css 的 i、i:after、.leader em 与 journey.css 的 .shell、.flight。把共享热力图颜色从条轨、徽章和场景中拆出。图表通过 getComputedStyle(root) 取值，局部 article 变量无法直接传给 ECharts。优先在根级提供别名，必要时仅改 report.js 中颜色参数。不得改变图表初始化、数据、动画、业务计算或增加重绘监听。

## 9. 感谢页

保留 thanks() 的原文、落款和三个操作。#thanks 底部云光约 20%，远山两侧收拢。现行 .paper 宽 min(650px,100%)，内距 clamp(26px,5vw,68px)，移动端 28px 22px。保留信纸折痕，降低至约 4% 亮度差。外框同章节，圆角 20。右上现有 ✦ 用金色，字号 26，留出标题安全区。段落按现有顺序，落款右对齐，暖金色。

.exits 与信纸间距 30，深蓝胶囊底，中央 #again 使用实金，两个链接使用浅字。窄屏允许换行，保证点击区。返回目录指向 #contents，重新探索清除 last 和 directoryY 后返回目录，保留 opened 集合。返回报告首页指向 #cover。飞行折纸采用暖白、金、浅蓝和深蓝四面，保持原折面顺序。

## 10. 动画与交互冻结清单

- 封面依靠 document.onclick 单入口。保留 pointer 手势判别、8px 移动阈值、触屏长按 550ms、文本选择、修饰键、对话框与控件排除。入口和品牌链接继续走同一导航。禁止新增独立监听或按钮。
- 保留 busy、handoff、inert、appear 完成回调及超时兜底。现行切换等待 220ms，减弱动效 60ms，封面交接兜底 440/190ms。保留 history、popstate、焦点恢复和目录滚动位置。
- 保留 .scene 入场、intro 的 rise、.fly 的 soar、入口箭头悬停和现有短屏适配。目录首次拨雾 1260ms，减弱动效 140ms，已探索直接进入。保留 pulse、part、partRight、vanish、reveal 和信件解锁。
- 保留 ECharts 常规 350ms、减弱动效 0ms，离开章节时 dispose。榜单与总量以现有代码实测基线为准，避免根据样图补造独立动画。
- 保留感谢页 arrive、unfold、release、paper、reveal、showExits。折面延迟 1.46s，信纸 2.32s，正文逐段揭示，操作 4.85s 起。保留 prefers-reduced-motion 和静态导出规则。新增星空保持静态。

## 11. 单主题与历史兼容

现行 ReportTheme 为 light、dark、ocean，默认 light。ReportConfig.toJson 与 assemble 写 theme.name，fromJson 用 values.byName，ReportPresets 复用该入口。建议唯一枚举成员 starry，序列化 ID 为 starry，显示名为 Dustoria Starry｜忆尘星空主题。

1. 先建立读取兼容，再移除旧枚举。对 starry、light、dark、ocean 及字段缺失统一解析为 starry。未知字符串建议回退 starry，其他非法类型沿用配置校验。保留 schema 1.0 和未知版本处理。禁止依赖枚举索引或对旧值先执行 byName。
2. 保存时写 starry。仅在正常保存时更新预设，保留预设名称、模块开关和顺序、参数、标题、副标题、cover、时间范围、群聊选择和其他现行字段。范围由现有编辑及 GroupHtml 文档链路处理，避免把它强行写进预设。迁移做字段级对照。
3. Flutter 移除三色选择和 theme.index 数组，外观区显示唯一主题名。保留 CoverStyle.classic、centered、stripe 及封面选择，更新 sample() 与 _Landscape。预览与正式报告使用同一品牌资源和配色。
4. preview.js 移除主题选项与对应可变状态，保留范围、封面、排序与模块选择。更新示例 JSON。report.css 清理旧根色板、dark/ocean 分支和旧入口色。journey.css 清理 dark 雾层专属分支。检查 SVG、打印及局部硬编码颜色。
5. GroupHtml.build 对传入文档浅复制后仅规范化 theme，保持安全 JSON 编码与占位符替换。journey.js 与 print.js 在各自入口设 root.dataset.theme 为 starry，避免旧示例或历史快照绕过 Dart 配置入口。保持 dataset.cover。
6. ReportHistory 读取历史 HTML 的内嵌文档，ReportLibrary 导出时用 GroupHtml.build(snapshot!) 重建。历史文件原地保留，直接打开旧文件仍呈现其内嵌样式，重新导出采用新主题。若要求历史浏览也换肤，另行确认是否提供显式重新生成。禁止批量覆写历史文件。

## 12. HTML、PDF、PNG 一致性

|输出|现行路径与实施要求|
|---|---|
|离线 HTML|bundle.mjs 合并 report.css、journey.css、内嵌 Logo、#art、ECharts 与许可证、report.js 和 journey.js。用 --template 重新生成 assets/group_report.html，保留 __REPORT_DATA__、render(sample) 和 CSP。移动文件后断网打开，验证字体、图片、导航与图表|
|PDF|ReportExport 移除启动调用，注入 print.js 的 printReport(only,paper)。静态布局克隆 .brand img 后移除 header。A4 210 × 297mm，794 × 1122 CSS px，零页边距，printBackground、preferCSSPageSize 和 exact 色彩保留。每张 .folio 自带不透明底，页眉、页脚及续页采用统一色板|
|整份 PNG|使用相同静态排版，794px 宽，普通/高清 1×/2×，按 960 CSS px 分段截图拼接。背景以 .folio 为基准，确保分段接缝、首尾行及透明像素正确。避免 fixed 背景和按视口重复铺图|
|单模块 PNG|沿用 only 参数和现行页眉、标题、数据、续页规则。单独截图也有完整夜蓝底、品牌与日期。保留对应模块的静态图表和明细，检查长名单及词表|

打印样式单独适配 .front、.folio、.kicker、.figures、article 和页脚。封面沿用底部 442px 场景与文字避让，内页仅用低对比星纹和底部薄云。将顶部 7px 旧渐变改为暗金细饰。保留现行 48px 横向页边距、1048px 内容分界、页脚预留和溢出检查。新增边线用内描边，避免分页高度改变。静态导出沿用当前封面与章节结构，感谢页和探索交互属于浏览体验。

保留 fonts.ready、两帧等待、静态图表关闭动画和移除 dataZoom 的既有导出处理。若引入位图，在 print.js 测量前等待内嵌图片解码，CSS 背景可预加载同一 URI。检查标题自动缩放、超长行、分页续标、输出尺寸与深色底。保持现行导出失败提示和临时文件处理。

静态关键词云现行最多 24 项，超过 420px 时继续缩减，完整词表仍逐行输出。日历日视图按 224 个值分段，其他日、周、其余序列分别按 90、52、36 分段。保持这些规则，防止色板修改带来分页变化。

## 13. 实际文件映射与修改清单

路径相对 m3。下列为后续实施计划。源码以 prototype/report-web 为准，生成物通过打包更新。

|实际文件|当前职责|计划修改|触及模块内部|
|---|---|---|---|
|lib/services/report_config.dart|主题枚举、预设、文档组装|单值枚举、兼容解析和写出|否|
|lib/pages/group_year_page.dart|编辑器、封面样式和预览|移除三选项、更新 sample 与 _Landscape|否|
|lib/services/group_html.dart|范围、隐私投影、模板注入|build 入口规范化主题|否|
|prototype/report-web/report.css|根色板、通用组件、封面和模块样式|替换色板、封面、局部颜色引用|仅颜色|
|prototype/report-web/journey.css|探索、章节外壳、信件、动画与响应式|夜景、导航、外框、信纸和状态色|仅颜色|
|prototype/report-web/landscape.svg|封面插画及共享地平线|夜景、飞机配色、云山|否|
|prototype/report-web/journey.js|路由、页面生成和手势|主题入口，必要时调整场景筛选|否|
|prototype/report-web/report.js|模块渲染与 ECharts|仅在颜色耦合时改颜色引用|仅颜色|
|prototype/report-web/print.js|静态导出排版与分页|主题入口、静态样式和必要的图片等待|仅颜色|
|prototype/report-web/preview.js|原型选项与重渲染|移除旧主题选项|否|
|prototype/report-web/data/demo-report.json、prototype/report-web/data/ranges.json|示例和范围数据|仅更新 theme|否|
|prototype/report-web/bundle.mjs|生产与预览打包|新增位图或切换原标母版时调整内嵌资源|否|
|assets/group_report.html|生产模板|重新打包|随源文件|
|prototype/report-web/index.html、prototype/report-web/sample.html|预览与独立示例|分别按默认和 --clean 重新打包|随源文件|
|test/report_config_test.dart、test/report_editor_test.dart|默认值、序列化、海蓝选择断言|改为单主题和旧值兼容断言|否|
|test/report_boundaries_test.dart、test/report_history_test.dart|旧 ocean 枚举构造|改用 starry，保留旧 JSON 兼容样例|否|

### 只读依赖与边界

- lib/services/group_year.dart 定义 YearModule、Bucket 和统计逻辑。lib/services/report_history.dart 解析历史文档并校验 schema、范围和章节。lib/pages/report_library.dart 负责历史快照重建与打印脚本加载。lib/services/report_export.dart 执行浏览器打印和分段截图。以上沿用。
- pubspec.yaml 已登记生产模板、打印脚本和品牌母版。新增 Flutter 预览资源才需要调整清单。lib/widgets/dustoria.dart 使用原品牌母版。assets/brand/report/mark.png 和 assets/brand/logo/dustoria.png 作为只读品牌资源。
- Skill 中的 lib/widgets/annual_report/annual_report_html_renderer.dart 和 lib/pages/annual_report_display_page.dart 属于既有报告参考。群聊入口使用 GroupHtml 和 ReportExport。保留个人及双人报告。
- test/report_export_test.dart 作为导出回归参考。正式开发前复查外观测试、旧 ID 字面量、生成模板和原型资源，避免按颜色批量替换其他业务代码。

## 14. 实施顺序

1. 保存现行五模块和三种封面的匿名基线截图、交互录像、预设及导出样例。确认原标与素材授权，记录实际计数、榜单入场表现。
2. 处理旧 ID 读取、单主题写出与编辑器预览。验证旧配置读写后除 theme 外字段等价。
3. 建立根级 Token 和场景资源，先完成 classic，再处理 centered、stripe 和窄屏。核对品牌图形与可读性。
4. 处理目录、头部、章节外壳和感谢页。逐模块检查颜色耦合，只在必要时调整颜色引用。
5. 校准 print.js，按三种打包模式更新产物。对照浏览器和静态输出，核查资源内嵌与离线行为。
6. 更新受影响的既有测试和示例。后续经授权再运行验证，由用户执行功能验收。

## 15. 验收标准

- [ ] 封面、目录、五章节、感谢页共享夜蓝背景和暖金强调。Logo 四元素清晰，标题、日期、入口与飞机互不遮挡。无旧主题切换入口或残留绿底。
- [ ] 覆盖 320 × 568、390 × 844、780/781 分界、横屏 844 × 390、1366 × 768、1920 × 1080。三种封面分别检查长群名、自定义标题、空副标题、跨年日期和系统字体回退。
- [ ] 对比前后模块 DOM、尺寸、数据、动画时序与事件。验证单模块、五模块、自定义排序、空态、长序列、闰日、长名单、全部关键词及匿名身份。
- [ ] 连点封面只进入一次。拖动、长按、选择文本和控件操作保持原行为。浏览器前进后退、焦点恢复、目录滚动、信件解锁及三个结束操作正常。检查减弱动效模式。
- [ ] 三个旧 ID、缺省主题及新 ID 均能读入并保存。旧预设与历史文档的非主题字段一致。未知版本仍按既有规则处理。
- [ ] 断网移动 HTML 后可用。PDF 每页底色完整，正文与续页无裁切。整份及五种单模块 PNG 检查普通和高清尺寸、背景透明度、拼接边界、文字和图表。无外部资源请求。
- [ ] 按实际合成底核对文字和关键图形对比度，检查热力图五档与图例一致、交互状态可读。旧主题源码分支已移除，兼容映射和历史样例保留。

## 16. 待确认事项与本次自查

已按源码核对三联图构图、五模块保护范围、主题配置与预览、模板注入、历史读取及四类输出。已读取两项指定 Skill 和品牌交付说明。本次为静态分析，未运行功能测试或改动实现。

- 原图 B–E 如有独立版本，实施前可用于复核旧页面和原标。当前以项目品牌资产及交付记录为依据。
- 确认总量计数与榜单动画的验收版本。当前 total() 和 ranking() 直接输出数值与宽度，若另有已验收版本，先核对工作树差异。
- 确认云海素材采用现有 SVG 改色重构或另行提供绘制素材。确认历史 HTML 浏览策略与窄屏字标显示。新 ID、颜色及尺寸以实际实施与用户验收为准。
