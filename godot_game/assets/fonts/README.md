# 游戏字体

当前使用 HarmonyOS Sans SC 的 Regular（正文）、Medium（辅助信息与普通操作）、Bold（标题与句内关键线索）三档真实字重，来自华为官方字体包：
https://developer.huawei.com/images/download/general/HarmonyOS-Sans.zip

字体文件未修改、未裁剪。原始许可位于 `../../licenses/HarmonyOS-Sans-LICENSE.txt`。
Copyright 2021 Huawei Device Co., Ltd.

关闭 MSDF，保留灰度抗锯齿与字体导入中的 hinting、子像素设置。
`main.gd:fit()` 根据实际渲染缓冲中的 UI 缩放同步更新三种字重的 FontFile.oversampling，
使普通 Label 与 CanvasItem.draw_string 都使用足够精细的字形缓存。

`text.ttf` 是旧版对比诊断保留的 Noto Sans SC，不再用于游戏且排除在发行包之外。
