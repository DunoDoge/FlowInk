# Tasks

## 1. 抽屉分类的纯规则与单测

- [x] 1.1 新增 `harmony/entry/src/main/ets/model/DrawerCategories.ets`：`drawerCategoryRows(categories, showCount)` 返回按 `categories()` 顺序的行数据（包装分类并附带是否显示徽标的开关），`shouldResetNavigation(section, currentCategoryId, deletedId)` 判断删除后是否要回「笔记」；在 `harmony/entry/src/test/model/DrawerCategories.test.ets` 覆盖徽标开关、顺序保持、删当前分类复位、删其它分类不复位、当前在非分类分区时不复位，并在 `entry/src/test/List.test.ets` 登记
- [x] 1.2 运行 `cd harmony; node tools/test.mjs --module entry`，新增用例与既有 138 个用例全部通过

## 2. 抽取 CategoryEditor 组件

- [x] 2.1 新增 `harmony/entry/src/main/ets/components/CategoryEditor.ets`，把 `CategoryPage` 的名称输入、色圆、调色盘、删除确认、保存与校验搬进来；对外参数为初始 `Category | null`、`createOnly`，事件为 `onSaved(category)`、`onDeleted(id)`、`onCancel`，组件自带遮罩与居中卡片；`cd harmony; hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon` 通过
- [x] 2.2 `CategoryPage` 改为仅创建宿主：只渲染 `CategoryEditor`（`createOnly = true`），保存成功后仍调用 `publishCreatedCategory()` 并返回上一页，删除列表、标题栏与新增入口；真机从笔记「分类为」→「新增分类」创建一次、取消一次，确认与改动前一致

## 3. 抽屉直接列出分类

- [x] 3.1 `Index` 增加分类列表状态，在 bootstrap、`reload()` 与 `onPageShow` 时用 `categories()` 刷新；把分类行追加到分区 List 之后，删除固定「类别」行，设置保持底部固定；用 20+ 个分类在真机确认上部列表可滚动、设置不被挤出
- [x] 3.2 实现分类行外观：48vp 行高、28vp 文件夹图标按分类色 `colorFilter` 着色、16fp 名称、选中加粗并取分类色；`settings_show_category_count` 开启时右侧渲染 `colorPrimary` 圆角徽标（10vp 圆角、白色 11fp、7×1vp 内边距）；真机对照安卓截图检查图标着色、徽标与选中态
- [x] 3.3 接通交互：点击分类走 `changeSection(Category, id)` 并关闭抽屉；长按用 `LongPressGesture` 在最外层 `Stack` 渲染 `CategoryEditor`（编辑模式），遮罩覆盖内容区且抽屉保持渲染；真机确认点击只过滤不弹层、长按弹出编辑卡片
- [x] 3.4 运行 `cd harmony; hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon` 通过，并在真机确认抽屉、过滤、长按三条路径无回归

## 4. 编辑、删除与刷新

- [x] 4.1 接通 `CategoryEditor` 事件：改名/改色后 `reload()` 刷新分类行、列表行并用新名称更新 `categoryTitle`；删除后用 `shouldResetNavigation` 判断是否 `changeSection(Notes, 0)`，否则 `reload()`；`noteRowKey` 纳入分类颜色，列表的分类色条随改色立即重绘并在 `ListModel.test.ets` 补行键用例；真机改名、改色、删除非当前分类各验证一次，抽屉、列表色条与标题立即更新
- [x] 4.2 真机删除当前正在浏览的分类，确认导航回到「笔记」分区、抽屉不再出现该分类、其笔记变为未分类；再删除一个空分类，确认列表不受影响
- [x] 4.3 在 `harmony/entry/src/test/model/DrawerCategories.test.ets` 补删除复位的两条边界用例并运行 `cd harmony; node tools/test.mjs --module entry` 通过

## 5. 文档与截图

- [x] 5.1 更新 `harmony/docs/ui-parity.md`：D-2 与 CG-11 从「豁免」改为「已修复」，写清分类行、点击过滤、长按编辑与删除；补抽屉分类、长按编辑、删除确认三张安卓/鸿蒙对照截图并在截图清单中引用
- [x] 5.2 更新 `harmony/docs/ui-baseline.md`：补分类行图标、行高、计数徽标（`colorPrimary`、圆角 10、11sp、7×1 内边距）的映射行，并核对引用文件名真实存在
- [x] 5.3 检查 `D-2`/`CG-11` 不再出现「豁免」措辞，`docs/screenshots/drawer/` 下新增文件与文档引用一致

## 6. 集成验收

- [x] 6.1 在 `harmony/` 下依次运行 `node tools/test.mjs --module entry`、`node tools/check-layers.mjs`、`node tools/migrate-strings.mjs --check`、`hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`，全部通过
- [x] 6.2 真机走查 spec 的全部场景：抽屉分类排序、计数为 0 仍显示、关闭计数无徽标、选中态、点击过滤、长按编辑、弹层删除与确认、删除当前分类回笔记、改名/改色即时刷新；同时确认笔记页「新增分类」路径未回归。截图留档分类行、长按编辑、删除确认三条（`docs/screenshots/drawer/`）；选中态、关闭计数、删除当前分类与 20+ 分类滚动没有截图，以走查结论为准

## Workflow follow-up

- 评审通过后归档变更，并确认 `openspec/specs/note-organization/spec.md` 已合入「抽屉里的分类」要求。
