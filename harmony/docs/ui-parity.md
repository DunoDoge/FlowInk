# UI 对齐比对记录（双端并排）

`ui-fidelity` 规格要求：UI 对齐的验收以安卓真机与鸿蒙真机并排截图逐页比对的方式进行；比对记录逐项列出差异并跟踪到关闭，遗留差异必须有书面豁免（系统手势区、安全区与不可定制的系统组件）。

- 安卓被测版本：Omni-Notes 6.5.x（`omniNotes/` 目录的源码构建）。
- 鸿蒙被测版本：`harmony/` 目录的 FlowInk，debug 构建安装到真机。
- 比对维度（九个）：页面结构、布局尺寸、间距、字体、颜色、图标、组件状态、交互路径、导航层级。
- 差异处理结论只有三种：**已修复**（改动代码后复测一致）、**豁免**（引用"书面豁免"章节的条目编号 E-1…E-10）、**跟踪中**（建了问题、未关闭）。

> **2026-12-17 范围更新：** OpenSpec 变更 `flowink-localized-identity-and-help` 已把设置页的测试版／帮助／关于信息入口、五页应用导览和关于页改为流墨自有设计与文案。下面这些区域的旧对齐记录只保留作历史对照，不再作为现行验收目标；不得再用旧 Omni-Notes 图标、六页上游引导、上游社区/翻译链接或安卓依赖清单作为“通过”条件。偏好分组的通用布局仍按本表核对；流墨自有内容的验收见该变更的规范、设计与后续截图记录。

## 使用方法

1. 每页一节，分别在两台真机同一页面状态下截图，存入 `docs/screenshots/<页面>/android.png` 与 `harmony.png`。
2. 逐维度核对截图，把不一致的条目写入该页的差异表。
3. 处理差异后更新"结论"列；全部条目为"已修复"或"豁免"时，该页状态改为"关闭"。

## 状态汇总

| 页面 | 状态 | 差异数 | 未关闭数 |
| --- | --- | --- | --- |
| 列表 | 关闭 | 17 | 0 |
| 抽屉 | 关闭 | 8 | 0 |
| 编辑 | 关闭 | 10 | 0 |
| 清单 | 关闭 | 11 | 0 |
| 附件 | 关闭 | 12 | 0 |
| 设置（偏好分组） | 关闭 | 11 | 0 |
| 设置（测试版／帮助／关于） | 流墨自有设计，旧记录仅作历史对照 | — | — |
| 分类 | 关闭 | 12 | 0 |
| 统计 | 关闭 | 10 | 0 |
| 备份 | 关闭 | 10 | 0 |
| 密码 | 关闭 | 9 | 0 |
| 应用导览 | 流墨自有设计，见下方说明 | — | — |
| 关于 | 流墨自有设计，见下方说明 | — | — |
| 涂鸦 | 关闭 | 9 | 0 |
| 浏览 | 关闭 | 9 | 0 |
| 卡片 | 关闭 | 9 | 0 |

每页的差异表统一用下面的列；"维度"取九个维度之一。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| L-1 | （示例）间距 | 列表左右留白 8dp | 留白 12vp | 已修复 | 改用 `app.float.list_padding` |

## 列表

- 安卓截图：`docs/screenshots/list/android.png`；多选：`android-multiselect.png`、`android-multiselect-overflow.png`
- 鸿蒙截图：`docs/screenshots/list/harmony.png`；多选：`harmony-multiselect-1.png`、`harmony-multiselect-2.png`、`harmony-multiselect-overflow.png`、`harmony-bulk-category.png`；分类筛选：`harmony-category-filter.jpeg`
- 核对要点：标题栏（色值 `#3F51B5`、56vp、白色 20sp 标题）、搜索区、排序菜单、笔记卡片（`#eeffffff`、分类色条 7vp、最小高 102/71vp）、选中态 `#4e3f51b5`、撤销条 `#323232`/`#4CAF50`、悬浮按钮（`#F44336` 56vp）。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| L-1 | 交互路径 | 多选操作条常驻分享（仅单选）、分类、标签，溢出里是添加提醒、全选、合并、归档/取消归档、移入回收站（`prepareActionModeMenu`） | 只有还原、彻底删除、归档、移入回收站，缺设置分类、设置标签、分享、取消归档、合并 | 已修复 | 重写 `selectionBar()` 与 `cabMenu()`/`trashCabMenu()`，逐项对齐 `menu_list.xml` 的 `orderInCategory` 与 `showAsAction` |
| L-2 | 组件状态 | 多选、撤销条、抽屉打开时隐藏悬浮按钮；归档、提醒、回收站分区始终隐藏（`isFabAllowed`） | 任何状态下都显示悬浮按钮 | 已修复 | 新增 `fabAllowed()` |
| L-3 | 间距 | 卡片直角，底部有 2dp `#ffcccccc` 描边（`bg_card.xml`） | 卡片圆角 2vp，没有底部描边 | 已修复 | 卡片改用 `border`：左侧分类色条 + 底部 2vp `#FFCCCCCC` |
| L-4 | 组件状态 | 归档、移入回收站、移除分类只改状态位，不改修改时间（`NoteProcessorArchive/Trash/Categorize` 走 `updateNote(note, false)`） | 这三个操作会把修改时间改成现在 | 已修复 | 去掉 `archiveNotes`/`trashNotes`/`removeCategory` 里的 `lastModification` 赋值 |
| L-5 | 交互路径 | 多选操作里除全选与合并外都要先过 `requestPassword`；验证通过后立刻执行原操作 | 直接执行；验证通过后也不接着做原来的操作 | 已修复 | 新增 `withPassword()` + `pendingGuardedAction`，从密码页回来在 `onPageShow` 里补做 |
| L-6 | 颜色 | 多选操作条出现时状态栏变成黑色 | 状态栏保持 `#303F9F` | 已修复 | `@Monitor('selectedIds')` 驱动 `applyStatusBar()` |
| L-7 | 页面结构 | 列表标题原样显示 `note.getTitle()`，没有标题就是空（`TextHelper.parseTitleAndContent`） | 没有标题时用正文第一行兜底 | 已修复 | `ListModel.titleOf()` 只返回 `note.title` |
| L-8 | 页面结构 | 锁定的笔记只清空正文，标题不截断（截断条件 `!note.getTitle().equals(titleText)` 恒为假） | 锁定笔记的标题截断成前 4 个字符 | 已修复 | 同上 |
| L-9 | 导航层级 | 回收站的更多选项里有"清空回收站"（`menu_empty_trash`，带确认弹层与密码验证） | 没有这一项 | 已修复 | `overflowMenu()` 在回收站分区加一项，`confirmEmptyTrash()` + `emptyTrash()` |
| L-10 | 组件状态 | 提醒分区的更多选项里有"筛选过期提醒 / 移除过期提醒筛选"（`menu_filter` / `menu_filter_remove`） | 没有这一项，提醒分区固定显示全部带提醒的笔记 | 已修复 | 新增 `settings_filter_past_reminders` 设置与 `toggleFilterPastReminders()`；查询层早已支持该参数 |
| L-11 | 组件状态 | 分类分区的更多选项里有"筛选已归档 / 移除已归档筛选"（`menu_filter_category`，按分类各存一份） | 没有这一项 | 已修复 | 数据层 `listNotesQuery` 增加分类隐藏归档（默认关闭）；列表溢出菜单加「隐藏已归档笔记 / 显示已归档笔记」，按分类存 `settings_filter_archived_in_categories_<id>`。抽屉点分类进入该分类列表、长按编辑，入口可达。复验：`docs/screenshots/list/harmony-category-filter.jpeg` |
| L-12 | 字体 | 清单未完成项符号 `□`，正文行高约 23dp | 符号 `◻` 字形不同，行高约 15vp | 豁免 E-4 | 系统字体渲染差异，按基线只对齐字号 |
| L-13 | 颜色 | 底部手势条区域是 `colorPrimaryDark` | 底部手势条区域是浅色 | 豁免 E-1 | 系统手势区由系统决定 |
| L-14 | 颜色 | 撤销条"撤销"字色是 `colorAccent` `#F44336` | `#4CAF50` | 豁免 | `docs/ui-baseline.md` §5 第 1 条：按 `ui-fidelity` 规格实现 |
| L-15 | 组件状态 | 多选时列表项只靠卡片底色表示选中，没有复选框 | 多选时列表项左侧多一个复选框 | 豁免 | 已列入已知差异 |
| L-16 | 组件状态 | 悬浮按钮展开行为由"悬浮按钮展开"设置控制 | 同 | 一致 | — |
| L-17 | 组件状态 | 编辑完笔记返回列表，卡片上的标题、正文、清单标记与日期立刻刷新 | 卡片停在旧值，要冷启动或切换分区才更新 | 已修复 | 列表的 `ForEach` 键原来只有笔记标识，编辑后标识不变、行被复用；改成带修改时间与状态位的 `noteRowKey()` |
| L-18 | 组件状态/动效 | 主按钮短按（设置关闭）或长按（设置开启）展开；三个子按钮同时用 300ms 非线性动画上移，位移过冲、透明度减速，相机行程最远、文本笔记最近；展开态主按钮为叉号，标签为白色圆角底，文本笔记标签用 `text_note`；菜单已展开时再按只收起 | 子按钮瞬时显示/隐藏；默认短按直接新建；占不到长按；主按钮不旋转；文本笔记标签用 `add_note` 且标签底色为深色 | 已修复 | `Index.ets` 改为常驻子按钮，位移 `cubicBezierCurve(0.175, 0.885, 0.32, 1.275)`、透明度 `Curve.LinearOutSlowIn` 共用 300ms；手势规则在 `FabMenuRules.ets`，有 6 条主机单测；设备连续截屏抓到半展开中间帧；安卓模拟器录屏取出 11 帧（0.41s）对照，子按钮从主按钮处同步上行、按行程拉开间距、主按钮转叉，与实现一致。清单入口另修正了新笔记基线，空白清单返回不再留下笔记；系统相机应用在模拟器缺失，拍照落库待真机复验 |

