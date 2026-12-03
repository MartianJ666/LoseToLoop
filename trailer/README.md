# 《失谐周期》宣传片

纯代码渲染的宣传片，约 93 秒，1920×1080 60fps，无声。实现方式参照 [mexicat/pdoom-video](https://github.com/mexicat/pdoom-video)（MIT，许可证见 `LICENSE-pdoom-video`）：每一帧都是时间 t 的确定性函数，浏览器预览和离线导出完全一致。

- `src/engine/`：渲染核心（three.js）。时间线、多子帧运动模糊、bloom/光晕/色差/颗粒后期、HUD。`gl.ts`、`post.ts`、`util.ts`、`glsl/common.ts` 取自 pdoom-video，配色改为本作色板。
- `src/scenes/`：每个镜头一个文件。`_kit.ts` 存放共用的平面设计元素和 GLSL（黑胶、涟漪），`_shop.ts` 是像素风唱片行与记忆房间。
- `src/timeline.ts`：剪辑表。剪点全部落在 80 BPM 的小节线上（每小节 3 秒），配乐按这个速度写就能对上画面。
- `scripts/render.ts`：离线渲染。无头 Chrome 渲染帧，通过 WebSocket 把原始帧传给 ffmpeg 编码。

## 使用

需要 Node 24+、Google Chrome 和 ffmpeg。

```sh
npm install
npx vite                      # 预览 http://localhost:5173 （空格播放，←/→ 跳转，[ ] 切镜头，h 隐藏 UI）
node scripts/render.ts sheet --from 0 --to 93 --n 32 --cols 8          # 接触表
node scripts/render.ts stills --t 12,40,85 --only parcel,needle,title  # 静帧
node scripts/render.ts video --samples 8 --out out/trailer.mp4         # 成片（RTX 5070 Ti 约 20 分钟）
```

英文名尚未定稿，目前使用项目文件夹名 `LOSE TO LOOP` 作为占位，在 `src/scenes/_kit.ts` 的 `EN_TITLE` 中修改。
