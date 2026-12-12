# Proposal

## Why

分类颜色弹层与安卓版不一致：当前「自定义」只是在同一页展开 R/G/B 三条滑杆，alpha 固定为 `0xFF`，没有颜色预览与十六进制输入；安卓的 MaterialDialogs `ColorChooserDialog` 是把 19 色预设页整页切换成 ARGB 页（120dp 预览、8 位十六进制、A/R/G/B 四条滑杆），alpha 可以保存并参与列表与色条的渲染。`docs/ui-parity.md` 的 CG-2/CG-10 与 `docs/ui-baseline.md` 把这一状态误记为「已修复/一致」，所以缺口一直没有被发现。预设色圆也用 40vp 固定 5 列，与安卓 `56dp` 圆、`8dp` 间距、按宽度自动列数不一致。

## What Changes

- **颜色弹层改为两页**：预设页（19 色 grid）与自定义页在同一弹层内切换；进入自定义页后色板隐藏。标题在「颜色」与「自定义」之间切换，左下按钮在「自定义」与「预设」之间切换（对应库的 `md_custom_label` / `md_presets_label`），取消与确定保持原位。
- **ARGB 自定义页**：120vp 颜色预览条、`#` 前缀的 8 位十六进制输入（hint `FF2196F3`）、A/R/G/B 四条 0–255 滑杆（16sp 标签与数值），内边距与行距按库布局（左右 24vp、行间 12vp）。
- **打开时的页面选择**：当前颜色是 19 色预设之一时打开预设页并显示选中环；不在色板里时直接打开自定义页，十六进制与滑杆回填当前 ARGB。
- **alpha 可保存、可显示**：颜色以带符号十进制 ARGB 写入（格式不变），列表卡片背景与编辑页分类色条在 alpha 非 255 时按 `#AARRGGBB` 渲染，不再被抹成不透明。
- **预设色板几何**：56vp 圆、8vp 间距、16vp 内边距，列数随弹层宽度自动变化（对应 `md_colorchooser_circlesize` 与 `FillGridView` 的 `auto_fit`）。
- **文档与截图**：更正 `docs/ui-parity.md` 的分类条目与 `docs/ui-baseline.md` 的说明，补安卓自定义页与鸿蒙 ARGB 页截图，避免再次凭假设判定「已修复」。
- **不照抄的两处安卓行为**（在 parity 表记为豁免）：十六进制输入不完整/非法时颜色跳黑（本实现保留上一个有效色）；点过自定义再切回预设页后确定不生效（本实现确定始终应用当前显示的颜色）。

明确不做：不抽公共颜色选择组件（只有分类页使用，涂鸦页是 HoloColorPicker 的 HSV 面板，语义不同）；不改数据库结构、备份 JSON 与分类颜色存储格式；不改抽屉分类的配色（当前未使用分类色，属另一项 parity 工作）；不改分类名称、删除与「分类为」对话框的既有行为。

## Capabilities

### New Capabilities

（无）

### Modified Capabilities

- `note-organization`: 新增「分类颜色弹层」要求，规定预设页/自定义页的结构、120vp 预览、8 位十六进制、A/R/G/B 滑杆、标题与左下按钮互换、非色板颜色直接进入自定义页，以及自定义颜色按 ARGB 保存并参与显示。

## Impact

- 代码：`harmony/entry/src/main/ets/pages/CategoryPage.ets`（弹层两页、ARGB 页、色板几何）、`harmony/entry/src/main/ets/model/ColorRules.ets`（ARGB 合成/格式化/解析纯函数）、`harmony/entry/src/main/ets/model/ListModel.ets`（`argbCss` 保留 alpha）；`EditPage.ets` 的分类色条经同一函数自动生效，只需复核。
- 测试：`harmony/entry/src/test/model/ColorRules.test.ets`（ARGB 规则）、`harmony/entry/src/test/model/ListModel.test.ets`（半透明背景色）。
- 文案：`harmony/AppScope/resources/` 新增「预设」文案（至少 base 与 `zh_CN`，按约定同时补 `zh_TW`），手工添加后重跑 `migrate-strings.mjs` 会保留。
- 文档：`harmony/docs/ui-parity.md`、`harmony/docs/ui-baseline.md`、`harmony/docs/screenshots/category/`。
- 兼容性：不改数据库与备份格式；已有分类颜色的 alpha 都是 `0xFF`，显示结果不变；`#AARRGGBB` 颜色在导入侧已有解析与单测。
- 验证：`cd harmony` 后 `node tools/test.mjs --module entry`、`node tools/check-layers.mjs`、`node tools/migrate-strings.mjs --check`，以及 `hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`；真机走查预设/自定义切换、hex 输入、A/R/G/B、取消回滚、非色板色打开、alpha 保存后的列表与色条。