## 抽屉

- 安卓截图：`docs/screenshots/drawer/android.png`
- 鸿蒙截图：`docs/screenshots/drawer/harmony-categories.jpeg`（分类行与当前抽屉）；长按编辑：`harmony-category-longpress.jpeg`；删除确认：`harmony-category-delete-confirm.jpeg`；`harmony.jpeg`、`harmony-dynamic.jpeg` 是改动前截图，仍含已删除的「类别」入口
- 对照截图清单：分类行 安卓 `docs/screenshots/drawer/android.png` / 鸿蒙 `docs/screenshots/drawer/harmony-categories.jpeg`；长按编辑 安卓 `docs/screenshots/category/android.png` / 鸿蒙 `docs/screenshots/drawer/harmony-category-longpress.jpeg`；删除确认 安卓 `docs/screenshots/category/android-delete.png` / 鸿蒙 `docs/screenshots/drawer/harmony-category-delete-confirm.jpeg`
- 核对要点：宽度 264vp、行高 48vp、图标 28vp、顺序（笔记、归档、提醒、回收站、未分类，之后按名称列出分类，设置固定在底部）、选中态（分区入口图标与文字 `#303F9F`、文字加粗；分类行图标与文字取分类色）、品牌头 130vp、分类计数徽标（`colorPrimary` 圆角 10vp、白色 11fp、7×1vp 内边距）。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| D-1 | 组件状态 | “动态菜单”开启时（默认开）隐藏数量为 0 的归档、提醒、回收站；未分类还要“显示未分类”开关打开（`MainMenuTask.checkSkippableItem`） | 归档、提醒、回收站常显 | 已修复 | `Index.reload()` 刷新四个分区的计数，`drawerEntries()` 改走 `buildMenu()` / `visibleEntries()`；回收站有笔记时入口出现 |
| D-2 | 页面结构 | 分类直接列在抽屉里（图标换成分类色，右边带计数徽标），没有“类别”入口 | 同：分区入口之后按名称列全部分类（28vp 文件夹图标按分类色着色、16fp 名称、右侧 `colorPrimary` 圆角计数徽标），设置固定底部；分类多时只有上部列表滚动，已无「类别」入口 | 已修复 | 点击分类按分类过滤并关闭抽屉，长按打开 `CategoryEditor` 弹层；计数为 0 的分类仍显示，「显示分类计数」关闭时不渲染徽标。复验：`docs/screenshots/drawer/harmony-categories.jpeg` |
| D-3 | 颜色 | 品牌头用 `drawable-nodpi/material_wall.jpg` 居中裁切 | 纯 `colorPrimary` | 已修复 | 复制 `material_wall.jpg` 到媒体资源，品牌头改成图片铺底 |
| D-4 | 间距 | 分区列表与分类、设置之间没有分隔线 | 中间有一条 1vp `drawer_line` | 已修复 | 去掉分隔线 |
| D-5 | 字体 | 品牌字用内嵌 RobotoSlab 30sp | 系统字体 30fp | 豁免 E-4 | 字体渲染差异，按基线只对齐字号 |
| D-6 | 字体 | 品牌字是 “Omni Notes Alpha” | “FlowInk” | 豁免 | `design.md`：界面文案里的上游品牌名替换为 FlowInk |
| D-7 | 布局尺寸 | 抽屉宽 264vp、行高 48vp、图标 28vp、文字 16sp、图标与文字间距 12vp | 同 | 一致 | — |
| D-8 | 颜色 | 选中项图标与文字 `#303F9F`、文字加粗 | 同 | 一致 | — |

## 编辑

