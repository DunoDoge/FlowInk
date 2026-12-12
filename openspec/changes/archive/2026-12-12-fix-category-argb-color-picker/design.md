# Design

## Context

`CategoryPage` 的颜色弹层目前把 19 色 grid 常驻，`customMode` 只控制三条 R/G/B 滑杆是否显示，[applyRgb](harmony/entry/src/main/ets/pages/CategoryPage.ets#L432-L435) 固定把 alpha 写成 `0xFF`；弹层宽度固定 82%、内边距 24vp、色圆 40vp 固定 5 列。颜色值本身是 32 位 ARGB，保存为带符号十进制字符串，列表卡片背景与编辑页色条都经 [argbCss](harmony/entry/src/main/ets/model/ListModel.ets#L352-L359) 转成 `#RRGGBB`，alpha 在那里被丢掉。弹层没有十六进制输入与预览，所以「自定义」只能调 RGB，与安卓的 ARGB 页不是同一形态。

安卓参考实现是 `CategoryActivity` 调用 MaterialDialogs 0.9.6.0 的 `ColorChooserDialog`：预设页与自定义页在同一个弹层内切换；自定义页布局在 `md_stub_colorchooser_custom.xml`，网格在 `md_stub_colorchooser_grid.xml`，相关尺寸 `md_title_frame_margin_bottom=12dp`、`md_content_textsize=16sp`、`md_title_textsize=20sp`、`md_colorchooser_circlesize=56dp`，弹层宽度公式为 `min(屏幕宽 - 56dp, 356dp)`。颜色在列表卡片、标题色条上都直接使用完整 ARGB（`NoteAdapter`、`DetailFragment.setTagMarkerColor`），所以 alpha 必须端到端成立。

约束：界面状态管理只用 V2；页面只做展示与转发，可单测的规则放纯函数；新增文案走字符串资源；不改数据库结构、备份 JSON 与颜色存储格式。

## Goals / Non-Goals

**Goals:**

- 一个弹层内的预设页/自定义页与安卓 `ColorChooserDialog` 对齐，包括标题与左下按钮的互换、非色板颜色直接进自定义页。
- 自定义页提供预览、8 位十六进制与 A/R/G/B 四条滑杆，alpha 可保存。
- 分类颜色在色圆、列表卡片背景、编辑页色条上按同一 ARGB 渲染。
- 预设色板按 56vp 圆与容器宽度自动列数，不再固定 5 列。
- parity 文档的结论与截图一一对应，避免再次误判。

**Non-Goals:**

- 不抽公共颜色选择组件；涂鸦页继续使用 HoloColorPicker 式 HSV 面板。
- 不给抽屉里的分类加颜色（当前未使用分类色，属独立 parity 项）。
- 不复刻安卓「自定义页不可见且未选中预设时确定不生效」的补丁语义（见决策 5）。
- 不改分类名称校验、删除确认、「分类为」对话框与创建入口。

## Decisions

### 1. 两页放在同一个弹层里，用当前颜色决定初始页

`CategoryPage` 只增加一个页面状态（`customPage: boolean`）与 A/R/G/B/hex 四个显示值，不新增路由或第二层弹层。打开弹层时用纯函数判断当前颜色是否为 19 色之一：是则显示预设页并画选中环，否则直接显示自定义页。

这与库的行为一致：`onCreateDialog` 在预选色于 `colorsTop`/`colorsSub` 中找不到时调用 `toggleCustom()`，直接落在自定义页。备选方案是「永远先开预设页」，但那会让自定义色的用户每次多点一次，且与 Android 打开状态不同。

### 2. 标题与左下按钮互换，文案走资源

预设页标题用现有 `app.string.category_color`（颜色），自定义页标题用现有 `app.string.custom`（自定义）；左下按钮在预设页用 `app.string.custom`、自定义页用新增的 `app.string.color_presets`（Presets / 预设 / 預設）。取消与确定复用 `cancel`、`ok`。对应库的 `customBtn = md_custom_label`、`presetsBtn = md_presets_label` 在 `toggleCustom` 中同时被设成标题与 NEUTRAL 按钮。

备选方案是标题保持不变、只切换按钮，但与库行为不符，也没有必要省这一处。

### 3. 布局参数直接取库的 dimens 与布局

| 元素 | 安卓 | 鸿蒙 |
| --- | --- | --- |
| 弹层宽 | `min(屏幕宽 - 56dp, 356dp)` | `86%` 且 `maxWidth 356vp` |
| 预设网格 | 56dp 圆、8dp 间距、16dp 内边距、`auto_fit` | 56vp 圆、8vp 间距、16vp 内边距、按宽度算列数 |
| 选中环 | 白色圆环，随圆等比 | 32vp 内圈、3vp 白色描边 |
| 预览 | 120dp 高、整行 | 120vp、整行 |
| 十六进制 | `#` + EditText，20sp，hint `FF2196F3`，最多 8 位 | `#` Text + TextInput，20fp，hint 同值，最多 8 位 |
| 滑杆 | A/R/G/B，16sp 标签与数值，左右 24dp，行间 12dp | 同尺寸；Slider 0–255，选中轨道用 `colorAccent`（对齐 SeekBar 的 tint） |

弹层宽度必须一起改：82% 在 412vp 宽的设备上只有 338vp，减去 16vp×2 的内边距后放不下 5 个 56vp 圆（需要 312vp，可用 306vp），会退化成 4 列，与安卓截图的 5 列不一致；改成 `min(86%, 356vp)` 后列数与安卓公式一致，360vp 窄屏仍会是 4 列，与安卓同样退化。备选方案是保留 82% 并把网格内边距压到 12vp 凑 5 列，但那会改变网格留白，不如直接对齐宽度。

### 4. 十六进制输入与滑杆的联动

`hexText` 是输入框的唯一文本源，A/R/G/B 与 `colorValue` 是数值源：

- 滑杆变化：先 `composeArgb` 得到新颜色，再回填 `formatArgbHex` 的 8 位大写文本，预览与色圆同时更新。
- 文本变化：先 `sanitizeHexInput`（只保留十六进制字符、超过 8 位截断），再 `parseArgbHex`；只有解析成功才改颜色并同步滑杆，解析失败保持上一个有效色。
- 6 位输入按 `#RRGGBB` 处理，alpha 取 255；3/4 位按 `#RGB`/`#ARGB` 展开，与 `android.graphics.Color.parseColor` 一致。
- 合法输入不回写文本，避免光标跳动；输入框用 `maxLength(8)` 与十六进制 `inputFilter` 从源头限制，`sanitizeHexInput` 只在过滤或截断时回写兜底。

与安卓的差异：安卓的 TextWatcher 对每次按键直接 `Color.parseColor`，失败就落到黑色，打字过程会闪黑，也可能把不完整的输入存成黑色。本实现保留上一个有效色，并在 parity 表登记为有意偏差。备选方案是逐字复刻闪黑，但那会把上游缺陷带进来，收益为零。

### 5. 确定/取消语义保持现状，不复刻 `shouldApplyColor`

确定应用弹层里当前显示的颜色，取消/遮罩/系统返回回滚到打开前的值。Android 在 #1019 之后要求「自定义页可见或选中过预设」才应用，导致「改完自定义→切回预设→确定」什么都不发生；这个补丁是对 `getSelectedColor` 回退到主题色的补救，本实现没有这个回退问题，因此不复刻，并在 parity 表登记为豁免。

### 6. alpha 端到端

存储不变：`String(colorValue | 0)` 已经是带符号十进制 ARGB，导入侧 `parseCategoryColor` 也支持 `#AARRGGBB`。需要改的是显示：

- `argbCss` 在 alpha 为 255 时保持现有 `#RRGGBB`（既有测试与截图不变），否则输出 8 位大写 `#AARRGGBB`。
- 列表卡片背景（`ListItem.background`）与编辑页色条（`categoryStrip`）都走 `argbCss`，改一处即可；桌面卡片的 `CardRules` 已经输出 `#AARRGGBB`，不动。
- `contrastOn` 继续按 RGB 亮度算前景色，与安卓 `ColorsUtil` 相同；半透明背景的实际对比度取决于底层背景，这是安卓既有行为，文档注明即可。

备选方案是保存 alpha 但显示时强制不透明，那会让「ARGB」名不副实，也让用户无法预期保存结果，否决。

### 7. 色板列数用测量宽度计算

网格改用 `onAreaChange` 记录可用宽度，列数 = `max(1, floor((width + 8) / (56 + 8)))`，`columnsTemplate` 由列数生成，色圆固定 56vp 居中。这等价于 `FillGridView` 的 `columnWidth=56dp` + `auto_fit` + `stretchMode=columnWidth`，列数随设备宽度变化（参考设备 5 列，360vp 设备 4 列）。

备选方案是换行 `Flex` + 外边距，但边缘外边距会吃掉可用的 2vp，导致 412vp 设备上从 5 列掉到 4 列，需要再调内边距补偿，不如直接按宽度算列数准确。

### 8. 纯函数放在 `ColorRules.ets`，不新建模块

新增 `composeArgb`、`argbChannels`、`formatArgbHex`、`parseArgbHex`、`sanitizeHexInput`、`paletteIndexOf`、`gridColumnsForWidth`，与现有 `hsvHex` 放在一起，单测扩展现有 `ColorRules.test.ets`。这样不需要改 `List.test.ets` 的登记，也不引入新的目录层级；`argbCss` 仍留在 `ListModel.ets`（它服务于列表展示），只增加 alpha 分支与其测试。

`parseArgbHex` 与 `gridColumnsForWidth` 的对等性用手写表驱动测试，没有按 `CONVENTIONS.md` 的 oracle 约定生成对照数据：参考实现分别是 Android 框架的 `Color.parseColor` 与 `GridLayout`，`android.jar` 只有 stub，主机上无法直接运行。测试覆盖 3/4/6/8 位、非法长度与边界宽度，足以锁定当前实现的契约。

### 9. 不抽公共组件

颜色弹层只有 `CategoryPage` 一个消费者，抽成 `components/ColorChooserDialog.ets` 需要把色板、页面选择、回滚、返回键分层与资源都搬出去，而当前没有第二个调用点。等出现第二个使用场景（例如笔记颜色）再抽。

## Risks / Trade-offs

- **[半透明分类色影响可读性]** → 与安卓一致，属于用户自己的选择；`contrastOn` 不变并在 parity 文档说明，不额外做对比度纠正。
- **[受控 TextInput 的光标与输入法]** → 只在过滤/截断时回写文本，合法输入不回写；真机验证中文输入法下输入十六进制不会丢字符，必要时改用 `inputFilter`。
- **[窄屏列数变少、弹层变高]** → 与安卓 `auto_fit` 行为一致；走查 360vp 设备，确认弹层仍完整显示。
- **[弹层宽度从 82% 改为 `min(86%, 356vp)`]** → 现有分类截图会变化，需要重拍并同步 CG-4；若 86% 在窄屏上过宽，回退到 82% 并重新核对列数。
- **[没有安卓自定义页截图]** → 先按 `md_stub_colorchooser_custom.xml` 实现，走查时从安卓端补 `android-argb.png`；若暂时拿不到，parity 备注注明对照来源是库布局而非截图。
- **[再次凭假设标注「已修复」]** → 本次要求每条改动的 parity 结论都附对应截图文件名，没有截图的条目标注「未验证」。

## Migration Plan

无数据迁移：旧分类颜色的 alpha 都是 `0xFF`，`argbCss` 走原分支，显示不变。上线步骤为纯函数与单测 → 弹层两页与 ARGB 页 → `argbCss` 与列数 → 文案/文档/截图。回滚只需还原 `CategoryPage.ets`、`ColorRules.ets`、`ListModel.ets`、字符串与文档，不涉及数据库。
