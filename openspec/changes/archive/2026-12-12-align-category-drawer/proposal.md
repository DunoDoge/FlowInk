# Proposal

## Why

抽屉与安卓不一致：安卓把分类直接列在抽屉里（`CategoryMenuTask` + `CategoryBaseAdapter`），点击按分类过滤、长按打开「编辑分类」弹层，删除入口就在弹层里；鸿蒙把分类放进二级「类别」页，抽屉只有一个固定入口，用户要「进页面 → 长按某行」才能找到删除，实际使用中找不到。`docs/ui-parity.md` 的 D-2/CG-11 之前把这一差异记为豁免，真机对照后确认不可接受。另外主 spec 的「删除当前所在分类回到笔记」在鸿蒙未实现。

## What Changes

- **抽屉直接列出分类**：分区入口之后、设置之前列出全部分类（沿用数据层的名称排序）；动态菜单与计数为 0 都不隐藏分类，与安卓 `CategoryMenuTask` 一致。
- **分类行外观**：28vp 文件夹图标按分类色着色、分类名 16fp、右侧计数徽标（`settings_show_category_count` 开启时显示，`colorPrimary` 圆角底 + 白色 11fp）；当前选中分类的文字加粗并使用分类颜色（含 alpha）。
- **交互**：点击分类切换到该分类分区并关闭抽屉；长按打开「编辑分类」弹层（与安卓 `CategoryActivity` 同形态），弹层内提供删除与删除确认。
- **复用编辑卡片**：把名称、色圆、调色盘、删除确认与保存逻辑从 `CategoryPage` 抽成 `components/CategoryEditor.ets`；`CategoryPage` 只保留笔记页「新增分类」的仅创建宿主，`Index` 用同一组件承载抽屉长按编辑，避免两份表单。
- **删除后的导航**：删除当前正在浏览的分类时回到「笔记」分区；删除其它分类或改名、改色后刷新抽屉列表、计数与当前列表标题。
- **移除「类别」页入口**：抽屉不再有固定「类别」行，分类列表页形态删除（安卓没有这个页面）；分类创建继续只从笔记「分类为」对话框进入。
- **文档**：`docs/ui-parity.md` 的 D-2/CG-11 改为已修复并补抽屉、长按、删除确认三张对照截图；`docs/ui-baseline.md` 补分类行与计数徽标的尺寸映射。

明确不做：不改分类数据模型、备份 JSON 与排序规则；不改笔记页「分类为」对话框与批量分类；不改分区入口、动态菜单与设置页；不做抽屉内搜索或分类拖拽排序。

## Capabilities

### New Capabilities

（无）

### Modified Capabilities

- `note-organization`: 新增「抽屉里的分类」要求，规定分类在抽屉中的位置、着色与计数徽标、点击过滤、长按编辑、弹层内删除，以及删除当前分类后回到「笔记」。

## Impact

- 代码：`harmony/entry/src/main/ets/pages/Index.ets`（抽屉分类行、长按、状态刷新与删除复位）、新增 `harmony/entry/src/main/ets/components/CategoryEditor.ets`（从 `CategoryPage.ets` 抽取）、`CategoryPage.ets`（改为仅创建宿主）、新增 `harmony/entry/src/main/ets/model/DrawerCategories.ets`（行数据与删除复位判断的纯函数）；复用现有图标 `ic_folder_special_white_24dp.png`。
- 测试：`harmony/entry/src/test/model/DrawerCategories.test.ets`（排序、计数徽标开关、选中态、删除复位判断）与 `List.test.ets` 登记；设备端走查抽屉与弹层。
- 文档：`harmony/docs/ui-parity.md`、`harmony/docs/ui-baseline.md`、`harmony/docs/screenshots/drawer/`。
- 兼容性：不改数据库结构与备份格式；分类仍按名称排序；已有分类计数沿用现有查询。
- 验证：`cd harmony` 后 `node tools/test.mjs --module entry`、`node tools/check-layers.mjs`、`node tools/migrate-strings.mjs --check`、`hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`；真机走查抽屉分类列表、点击过滤、长按编辑、删除当前分类回到笔记。