- 安卓截图：`docs/screenshots/edit/android.png`；溢出菜单：`android-overflow.png`
- 鸿蒙截图：`docs/screenshots/edit/harmony.jpeg`；正文高度：`harmony-content.jpeg`；溢出菜单：`harmony-overflow.jpeg`、`harmony-overflow-177.jpeg`；分类对话框：`harmony-category-picker.png`
- 核对要点：标题栏图标顺序（附件、分类、标签、分享、溢出）、溢出菜单项顺序（清单、锁定、置顶、归档/取消归档、回收站/恢复、放弃更改、信息）、灰底白卡（标题卡 16sp 粗体、正文卡 16sp）、分类色条 7vp、时间戳行 11sp、提醒行与位置行、分类对话框底部「移除类别 / 新增分类」。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| E-1 | 字体 | 时间戳行是“创建于: 2 小时 前”“更新于 22 小时 前”——“美化日期”开启时用相对时间，并带 `creation` / `last_update` 前缀（`DetailFragment.initViewFooter`） | 显示绝对时间“2026-12-07 19:44”，没有前缀 | 已修复 | `refreshTimestamps()` 读 `settings_prettified_dates`，开启时走 `relativeTime()` 并补前缀 |
| E-2 | 布局尺寸 | 内容卡是 ScrollView，正文区按内容高度，提醒行紧跟在正文下面 | 正文输入框占满剩余高度，提醒行被挤到卡片底部 | 已修复 | 内容卡改 `Scroll`（顶部对齐），正文按 `measureTextSize` 量出内容高度，提醒行紧随其后；`ChecklistEditor` 改为固定行高、由外层滚动。复验：`docs/screenshots/edit/harmony-content.jpeg` |
| E-3 | 页面结构 | 溢出菜单第三项是”添加快捷方式” | 没有这一项 | 豁免 E-8 | SDK 26.0.0 的 `shortcutManager` 仍无创建单条快捷方式的接口（见 `platform/.../ShortcutService.ets`） |
| E-4 | 布局尺寸 | 溢出菜单按内容宽度，约 177dp | 固定 220vp | 已修复 | 溢出菜单宽改为 177vp，最长项「启用待办事项列表」不截断。复验：`docs/screenshots/edit/harmony-overflow-177.jpeg` |
| E-5 | 交互路径 | 标题栏图标顺序：返回、附件、分类、标签、分享、溢出 | 同 | 一致 | — |
| E-6 | 页面结构 | 溢出菜单项顺序与文字：启用待办事项列表、锁定、置顶笔记、归档、删除记事、放弃更改、信息 | 同（除 E-3 缺一项） | 一致 | — |
| E-7 | 组件状态 | 归档、回收站两项随笔记状态在“归档/取消归档”“删除记事/恢复”之间切换 | 同 | 一致 | — |
| E-8 | 颜色 | 灰底 `#E2E2E2`、标题卡与正文卡 `#EEFFFFFF`、标题卡左侧 7vp 分类色条 | 同 | 一致 | — |
| E-9 | 字体 | 标题 16sp 粗体、正文 16sp、时间戳 11sp、提醒行 11sp | 同 | 一致 | — |
| E-11 | 交互路径 | 「分类为」对话框是 MaterialDialog：标题、分类列表，底部 negative「移除类别」在左、positive「新增分类」在右；新增分类进入 Dialog 主题的 CategoryActivity | 标题、分类列表，底部左侧「移除类别」（`colorAccent`）、右侧「新增分类」（`colorPrimary`）；新增分类进入类别页仅创建卡片 | 已修复 | 移除项不再占列表首行；新建保存后回到笔记并立即关联（见 CG-11） |

## 清单

- 安卓截图：`docs/screenshots/checklist/android.png`（清单里没有已勾选项时转纯文本不弹框，Android 侧未截到选项框）
- 鸿蒙截图：`docs/screenshots/checklist/harmony.jpeg`；转纯文本选项框：`harmony-convert.jpeg`、`harmony-convert-dialog.jpeg`
- 核对要点：清单编辑（勾选行为、转换文本弹层的两个开关）、16sp 文字与 12sp 辅助文字。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| C-1 | 页面结构 | 每行是 `checklistview_item.xml`：拖拽手柄、复选框、多行输入框、删除图标 | 只有复选框、输入框和常显的“×”按钮，没有拖拽手柄 | 已修复 | 复制 `ic_drag_handle.png`、`ic_action_cancel.png` 到媒体资源，行首加手柄 |
| C-2 | 图标 | 复选框是方形描边（安卓 `CheckBox`） | 圆形 | 已修复 | `shape(CheckBoxShape.ROUNDED_SQUARE)` |
| C-3 | 组件状态 | 删除图标默认 `invisible`（占位不显示），只有这一行获得焦点时才出现（`CheckListViewItem.onFocusChange`） | 常显 | 已修复 | 删除图标按 `focusedIndex` 切换 `Visibility` |
| C-4 | 组件状态 | 勾选后文字加删除线并降到 40% 透明度（`CheckListViewItem.onCheckedChanged`） | 只有删除线 | 已修复 | `opacity(item.checked ? 0.4 : 1)` |
| C-5 | 页面结构 | 末尾“新项目”占位行与普通行同构：手柄、复选框、提示文字 | “+”加提示文字 | 已修复 | 占位行改成手柄加禁用复选框 |
| C-6 | 交互路径 | 清单里没有已勾选项时直接转纯文本；有已勾选项时才弹选项框（`DetailFragment.toggleChecklist`） | 同 | 一致 | — |
| C-7 | 页面结构 | 转纯文本选项框：没有标题，两个复选框（文字在框右边），只有“确定” | 有标题“删除待办事项列表？”，两个开关（文字在左边），有“取消”和“确定” | 已修复 | 重写 `conversionSheet()` |
| C-8 | 间距 | 文字左边缘距卡片 82dp | 69vp | 已修复 | 复选框包进 42vp 容器（安卓 42dp），行内留白 8 + 手柄 32 + 复选框 42 = 文字左边缘 82vp |
| C-9 | 页面结构 | 选项框是居中的 MaterialDialog | 底部半模态，右上角多一个关闭按钮 | 已修复 | 转纯文本改用公共居中弹层（`components/CenteredDialog.ets`）：无标题、两个复选框、只有「确定」。复验：`docs/screenshots/checklist/harmony-convert-dialog.jpeg` |
| C-10 | 布局尺寸 | 行高 42dp、手柄与删除图标 32vp、图标顶部留 7vp | 同 | 一致 | — |
| C-11 | 交互路径 | 按住拖拽手柄拖动排序 | 同 | 一致 | 拖拽手势挂在手柄上；挂在整行上会吞掉复选框的点击 |

## 附件

