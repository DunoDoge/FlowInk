# Tasks

## 1. ARGB 纯规则与单测

- [x] 1.1 在 `harmony/entry/src/main/ets/model/ColorRules.ets` 增加 ARGB 规则并更新文件头说明：`composeArgb`（0–255 合成、越界夹取）、`argbChannels`（拆 A/R/G/B）、`formatArgbHex`（8 位大写、无 `#`）、`parseArgbHex`（3/4/6/8 位，允许前导 `#`，6 位按不透明，非法返回 `null`）、`sanitizeHexInput`（只留十六进制字符并截断）、`paletteIndexOf`（按 32 位全等查色板）、`gridColumnsForWidth`（`max(1, floor((width + 8) / 64))`）；用 `cd harmony; node tools/test.mjs --module entry` 确认既有用例不回归
- [x] 1.2 扩展 `harmony/entry/src/test/model/ColorRules.test.ets`，覆盖 3/4/6/8 位展开、带 `#`、大小写、`00000000`、非法长度（1/2/5/7 位与非十六进制字符）、`sanitizeHexInput` 截断、`paletteIndexOf` 命中与不命中、`gridColumnsForWidth` 在 290/314/400vp 下的列数；运行 `cd harmony; node tools/test.mjs --module entry` 全部通过

## 2. 颜色弹层两页与 ARGB 页

- [x] 2.1 在 `harmony/entry/src/main/ets/pages/CategoryPage.ets` 用 `customPage` 替代现有 `customMode` 的展开语义：`openPalette` 用 `paletteIndexOf` 决定初始页，非色板颜色直接进自定义页；打开时用 `argbChannels` 与 `formatArgbHex` 回填 A/R/G/B 与十六进制，`closePalette(true)` 仍回滚到 `paletteOriginal`；通过 `hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`（在 `harmony/` 内）编译通过
- [x] 2.2 重排颜色弹层的容器：标题文本在 `category_color` 与 `custom` 之间切换，左下按钮在 `custom` 与新增的 `color_presets` 之间切换，取消/确定不动；预设页与自定义页互斥渲染；真机点「自定义」「预设」确认标题、按钮与页面三处同步变化
- [x] 2.3 实现自定义页布局：120vp 预览条（整行）、`#` 加 8 位 TextInput（20fp，hint `FF2196F3`）、A/R/G/B 四条 0–255 Slider（16fp 标签与数值，左右 24vp、行间 12vp）；真机对照 `md_stub_colorchooser_custom.xml` 检查预览高度、行距与数值右对齐
- [x] 2.4 接通输入与联动：滑杆变化先 `composeArgb` 再回填 `formatArgbHex`；文本变化先 `sanitizeHexInput` 再 `parseArgbHex`，解析成功才改颜色并同步滑杆，失败保留上一有效色且不改写合法文本；6 位输入 alpha 取 255；真机验证连续拖动 A/R/G/B 不卡顿、快速输入 8 位不丢字符、输入 5 位不改色
- [x] 2.5 新增文案 `color_presets`（base `Presets`、`zh_CN` 预设、`zh_TW` 預設）与 `zh_TW` 的 `custom`（自訂，供自定义页标题），手工加入 `harmony/AppScope/resources/` 三个目录后运行 `cd harmony; node tools/migrate-strings.mjs --check` 通过（脚本保留手工文案）
- [x] 2.6 更新 `harmony/docs/ui-parity.md` 的 CG-2、CG-9、CG-10 与 `harmony/docs/ui-baseline.md` 的分类颜色说明：写清预设页/自定义页两页、120vp 预览、8 位十六进制、A/R/G/B 滑杆、标题与按钮互换、两处豁免；同组补 `docs/screenshots/category/harmony-argb.jpeg` 并在条目中引用，核对引用的文件名真实存在

## 3. alpha 的保存与显示

- [x] 3.1 修改 `harmony/entry/src/main/ets/model/ListModel.ets` 的 `argbCss`：alpha 为 255 时保持现有 `#RRGGBB` 输出，否则输出 8 位大写 `#AARRGGBB`；在 `harmony/entry/src/test/model/ListModel.test.ets` 增加 `argbCss(0x80ff5722) === '#80FF5722'`、alpha 255 不变、alpha 0 三个用例，运行 `cd harmony; node tools/test.mjs --module entry` 通过
- [x] 3.2 复核 `harmony/entry/src/main/ets/pages/EditPage.ets` 的 `updateCategoryStrip` 与 `harmony/entry/src/main/ets/pages/Index.ets` 的卡片背景都直接使用 `argbCss`/`item.background`，确认无需额外改动；真机把某分类 alpha 设为 128 后回到列表与编辑页，确认卡片背景与色条都是半透明而不是不透明

## 4. 预设色板几何与弹层宽度

- [x] 4.1 颜色弹层宽度改为 `86%` 且 `maxWidth 356vp`，去掉外层统一 24vp 内边距，改为标题 24vp、网格 16vp、自定义页滑杆区 24vp、底部按钮 24vp；真机在宽度 360vp 与约 412vp 两种窗口下确认弹层两侧留白与安卓公式 `min(屏幕宽 - 56dp, 356dp)` 一致
- [x] 4.2 色板从固定 5 列 `Grid` 改为按可用宽度计算列数：`onAreaChange` 记录宽度，用 `gridColumnsForWidth` 生成 `columnsTemplate`，色圆固定 56vp 居中、间距 8vp、内边距 16vp，去掉 196vp 固定高度与 40vp 圆；真机确认参考宽度下 5 列、360vp 下 4 列，且弹层不溢出
- [x] 4.3 选中环随 56vp 圆调整（约 32vp 内圈、3vp 白色描边），与 `docs/screenshots/category/android-colors.png` 对照；更新 `ui-parity.md` 的 CG-2/CG-4 并重拍 `harmony-colors.jpeg`、新增 `harmony-argb.jpeg`，确认两个条目引用的截图与实际一致

## 5. 集成验收

- [x] 5.1 在 `harmony/` 下依次运行 `node tools/test.mjs --module entry`、`node tools/check-layers.mjs`、`node tools/migrate-strings.mjs --check`、`hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`，全部通过
- [x] 5.2 真机走查 spec 的全部场景：预设色打开预设页并带环、非色板色直接进自定义页、两页切换时标题与按钮互换、8 位/6 位/非法十六进制、取消与系统返回回滚、新建分类随机预设色、alpha 128 保存后色圆/列表背景/编辑页色条一致、alpha 255 历史颜色显示不变；记录与安卓 `android-colors.png` 的对照结论
- [x] 5.3 检查 `harmony/docs/ui-parity.md` 与 `harmony/docs/ui-baseline.md` 中本轮改动的每一条都附了真实截图或明确标注「未验证」；补 `docs/screenshots/category/android-argb.png` 时同时更新截图清单一行

## Workflow follow-up

- 评审通过后归档变更，并确认 `openspec/specs/note-organization/spec.md` 已合入本轮新增要求。
