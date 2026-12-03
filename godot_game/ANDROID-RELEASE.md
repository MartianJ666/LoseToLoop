# 安卓发行固定配置

自 0.4.7 / versionCode 12 起，后续安卓正式包沿用以下配置，除非团队明确要求更换：

- 包名：`com.quastars.losetoloop`
- 应用名称：失谐周期
- 签名：`signing/quastars-prod.jks`，别名 `Quastars-Prod`
- 图标：团队提供的蓝红橙光轨黑胶图片，原图存于 `assets/branding/android-icon-source.png`
- 原图 SHA256：`7a8581a466e7dbb4e51877cf6cb359a6e3be096adac2c1c737a4a4075d211aa3`
- 传统图标直接使用原图；自适应图标提供留出安全边距的前景及底色，避免唱片被系统圆形遮罩过度裁切。
- Android 13 主题图标采用从原图导出的黑胶单色透明度图层，避免回退至 Godot 标志。
- 未来构建继续递增 versionCode，不能退回 11 或重复发布低构建号。

在 `export_presets.cfg` 的 Android 预设配置包名及四个图标路径。`tools/build_game.ps1` 会验证固定包名、图标路径和原图哈希；`tools/verify_android_release.py` 从当前导出预设读取版本及 APK 路径并核验产物。

图标层可通过 `tools/prepare_android_icons.gd` 重新生成，仅执行确定性的缩放与留边。生成规则参考 [Godot Android 图标文档](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html#providing-launcher-icons)。

旧 `top.quastars.losetoloop` 与新包名是两个应用，可以共存，安卓不会自动迁移其私有存档。历史发布包保留原包名，不修改历史记录。