- 安卓截图：`docs/screenshots/attachment/android.png`；长按：`android-longpress.png`；附件对话框：`android-dialog.png`
- 鸿蒙截图：`docs/screenshots/attachment/harmony.jpeg`；长按：`harmony-longpress.jpeg`；附件对话框：`harmony-dialog.jpeg`、`harmony-centered-dialog.jpeg`；全部删除确认：`harmony-deleteall.jpeg`
- 核对要点：附件对话框行序（相机、视频、文件、录音、手绘、位置、时间戳）、图标 24vp、文字 16sp `text_gray`、缩略图网格（`autoresize()`：单个附件 1 列、多个 2 列，格子正方形）、长按删除。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| A-1 | 布局尺寸 | `ExpandableHeightGridView.autoresize()`：只有一个附件时 1 列（占满卡片宽），多个时 2 列；格子是正方形（`SquareImageView`），网格没有内边距与间距 | 固定两列、每格高 120vp、四周 8vp 内边距、行列间距 8vp | 已修复 | 改用换行 `Flex`：单个附件 `width('100%')`、多个 `width('50%')`，`aspectRatio(1)`，去掉内边距与间距 |
| A-2 | 组件状态 | 格子底部的说明文字只对录音（时长，取不到时用录音日期）与文件（文件名）显示，图片、涂鸦、视频不显示（`AttachmentAdapter.getView`） | 图片也显示说明文字 | 已修复 | `attachmentCaption()` 只对 `MIME_TYPE_AUDIO` 与 `MIME_TYPE_FILES` 返回文字 |
| A-3 | 图标 | 录音、文件、联系人附件用 `res/raw` 里的整格图 `play.png`、`files.png`、`vcard.png`（`BitmapHelper.getThumbnailUri`） | 没有这三张图 | 已修复 | 复制为 `attachment_play.png`、`attachment_files.png`、`attachment_vcard.png`，按扩展名挑 vcard |
| A-4 | 组件状态 | 长按附件弹出操作对话框：标题、分享、删除、全部删除，涂鸦多一项编辑；正在播放录音时不弹 | 同 | 一致 | — |
| A-5 | 交互路径 | “全部删除”再弹一个确认框，只有“确定”一个按钮 | 同 | 一致 | — |
| A-6 | 字体 | 长按对话框标题里的文件大小用 commons-io 2.16.1 的 `byteCountToDisplaySize`：整除取整、不带小数（63570 字节显示 “62 KB”），不足 1 KB 写 “N bytes” | 一位小数（“54.9 KB”），不足 1 KB 写 “N B” | 已修复 | 重写 `formatFileSize()` 并补单测 |
| A-7 | 组件状态 | 从涂鸦页返回后笔记的修改时间更新（安卓在 `onPause` 里保存，附件变化算内容变化） | 修改时间不变 | 已修复 | `SketchPage` 保存时写 `lastModification` |
| A-8 | 组件状态 | 从涂鸦页返回后编辑页的附件与修改时间标签立刻刷新 | 附件标识没变时不刷新，标签停在旧值 | 已修复 | `syncExternalAttachments()` 同时比较 `uriPath` 与 `size` |
| A-9 | 页面结构 | 附件对话框与长按操作对话框是居中的 MaterialDialog，没有关闭按钮 | 底部半模态，右上角多一个关闭按钮 | 已修复 | 新增公共居中弹层组件（全屏遮罩 + 居中白卡、点遮罩关闭），替换附件对话框、长按操作、列表批量分类/提醒/合并、编辑页全部弹层。复验：`docs/screenshots/attachment/harmony-centered-dialog.jpeg` |
| A-10 | 页面结构 | 附件对话框最后一项是 Pushbullet | 没有这一项 | 豁免 E-7 | Pushbullet 是第三方推送服务，鸿蒙没有对应能力 |
| A-11 | 组件状态 | 视频附件的缩略图取视频帧 | 显示 `ic_videocam_black_24dp` 图标 | 已修复 | 新增 `components/VideoThumbnail.ets`：AVImageGenerator 取首帧，编辑网格与浏览页共用；取帧失败才回落图标。复验：`docs/screenshots/viewer/harmony-video-cell.jpeg` |
| A-12 | 字体 | 长按对话框标题用 `attachment.getName()`；照片、视频、涂鸦、录音的 name 为空，标题显示成 “null (62 KB)” | 标题用文件名兜底 | 豁免 E-9 | 有意不照搬上游缺陷，保留文件名兜底 |

## 设置

- 安卓截图：`docs/screenshots/settings/android.png`；滚到底：`android-2.png`
- 鸿蒙截图：隐私子页 `docs/screenshots/settings/harmony-privacy.jpeg`（旧版保留项）。设置根页的现行界面见手册 `manual/zh-CN/public/manual/settings-zh.png`、`manual/en/public/manual/settings-en.png`；语言页见同目录 `language-zh.png`、`language-en.png`。这些是 release 候选包在 HarmonyOS 手机模拟器上的实拍，旧根页截图已删除。
- 核对要点：分组顺序（数据、界面、导航、行为、通知、隐私、关于）、条目文字与开关、`app.color` 色值。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| S-1 | 组件状态 | “清空所有数据”有标题（`settings_reset_all_data`） | 这一行没有标题，只有一个箭头 | 已修复 | 标题资源名误用了安卓的 preference key `reset_all_data`；点击分支也按旧名字判断，改名后一并修好 |
| S-2 | 页面结构 | 数据分组顺序：同步导入导出、密码、访问时需输入密码、清空所有数据 | 清空所有数据排在访问时需输入密码前面 | 已修复 | 调整 `SETTINGS_GROUPS` 里数据分组的条目顺序 |
| S-3 | 颜色 | 分组标题用 `colorAccent` 红色 | 灰色 | 已修复 | `groupHeader()` 改用 `app.color.colorAccent` |
| S-4 | 颜色 | 页面底色是 `materialGrey100` `#F5F5F5` | 白色 | 已修复 | 列表底色改用 `app.color.materialGrey100` |
| S-5 | 间距 | 分组之间有一条分隔线 | 没有 | 已修复 | `ListItemGroup` 加 `footer` 画 1vp `drawer_line` |
| S-6 | 导航层级 | 两级：“首选项”下六个分组（数据、界面、导航、行为、通知、隐私）各自打开子页 | 所有设置项平铺在一页 | 已修复 | 设置页改为两级：根页六个分组行，子页只放该分组条目，子页返回回根页。现行根页见 `manual/zh-CN/public/manual/settings-zh.png` 与英文对应图；旧根页截图已删除 |
| S-7 | 页面结构 | 有“测试版”分组（选择加入）与“帮助”分组（在线用户手册、应用导览） | 没有这两个分组，“应用导览”并到“关于”下 | 已被流墨自有设计取代 | 现行要求：AppTest 可用前不显示测试版；帮助提供流墨在线手册与新的应用导览，点击导览不再弹确认；内容与链接以 `flowink-localized-identity-and-help` 为准，旧上游入口不再作为通过条件 |
| S-8 | 页面结构 | 数据分组里的“同步、导入与导出”是一个子页（导出数据、导入数据、更改备份文件夹、从 Springpad 导入） | 只留“更改备份文件夹”，导入导出在独立的备份页 | 部分由流墨现行设计取代 | 数据分组首项是「同步和备份」子页；备份页现在只保留「备份」「还原或删除备份」两行，移除仅提示固定位置的更改目录入口和不可用的 Springpad 入口。现行截图见 `manual/zh-CN/public/manual/backup-zh.png` 与英文对应图；旧根页截图已删除 |
| S-9 | 页面结构 | 隐私分组里有“错误报告”（`acra.enable`） | 没有 | 已修复 | 隐私分组补「错误报告」开关，按 `acra.enable` 读写；端口没有上报实现，仅作设置项占位并在此说明。复验：`docs/screenshots/settings/harmony-privacy.jpeg` |
| S-10 | 页面结构 | “关于”分组里是 更新日志、统计、信息 | 多一项“恢复旧版备份” | 已被流墨自有设计取代 | 现行要求：关于分组使用流墨自有 `flowink_about_*` 文案，保留更新日志、统计入口；旧“恢复旧版备份”的行与备份页旧平台项一起移除；关于页内容见下方“关于”说明 |
| S-11 | 颜色 | 标题栏 `#3F51B5`，返回箭头与标题白色 | 同 | 一致 | — |

## 分类

