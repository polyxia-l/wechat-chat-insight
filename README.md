# 微信群聊年报 · WeChat Chat Insight

在 Windows 桌面选择一个微信群和一个自然年，按需组合五种统计。应用免费、开源，统计和中文分词在本地完成。M2 沿用 EchoTrace 的设置、数据管理、聊天记录、群聊分析和原有年度报告入口。

![群聊年报配置页，尚未加载群聊](docs/img/group-year.jpg)

## 使用

1. 在「设置」连接自己有权处理的微信备份，沿用上游的数据管理与读取流程。群聊年报要求已解密的 SQLite 备份，包括会话库和同一账号目录中的 message_数字.db 分片。通讯录用于补全姓名。
2. 打开「群聊年报」，点击「加载群聊」，选择一个群和年份。仅支持微信。原实时浏览入口仍可使用，M2 群年报只查询备份。
3. 勾选需要的模块，设置维度或参数，点击「生成统计」。更改配置会清除上一次结果，再次生成即可。悬停查看热力格数量，较长的趋势图可水平滚动。

| 模块 | 结果与口径 |
| --- | --- |
| 年度消息总量 | 总数、日均、月均、活跃天数，可切换类型分布。日均除以 365 或 366，月均除以 12，包括当年尚未到来的日期。 |
| 年度活跃趋势 | 月、周、日或小时。小时把全年消息汇入 0–23 点。缺失时间桶补零。 |
| 消息数量排行榜 | 默认前 10，可设 1–1000。按发送者标识汇总，同分按标识排序。占比以全部普通消息为分母，另列未知身份与榜外数量。 |
| 年度活跃热力图 | 逐日历格、月、周或星期分布。周一为每周开始，首尾不足一周的日期保留。 |
| 年度关键词 | 文本和引用类型的可显示内容。使用 Jieba 词典做正向最大匹配，保留多字词及英文词，过滤常见链接、表情和内置停用词。可用空格、逗号或顿号排除指定词。默认前 30，可设 1–200。字号反映词频，输出包含词云权重。 |

本机时区的 1 月 1 日零点至下一年 1 月 1 日零点，含起点、不含终点。每次按目标群精确匹配消息表，按分片分页只读查询。非零 server_id 在群内去重，缺失时按分片与非零 local_id 去重。两个标识均不可用时保留原行，避免合并相同内容。系统和撤回通知（10000、10002）单独计数，其他未知类型保留原始数字。统计核对成员及时间桶合计。空年显示零，读取失败显示提示。群年报只显示本地计算结果。

## 开发与构建

实测 Windows 11 x64、Flutter stable 3.44.8、Dart 3.12.2、Visual Studio 2026 的 C++ 桌面工具和 Windows SDK 10.0.26100。技术栈包括 Provider、sqflite_common_ffi、SQLite、Go FFI 和 Windows CMake。仓库自带原版 Go DLL，常规桌面构建无需重新编译 Go。需要重编该库时参阅 go_decrypt/go.mod 和 build.bat。

在支持创建符号链接的 Windows 终端执行以下命令。Flutter 提示权限不足时可在系统设置开启开发者模式。

```powershell
git clone https://github.com/polyxia-l/wechat-chat-insight.git
Set-Location wechat-chat-insight
flutter doctor -v
flutter pub get
flutter test --no-pub
flutter build windows --debug --no-pub
.\build\windows\x64\runner\Debug\echotrace.exe
```

保留 Debug 目录中的 DLL 和 data。若 zstd_native 的 Gitee 镜像不可达，可在单独的 PowerShell 会话内指定官方同版本源码，再执行构建。

```powershell
$env:GIT_CONFIG_COUNT='1'
$env:GIT_CONFIG_KEY_0='url.https://github.com/facebook/zstd.git.insteadOf'
$env:GIT_CONFIG_VALUE_0='https://gitee.com/yanshouwang/zstd.git'
flutter build windows --debug --no-pub
```

仅预览配置页时，可在启动前设置进程环境变量 `$env:ECHOTRACE_PREVIEW='1'` 跳过初始化时的自动数据库连接。正常启动沿用原有配置。

## 验证与隐私

独立运行 `flutter test --no-pub test/group_year_test.dart` 覆盖五种模块、时间边界、跨群热图隔离、多分片去重和界面配置。测试临时创建虚构的 SQLite 数据库。M2 的验证范围为合成数据和 Windows 窗口启动，真实微信版本兼容性仍需授权样本对账。请勿提交数据库、密钥、聊天内容、配置和本地日志。上游原有媒体和报告功能可能访问外部资源。

## 来源和许可

基于 [EchoTrace](https://github.com/ycccccccy/echotrace) v3.1.0，基线 [4716dd37ac44c4b15e4b1e0afa31ae3ec33ad2f4](https://github.com/ycccccccy/echotrace/commit/4716dd37ac44c4b15e4b1e0afa31ae3ec33ad2f4)，与 v3.1.0 标签树一致。保留上游 Git 历史、[MIT 许可证及 Copyright (c) 2025 EchoTrace](LICENSE)。稳定分支为 main，统计开发分支为 feature/statistics-engine。

新增词典来自 [Jieba v0.42.1](https://github.com/fxsjy/jieba/tree/v0.42.1)，Copyright (c) 2013 Sun Junyi，附带 [MIT 许可](assets/segmentation/LICENSE)。其余第三方组件、字体和原生库沿用各自许可。

后续规划包括经授权的不同微信版本备份对账、大群性能验证和离线报告组合导出。
