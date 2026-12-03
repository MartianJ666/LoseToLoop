# 失谐周期 · Lose To Loop

《失谐周期》是焜星 Quastars 制作的单机叙事解谜游戏。你在一家唱片行里接手一个没有寄件人的包裹，调查旧物、修复黑胶，听出录音里的差别，再把散落的记忆拼起来。故事围绕一个问题展开：我们如何面对自己的过去？

![雨夜唱片行](docs/images/record-shop.jpg)

游戏使用 Godot 开发，支持 Windows 和 Android。本仓库整理了 v1.0.2 正式工程、独立英文工程、Closing Track 音乐玩法 Demo，以及官网、宣传片和开发文档。它们的入口分别列在下面。

[官网](https://losetoloop.quastars.com/) · [TapTap](https://www.taptap.cn/app/958117) · [全流程实机](https://www.bilibili.com/video/BV1RDp16LE2o/) · [概念宣传 PV](https://www.bilibili.com/video/BV12GH96JEr3/)

## 游戏里有什么

谜题从唱片行里的物件展开。你会在木盒上复现旋律，修复唱片碎片，调整两侧录音的速度和起点，让声音里的事件对上；也会把录音与照片配对，整理记忆的顺序与联系。声音既是配乐，也是需要反复核对的线索。

关卡提供撤销、重做和提示回顾，解谜教学可以重新查看。听音操作会让背景音乐避让，配乐与音效可分别调整；需要时也可以打开视觉辅助线索。进度保存在本机。

| 旋律木盒 | 双侧录音同步 | 录音与记忆配对 |
| --- | --- | --- |
| ![旋律木盒](docs/screenshots/01-旋律木盒.png) | ![双侧录音同步](docs/screenshots/02-双侧录音同步.png) | ![录音与记忆配对](docs/screenshots/03-录音与记忆配对.png) |

## 从哪个工程开始

| 内容 | 工程与入口 | 说明 |
| --- | --- | --- |
| 正式游戏 | `godot_game/project.godot` → `scenes/main.tscn` | v1.0.2 主线，含中英文界面，Windows / Android |
| 独立英文主线 | `editions/english-v1.0.2/project/project.godot` → `scenes/main.tscn` | 固定英文，使用独立存档目录 |
| Closing Track Demo | 同一英文工程 → `scenes/jam_main.tscn` | 英文工程目前的默认运行入口；两轮空间聆听与声音筛选，包含离店结尾 |

Closing Track 是单独的玩法原型。玩家从柜台、窗边和门口挑选属于同一次经历的录音；正确保留片段后，RinGin 的配乐会逐步带出旋律与弦乐。这个 Demo 的规则、界面和存档与正式主线分开。

## 在本地运行

使用 Godot 4.7.2 打开上表对应的 `project.godot`，等待资源导入后运行。正式游戏直接按 F6 运行 `scenes/main.tscn`，或按 F5 使用项目默认入口。英文工程按 F5 会进入 Closing Track；要查看完整英文主线，请打开 `scenes/main.tscn` 后按 F6。

工程附带导出预设。先在 Godot 中安装匹配版本的导出模板；Android 还需要配置本机 JDK、Android SDK 和签名。公开副本已清空开发机的自定义模板绝对路径，默认使用本机安装的模板；团队原有定制模板及正式签名不在仓库里，按需在本机重新配置。

`tools/` 保留了部分构建、音频生成和校验脚本。这些脚本来自开发环境，其中一些仍引用原来的磁盘路径，运行前请检查路径配置。源码整理后做了文件与引用检查，没有把这次整理当成双端安装包的重新验收。

## 目录

```text
godot_game/                         正式游戏源码、运行素材与测试
editions/english-v1.0.2/project/      独立英文主线与 Closing Track Demo
website/public/                     官网静态页面和展示资源
trailer/                            宣传片制作源码与说明
game/                               早期网页原型
developer_logs/                     开发者日志及配图
docs/music/                         RinGin 分段、分轨交付说明与接入研究
docs/screenshots/                   正式游戏截图
tools/                              构建、音乐处理及校验脚本
```

运行所需的素材随各工程保留原路径，避免破坏 Godot 引用。导出包、视频成片、渲染帧、SDK、导入缓存、聊天记录、接口密钥和签名材料不纳入这份公开目录。仓库保留 GitHub 原有提交，再追加本次整理，不搬入本地数十 GB 的开发对象库。

## 团队与素材

| 成员 | 负责内容 |
| --- | --- |
| MartianJ | 程序、宣发及项目整合 |
| Amber | 策划、文案 |
| RinGin | 音乐 |

开发中使用了 AI 辅助编程、图像制作、文案修改和方案讨论。Closing Track 的音乐配置经过 Opus 顾问讨论，英文文案经过 Gemini 审写；它们是开发工具，游戏运行不依赖这些外部模型服务。

仓库保留既有的 [GPL-3.0 许可证](LICENSE)。字体和第三方组件的许可、来源说明分别放在各工程的 `licenses/` 目录；请同时查看这些文件。游戏品牌及原创内容归属焜星 Quastars，音乐由 RinGin 创作。