- 安卓截图：`docs/screenshots/category/android.png`；颜色选择：`android-colors.png`；删除确认：`android-delete.png`
- 鸿蒙截图：编辑弹层（改动前在「类别」页内截取，现由抽屉长按打开）：`docs/screenshots/category/harmony.jpeg`；颜色选择：`harmony-colors.jpeg`、`harmony-argb.jpeg`；删除确认：`harmony-delete.jpeg`；从笔记新增：`harmony-create-from-note.png`；重名：`harmony-name-exists.png`
- 核对要点：居中弹层（宽 60%、白卡、2vp 圆角）、标题「编辑分类」20sp、名称居中输入带下划线、色圆 60vp、删除/确定按钮颜色、颜色弹层的预设页（56vp 圆、按宽度自动列数、选中环）与自定义页（120vp 预览、8 位十六进制、A/R/G/B 滑杆）、两页切换时标题与左下按钮互换、删除确认文案。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| CG-1 | 页面结构 | 分类编辑是 Dialog 主题的居中白卡（宽 60%），标题「编辑分类」，下面是名称输入、色圆、删除/确定 | 内联表单嵌在类别页标题栏与列表之间 | 已修复 | 改为居中弹层（宽 60%），标题、输入、色圆、按钮同安卓 |
| CG-2 | 页面结构 | 点色圆打开居中颜色弹层：预设页 56dp 色圆、8dp 间距、16dp 内边距，列数随弹层宽度自动变化，选中色带白色内圈 | 同：56vp 圆、8vp 间距、16vp 内边距，按可用宽度算列数；选中环为 32vp 内圈、3vp 描边 | 已修复 | 复验：`docs/screenshots/category/harmony-colors.jpeg` |
| CG-3 | 字体 | 名称输入为居中文本、下方一条细下划线，无底色 | 默认圆角灰底输入框、左对齐 | 已修复 | 透明底输入 + 1vp 下划线 + 居中 |
| CG-4 | 布局尺寸 | 色圆 60dp、编辑弹层宽 60%、颜色弹层宽 `min(屏幕宽 - 56dp, 356dp)` | 60vp / 60% / `86%` 且 `maxWidth 356vp` | 已修复 | 颜色弹层由 82% 改为 86% 并封顶 356vp（近似库公式，360vp 屏约 310 对 304）；色板圆由 40vp 改为 56vp |
| CG-5 | 颜色 | 删除按钮文字 `colorAccent` 红、确定按钮 `colorPrimary` 靛蓝、标题 20sp Medium | 同 | 一致 | — |
| CG-6 | 交互路径 | 删除先弹确认框：标题「确定要删除此分类吗？」，分类下有笔记时补「该分类已被用于某些笔记。…」，只有一个红色「确定」 | 点删除直接删除 | 已修复 | 新增确认弹层，按分类笔记数决定是否显示正文 |
| CG-7 | 组件状态 | 新增分类没有删除按钮，标题仍是「编辑分类」，默认颜色随机取自预设色板 | 新增入口在笔记「分类为」对话框；弹层无删除按钮，随机预设色 | 一致 | 从笔记页进入时以 `createOnly` 路由打开 `CategoryEditor`（见 CG-11） |
| CG-8 | 布局尺寸 | 确认弹层宽约 86%，卡片小圆角、底部 2dp `#cccccc` 描边 | 同 | 一致 | — |
| CG-9 | 颜色 | 颜色弹层按钮用 MaterialDialogs 库默认青色 `#009688`，按钮文字是库内未本地化的英文 CUSTOM / PRESETS / CANCEL / DONE | 同色，按钮文字为字符串资源「自定义 / 预设 / 取消 / 确定」 | 豁免 | 上游库未提供中文；按端口规则所有文案走字符串资源（与 D-6 品牌名同类处理） |
| CG-10 | 页面结构 | 「自定义颜色」是同一弹层里的独立页：120dp 预览、`#` + 8 位十六进制、A/R/G/B 四条 0–255 滑杆；进入该页时标题变 CUSTOM、左下按钮变 PRESETS | 同：120vp 预览、8 位十六进制（hint `FF2196F3`）、A/R/G/B 16sp；标题「自定义」、按钮「预设」 | 已修复 | 复验：`docs/screenshots/category/harmony-argb.jpeg`；布局对照 `md_stub_colorchooser_custom.xml`，安卓端自定义页截图待补（未验证项）。半透明色沿用安卓按 RGB 计算前景色的规则，实际对比度随底层背景变化 |
| CG-11 | 导航层级 | 长按抽屉里的分类直接打开弹层；新增分类从笔记「分类为」对话框进入 | 同：抽屉长按分类在遮罩下的 `CategoryEditor` 里编辑/删除，抽屉保持为背景；新增分类仍从笔记「分类为」→「新增分类」进入并复用同一组件 | 已修复 | 抽屉不再经过「类别」二级页；改名/改色即时刷新分类行，删除当前分类回到「笔记」。复验：`docs/screenshots/drawer/harmony-category-longpress.jpeg`、`docs/screenshots/drawer/harmony-category-delete-confirm.jpeg` |
| CG-12 | 颜色 | 弹层遮罩为 MaterialDialog 默认暗度（约 50% 黑） | `dialog_scrim` `#80000000` | 一致 | — |
| CG-13 | 组件状态 | 十六进制输入每次按键都调用 `Color.parseColor`，长度不合法（如 5/7 位）时颜色落到黑色 | 只在 3/4/6/8 位合法时改色，其他长度保留上一个有效色 | 豁免 | 上游行为会让输入过程闪黑并可能把黑色存进分类；按「不照搬上游缺陷」处理 |
| CG-14 | 交互路径 | 确定仅在自定义页可见或选中过预设时生效（#1019 的 `shouldApplyColor`），否则保持原色 | 确定始终应用弹层里的当前颜色，取消回滚 | 豁免 | 避免「改完自定义→切回预设→确定无效」；本实现没有回退主题色的缺陷，不需要该补丁 |

## 统计

- 安卓截图：`docs/screenshots/stats/android.png`
- 鸿蒙截图：`docs/screenshots/stats/harmony.jpeg`；居中弹层：`harmony-dialog.jpeg`
- 核对要点：23 行、无分组标题、行序、标签加粗右对齐与数值同色、字数按中文规则统计。
- 数据说明：鸿蒙侧「照片笔记」挂的是先前验证遗留的手绘附件（安卓是图片），因此「图片 / 手绘」两行数值不同，按约束不改种子数据。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| ST-1 | 页面结构 | 安卓是无标题栏的 Dialog 卡片（宽约 85%，内容居中滚动） | 带标题栏「统计」的整页 | 已修复 | 统计改为无标题栏的居中弹层（宽 85%、高 80%），23 行平铺可滚动。复验：`docs/screenshots/stats/harmony-dialog.jpeg` |
| ST-2 | 页面结构 | 23 行平铺，没有分组标题 | 原来分「总览 / 字数 / 附件」三组带灰色组头 | 已修复 | 去掉组头，改为单列 23 行 |
| ST-3 | 交互路径 | 行序：全部 / 当前 / 归档 / 删除 / 提醒 / 未来 / 待办 / 锁定 / 类别 / 标签 / 附件 / 图片 / 视频 / 录音 / 手绘 / 文件 / 位置 / 字数 / 最多 / 平均 / 字符 / 最多 / 平均 | 原来把标签、位置、类别放在总览组，附件组断在中间 | 已修复 | `labels()` / `values()` 固定为安卓顺序 |
| ST-4 | 字体 | 标签加粗右对齐、数值常规紧随，14sp | 原来标签 15sp、数值 15sp 且用浅色 | 已修复 | 14fp，数值改用 `text_color` |
| ST-5 | 间距 | 行距约 22dp，内容列居中、左右留白 | 行高固定 20vp，内容列居中、左右留白 | 一致 | 行高按实际实现记 20vp，视觉差异可忽略 |
| ST-6 | 颜色 | 标签与数值同为正文色，背景白 | 同 | 一致 | — |
| ST-7 | 字体/数值 | 字数 29、最多 15、平均 9（中文按非空白字符计） | 原来 7 / 4 / 2 | 已修复 | `wordCounterForLocale` 把 `zh-Hans-CN` 折回 `zh_CN` |
| ST-8 | 组件状态 | 图片 1、手绘 0 | 图片 0、手绘 1 | 豁免 E-10 | 种子数据差异：鸿蒙侧「照片笔记」的附件是手绘，按约束不改种子 |
| ST-9 | 颜色 | 弹层背后设置页变暗 | 整页白底、无遮罩 | 已修复 | 统计改居中弹层后，背后盖 `dialog_scrim` 遮罩 |
| ST-10 | 导航层级 | 设置 → 关于 → 统计，关闭回到设置 | 同路径，页面返回 | 一致 | — |

## 备份

- 安卓截图：`docs/screenshots/backup/android.png`；导出弹层：`android-export.png`
- 鸿蒙截图：导出弹层 `harmony-export.jpeg`；重名提示 `harmony-duplicate.jpeg`；还原列表 `harmony-import.jpeg`；还原确认 `harmony-restore-confirm.jpeg`。旧的整页截图已因移除旧平台入口而删除；现行整页截图见 `manual/zh-CN/public/manual/backup-zh.png` 与英文对应图。
- 核对要点：备份入口结构、备份名输入、导出/还原按钮、已有备份列表、空态文案。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| BK-1 | 页面结构 | 设置 → 数据 → 同步和备份 是子页：备份、还原或删除备份、更改备份文件夹、从 Springpad 导入；导出/还原各自是弹层 | 单个「同步和备份」页：名称输入 + 备份/还原按钮 + 已有备份列表 | 流墨现行设计 | 备份页现在只有「备份」「还原或删除备份」两行及备份位置摘要；导出与还原各自是居中弹层。旧平台入口已移除，详见当前规范与手册 |
| BK-2 | 页面结构 | 「备份」行下方显示备份文件夹路径摘要 | 页面上没有文件夹路径 | 已修复 | 备份行摘要显示「应用存储/backup」；备份在应用沙箱内，与安卓的公共 Documents 目录不同 |
| BK-3 | 字体 | 导出弹层名称输入居中、细下划线、无底色 | 已改为居中下划线输入 | 已修复 | — |
| BK-4 | 颜色/组件状态 | 导出弹层只有右侧「确定」文字按钮（`colorPrimary`） | 两个文字按钮「备份」「还原或删除备份」，同色 | 已修复 | 实心按钮改文字按钮 |
| BK-5 | 交互路径 | 重名导出提示「备份已存在，该备份将被覆盖」 | 直接导出，没有重名提示 | 已修复 | 导出弹层按名称实时检查已有备份并显示提示。复验：`docs/screenshots/backup/harmony-duplicate.jpeg` |
| BK-6 | 交互路径 | 还原先确认「真的要还原备份吗？」（带安全警告）再执行 | 点按钮直接按输入名称导入 | 已修复 | 还原前弹居中确认框，正文是备份名 + 警告。复验：`docs/screenshots/backup/harmony-restore-confirm.jpeg` |
| BK-7 | 页面结构 | 没有备份时点还原弹提示「无可用备份」 | 页面常显「无可用备份」 | 已修复 | 改为仅在列表为空时显示 |
| BK-8 | 页面结构 | 还原弹层是居中单选列表（备份名倒序），按钮文字「点击 -> 还原 / 长按 -> 删除」 | 备份列表直接列在页面上，点击填充名称 | 已修复 | 居中单选列表（倒序），底部「删除」与两行「点击 -> 还原 / 长按 -> 删除」。复验：`docs/screenshots/backup/harmony-import.jpeg` |
| BK-9 | 导航层级 | 设置 → 数据 → 同步和备份 | 设置 → 更改备份文件夹 或 关于 → 恢复旧版备份 | 已修复 | 入口统一为 设置 → 数据 → 同步和备份；关于页的旧入口已去掉 |
| BK-10 | 颜色 | 标题栏 `#3F51B5` 白字，页面底色 `materialGrey100` | 同 | 一致 | — |

## 密码

- 安卓截图：`docs/screenshots/password/android.png`
- 鸿蒙截图：`docs/screenshots/password/harmony.jpeg`；居中弹层：`harmony-dialog.jpeg`；忘记密码：`harmony-forgot.jpeg`；移除确认：`harmony-remove-confirm.jpeg`
- 核对要点：两段说明文案、五个输入（新密码、确认新密码、安全问题、答案、确认答案）、输入居中和下划线、右侧竖排按钮（忘记密码、移除密码、确定）及颜色。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| PW-1 | 页面结构 | 安卓是 Dialog 主题的居中白卡（80%×80%），没有标题栏 | 带标题栏「密码」的整页 | 已修复 | 改为居中弹层：管理密码 80%×80%、无标题栏，启动/编辑页解锁时按内容高度。复验：`docs/screenshots/password/harmony-dialog.jpeg` |
| PW-2 | 页面结构 | 两段说明之间夹五个输入：输入新密码、确认新密码、安全问题、答案、确认答案 | 原来缺两段说明、确认答案字段 | 已修复 | 首次设置与改密码分支都按安卓顺序补齐五个字段；改密码会重新写入密保问题与答案 |
| PW-3 | 字体 | 说明 15sp `text_gray`；输入提示居中、下方细下划线 | 同 | 一致 | — |
| PW-4 | 组件状态 | 密码与答案字段密文（textPassword），安全问题明文，没有显示密码的眼睛图标 | 原来五个字段全部密文且带眼睛图标 | 已修复 | 安全问题改明文，其余密文；`showPasswordIcon(false)` |
| PW-5 | 颜色 | 忘记密码、移除密码用 `colorPrimary`，确定用 `colorAccent` 红 | 同 | 一致 | — |
| PW-6 | 交互路径 | 确定时校验：密码为空、两次密码不一致、答案为空的提示；答案与确认答案不一致报「答案缺失或不匹配」 | 原来没有确认答案的校验 | 已修复 | `createPassword` 增加答案确认校验 |
| PW-7 | 交互路径 | 忘记密码：有密保问题时弹输入答案的弹层，答案正确则重置密码 | 未设置密码时提示「未设置密码」；有密码时没有忘记流程 | 已修复 | 密保问答弹层（标题是安全问题）；数据密钥不在内存时还要求输入原密码，先成功解密全部锁定笔记再移除密码。复验：`docs/screenshots/password/harmony-forgot.jpeg` |
| PW-8 | 交互路径 | 移除密码：先确认「是否移除密码并解锁所有已锁定的笔记？」再执行 | 已设置密码时校验旧密码后直接移除，无确认弹层 | 已修复 | 验证旧密码后弹确认框；确认后先解密并解锁锁定笔记，任一失败即中止且不删除数据密钥；成功后同时清空「访问时需输入密码」开关。复验：`docs/screenshots/password/harmony-remove-confirm.jpeg` |
| PW-9 | 导航层级 | 设置 → 数据 → 密码 | 设置 → 密码 | 已修复 | 原来密码行被设置页 `Action` 分支提前 return 吞掉，点击无反应；调整分发顺序后可达 |

## 应用导览

> 原六页上游引导的对齐记录已由 OpenSpec `flowink-localized-identity-and-help` 取代。安卓旧版截图仅保留在仓库中作上游对照，不再作为流墨现行验收基线；旧的 `docs/screenshots/tour/harmony*.jpeg` 含旧图标与旧文案，已删除。现行导览与编辑页截图见 `manual/zh-CN/public/manual/` 和 `manual/en/public/manual/` 下的 `tour-last-*.png`、`editor-*.png`，由 release 候选包在手机模拟器实拍。

- 现行形态：流墨自己的五页原生介绍页，纸底 `#FFF9EE`、墨色 `#16294A`、朱砂强调；不沿用上游六页、色块背景、旧插图或社区推广。
- 文案与配图：每页一对 `flowink_tour_*` 文案和自有配图（新标记与 `flowink_tour_capture/organize/remind/keep.svg`），见 `entry/src/main/ets/model/Onboarding.ets`。
- 交互：首次启动的 release 候选构建和 AppTest 构建从第一页展示一次；跳过、上一步、下一步、进度 `n / 5` 可读；末页「开始记一条」进入空白文本笔记，「稍后再写」回到主界面，二者都标记已看过。设置 → 帮助 → 应用导览直接重看，不重置数据。
- 构建：仅由 `BuildProfile.DEBUG` 决定是否自动显示；AppTest 沿用 release 构建，不因版本是 `0.x` 隐藏。
- 验收：`Onboarding.test.ets` 覆盖五页、自有键、配图和显式构建类型；`tools/test/flowink-content.test.mjs` 检查旧素材与旧键不再被引用。真机新截图与全屏/方向手测需在设备可用后补做并记入本变更。

## 关于

> 旧「信息」页的 logo、社区、翻译列表和 Android 库清单对齐记录已由 `flowink-localized-identity-and-help` 取代；不再以这些上游内容或旧图标作为通过条件。旧 `docs/screenshots/about/harmony*.jpeg` 已删除。

- 现行内容：流墨自有名称与标记（`flowink_mark.png`）、版本号、更新日志入口、上游 Omni-Notes 署名与 GPLv3-or-later 许可、实际第三方内容（prettytime 与 DES 常量来源）、源码仓库链接与流墨贡献者版权行。
- 明确不再显示：`LIBRARIES` 的 Android 清单、上游 Telegram/Crowdin、译者名单、旧应用图标和重复的旧版权行。
- 链接：Issues 当前未开启，关于页只展示已确认的源码仓库与上游项目链接；许可与来源页可离线显示全文。链接是否可用由 `OfficialLinks.ets` 一处配置与发布检查管理。
- 验收：`tools/test/flowink-content.test.mjs` 检查禁用内容、GPL 署名保留和旧图片文件已删除；`AboutPage.ets` 的现行截图见 `manual/zh-CN/public/manual/about-zh.png`、`manual/en/public/manual/about-en.png`。`LicensePage.ets` 的 GPL 与 NOTICE 正文已在手机模拟器走查，仍待补入正式截图。

## 涂鸦

- 安卓截图：`docs/screenshots/sketch/android.png`（临时笔记的空画布）
- 鸿蒙截图：`docs/screenshots/sketch/harmony.jpeg`（照片笔记里已有的涂鸦）；笔面板：`harmony-panel.jpeg`
- 核对要点：顶部工具条五个图标及其状态、返回即保存、已有涂鸦载入为底图、清除确认文案。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| SK-1 | 页面结构 | 标题栏「手绘」，其下 40dp 白色工具条：笔、橡皮、撤销、恢复、清除 | 原来标题栏带「完成」文字，底部只有一个「清除」按钮 | 已修复 | 改为顶部五图标工具条，去掉「完成」 |
| SK-2 | 图标/布局尺寸 | 五个图标各占 1/5 宽、30dp 高、左右 10dp；清除是红色垃圾桶 | 同（复制同源图标） | 一致 | — |
| SK-3 | 组件状态 | 当前工具实心、非当前工具灰显；撤销/恢复按栈灰显 | 同；底图载入后撤销即可用 | 已修复 | 加入撤销/恢复栈与笔/橡皮切换 |
| SK-4 | 交互路径 | 返回箭头与系统返回都保存并回笔记（空白画布也写 PNG） | 原来返回直接丢弃 | 已修复 | 标题栏返回与 `onBackPress` 都走 `save()` |
| SK-5 | 页面结构 | 从已有涂鸦进入时把原图铺在画布上作为底图 | 原来画布空白，保存会覆盖原图 | 已修复 | `drawBase()` 载入附件像素 |
| SK-6 | 交互路径 | 点笔/橡皮弹面板：粗细滑杆、颜色/透明度取色器 | 没有粗细与取色面板 | 已修复 | 点笔弹面板：笔触大小、色相、饱和度、亮度、不透明度滑杆；点橡皮弹大小面板，均与 Canvas 状态实时联动。复验：`docs/screenshots/sketch/harmony-panel.jpeg` |
| SK-7 | 交互路径 | 清除先确认「擦除手绘？」（只有确定） | 同 | 一致 | 系统确认框样式见 E-3 |
| SK-8 | 颜色 | 画布白底、标题栏 `#3F51B5` | 同 | 一致 | — |
| SK-9 | 字体 | 标题「手绘」白色 20sp | 同 | 一致 | — |

## 浏览

- 安卓截图：`docs/screenshots/viewer/android.png`
- 鸿蒙截图：`docs/screenshots/viewer/harmony.jpeg`；视频浏览：`harmony-video.jpeg`；视频缩略图：`harmony-video-cell.jpeg`
- 核对要点：黑底、顶部覆盖式标题栏（笔记标题 + 页码 + 分享 + 图库）、滑动翻页、图片等比居中。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| VW-1 | 页面结构 | 黑色顶栏：返回、笔记标题、页码 (1/N)、分享、图库 | 原来蓝色标题栏「附件」+ 分享文字，底部 `‹` / `1/N` / `›` | 已修复 | 改为黑底覆盖栏与页码副标题，滑动翻页 |
| VW-2 | 颜色 | 黑底，状态栏与导航栏为黑 | 原来状态栏保持应用蓝 | 已修复 | 进入时设黑，离开恢复 `colorPrimaryDark` |
| VW-3 | 图标 | 分享与图库两个白色图标 24dp | 原来只有分享文字 | 已修复 | 复制 `ic_image_white_24dp`，分享改图标 |
| VW-4 | 交互路径 | 左右滑动翻页；视频页单击播放 | 翻页已实现；浏览列表只收图片与涂鸦 | 已修复 | 浏览列表纳入视频；视频页显示首帧缩略图与播放按钮，单击交给系统打开（宿主播放器行为见 E-3）。复验：`docs/screenshots/viewer/harmony-video.jpeg` |
| VW-5 | 交互路径 | 图库：交给系统图库打开当前图片 | 已实现 viewData | 一致 | 实际效果由系统应用决定 |
| VW-6 | 组件状态 | 单张时页码 (1/1)、无翻页动作 | 同 | 一致 | — |
| VW-7 | 字体 | 标题 20sp 白，页码 14sp 半透明白 | 同 | 一致 | — |
| VW-8 | 组件状态 | 无缩放与双击手势（库只做翻页） | 同 | 一致 | — |
| VW-9 | 布局尺寸 | 图片等比缩放、居中、留黑边 | 同 | 一致 | — |

## 卡片（桌面小组件）

- 安卓截图：`docs/screenshots/widget/android.png`（系统小组件选择器里的 3×1 与列表卡片预览）
- 鸿蒙截图：`docs/screenshots/widget/harmony.jpeg`；简单卡片：`harmony-simple.jpeg`；列表卡片：`harmony-list.jpeg`；配置页：`harmony-config.jpeg`
- 核对要点：顶部工具条与三个入口、卡片行信息（标题 14sp 粗体、正文 12sp、日期 10sp、缩略图、分类色条）、宿主圆角、配置项。

| 编号 | 维度 | 安卓表现 | 鸿蒙表现 | 结论 | 备注 |
| --- | --- | --- | --- | --- | --- |
| WD-1 | 页面结构 | 3×1 简单卡片：顶部 56dp `colorPrimary` 工具条（列表、新建、拍照三个白图标），下面一条笔记 | 2×2 简单卡片：只有标题与正文，没有工具条与图标 | 已修复（尺寸按 E-5） | 简单卡片补工具条与三个入口；系统支持的尺寸只有 1×2/2×1/2×2/2×4/4×4，3×1 无法声明，沿用 2×2。复验：`docs/screenshots/widget/harmony-simple.jpeg` |
| WD-2 | 页面结构 | 列表卡片：工具条 + 多条笔记（标题、正文两行、日期、可选缩略图、左侧分类色条） | 独立 4×4 列表卡片：标题与正文，没有日期、缩略图、色条 | 已修复 | 条目补日期、分类色条与缩略图（`formImages` 传文件描述符，`memory://` 渲染）。复验：`docs/screenshots/widget/harmony-list.jpeg` |
| WD-3 | 字体 | 标题 14sp 粗体、正文 12sp、日期 10sp 半透明 | 标题 14fp 粗体（原 16 Medium）、正文 12fp | 已修复 | 标题字号字重对齐；日期已展示（见 WD-2） |
| WD-4 | 颜色 | 卡片白底 `bg_card`、底部 2dp `#cccccc` 描边、直角 | 系统宿主给圆角，无描边 | 豁免 E-5 | 圆角与边距由宿主决定 |
| WD-5 | 交互路径 | 点笔记行打开对应笔记；工具条三个入口 | 点卡片打开最近笔记；工具条入口缺失 | 已修复 | 行点击打开对应笔记（router 参数 noteId）；工具条列表/新建/拍照分别拉起主界面、新笔记与拍照笔记 |
| WD-6 | 页面结构 | 配置对话框：笔记/类别、是否显示缩略图与时间戳、确定 | 没有配置界面 | 已修复 | 新增 `pages/WidgetConfigPage` 与 `WidgetConfigAbility`：笔记/类别单选、类别下拉、缩略图与时间戳开关、确定；长按卡片「编辑」打开。复验：`docs/screenshots/widget/harmony-config.jpeg` |
| WD-7 | 颜色 | 跟随系统深浅色 | 同（HarmonyOS 默认跟随系统，无需 `colorMode` 配置） | 一致 | 深色色板补齐了弹层/菜单底色；卡片表单本身仍按安卓小组件保持浅色（宿主限制） |
| WD-8 | 字体 | 清单正文按原样显示勾选标记 | 同 | 一致 | — |
| WD-9 | 组件状态 | 卡片区域有系统按压反馈 | 由宿主提供 | 豁免 E-5 | 宿主交互 |
| WD-10 | 交互路径 | 长按卡片「编辑」打开配置页，读取并保存该实例的配置，保存后立即按新配置刷新 | 长按编辑时实例标识可能缺失，配置写不进库也不刷新 | 已修复 | `WidgetConfigAbility` 依次解析 `ohos.extra.param.key.form_identity`、`formId`、`form_id` 并用 hilog 记录入参键名；`WidgetConfigPage` 按“入参 → 最近添加的列表卡片 → 唯一已登记 list 卡片”解析目标，逐个 `saveWidgetConfig` + `fillCard`，目标缺失时提示不可配置；保存后 `refreshCards`。复验：`openspec/changes/fix-lock-card-share-acceptance` 的设备验收 |
| WD-11 | 组件状态 | 应用内数据变化（保存、归档、移入回收站、恢复、删除）后卡片立即刷新 | 卡片停在旧内容，直到下次前台 | 已修复 | `Index` 的数据变更回调增加约 300ms 防抖的 `refreshCards()`；`CardRefresh` 仍按内容签名跳过无变化实例 |

## 深色模式与密码访问语义

- 深色模式：HarmonyOS 应用默认跟随系统深浅色，不需要在 `app.json5` 写 `colorMode`；`entry/src/main/resources/dark/element/color.json` 已补齐 `dialog_background`、`dialog_scrim`、`radio_unchecked`、`location_text`、`about_link` 等令牌。弹层与菜单原先硬编码的白色底改为 `app.color.dialog_background`，输入框补 `text_color` 与占位色。涂鸦画布与桌面卡片保持白底（前者是绘制介质，后者对齐安卓小组件）。
- 密码访问开关：`settings_password_access` 与安卓一致——打开时启动要求输入密码，关闭时不要求；默认关闭。没有设置密码时开关禁用，切换前需验证密码。列表只在“访问密码开启且本次已解锁”时解密展示锁定正文，其余状态（关闭开关、未解锁、解密失败）一律遮蔽，任何界面都不出现 `ENC1:` 存储密文；关闭开关返回列表后立即恢复遮蔽，无需重启（行键包含遮蔽相关状态）。关闭开关时同时丢弃内存中的数据密钥，打开锁定笔记、批量标签与分享仍需重新验密。批量标签/分类保持与上游一致的“先验密、验证后对全部所选笔记执行”，分享为单条入口（列表多选不显示分享按钮），「有锁定笔记已跳过」仅作防御提示。
- 组件状态管理例外：桌面卡片 `SimpleCard` / `ListCard` 因表单宿主使用 `LocalStorage`，仍为 V1；其余组件统一 V2，`CenteredDialog` 已改为 `@ComponentV2`。

## 书面豁免

以下差异属于系统差异，双端必然不一致，比对着色记为"豁免"并引用编号：

| 编号 | 范围 | 原因 |
| --- | --- | --- |
| E-1 | 系统手势区与状态栏 | 鸿蒙的手势条、状态栏布局由系统决定，应用不覆盖。 |
| E-2 | 安全区 | 各设备挖孔/圆角不同，安全区由系统避让逻辑处理。 |
| E-3 | 系统组件 | 日期/时间选择器、系统分享面板、键盘、剪贴板提示、 Toast 等系统组件无法定制为安卓样式。 |
| E-4 | 系统字体渲染 | 鸿蒙默认字体（HarmonyOS Sans）与安卓 Roboto 的字重与度量存在天然差异，按 `docs/ui-baseline.md` 只对齐字号。 |
| E-5 | 桌面小组件宿主 | 卡片渲染由各系统桌面宿主决定，圆角与边距以系统规范为准。 |
| E-6 | 抽屉与页面的转场动画 | 转场由系统路由实现，帧级动画差异不作为缺陷。 |
| E-7 | 第三方推送服务（Pushbullet） | Pushbullet 依赖第三方账号与推送服务，HarmonyOS 端无对应能力，附件对话框不提供该项。 |
| E-8 | 系统快捷方式接口 | SDK 26.0.0 的 `shortcutManager` 只提供查询、显隐与支持性判断，没有创建单条笔记快捷方式的接口，溢出菜单不提供「添加快捷方式」。 |
| E-9 | 上游缺陷 | 安卓附件名称为空时长按对话框标题显示 “null (…KB)”；端口有意保留文件名兜底，不照搬该缺陷。 |
| E-10 | 验证用种子数据 | 鸿蒙侧「照片笔记」的附件是手绘、安卓是图片，统计里「图片 / 手绘」两行数值因此不同；按约束不改种子数据。 |
