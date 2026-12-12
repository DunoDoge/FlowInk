# Design

## Context

`Index` 的抽屉目前是两个列表：上面是按分区过滤后的入口（`drawerEntries()`），下面是固定「类别」与「设置」两行；分类数据只在进入 `CategoryPage` 后才读取，分类的编辑与删除藏在那一页的行长按里（[Index.ets](harmony/entry/src/main/ets/pages/Index.ets#L584-L613)、[CategoryPage.ets](harmony/entry/src/main/ets/pages/CategoryPage.ets#L100-L113)）。安卓的抽屉由 `CategoryMenuTask` 从数据库取全部分类，`CategoryBaseAdapter` 渲染着色图标、名称、计数徽标与选中态；点击过滤，长按 `editTag()` 打开 `CategoryActivity` 弹层，删除在弹层里，删除当前分类时把导航重置回笔记。

`CategoryPage` 现在同时承担三件事：路由宿主、分类列表页、编辑卡片（含调色盘与删除确认）。要让 `Index` 也能弹出同一个编辑卡片，必须把编辑器从页面里拆出来，否则会出现两份表单。

约束：界面只用 V2；`Index` 属于 entry 层，可直接调用 `data`；不改数据库、备份与分类排序；新增文案走字符串资源（本变更预计不需要新文案）。

## Goals / Non-Goals

**Goals:**

- 抽屉直接列出分类，外观与交互对齐安卓（着色图标、计数徽标、选中态、点击过滤、长按编辑）。
- 删除入口回到用户能找到的位置：长按分类 → 编辑弹层 → 删除 → 确认。
- 编辑卡片只有一份实现，笔记页「新增分类」与抽屉长按共用。
- 删除当前分类后导航回到「笔记」，其它修改后抽屉与列表立即刷新。

**Non-Goals:**

- 不改分类数据模型、备份格式、名称排序与重名规则。
- 不改笔记页「分类为」对话框、批量分类与分区/动态菜单逻辑。
- 不做抽屉内搜索、分类拖拽排序或分类颜色在抽屉文字上的对比度补偿。

## Decisions

### 1. 分类行并入现有分区 List，设置保持底部固定

`Index` 增加一个分类列表状态，在 bootstrap、`reload()` 与 `onPageShow` 时用 `categories()` 刷新。抽屉上部 List 在分区行之后追加分类行，下部 List 只留「设置」；固定「类别」行删除。

分类行的 ForEach 键包含名称、颜色、计数、徽标开关与选中态：ArkUI 在键不变时会复用旧行，只换计数不会让徽标重绘（与列表 `noteRowKey` 的原因相同）。

这样分类多时只有上部列表滚动，设置入口仍固定在底部，和安卓「分区列表 + 分类列表 + 设置 footer」的排列顺序一致（安卓的设置 footer 随分类列表滚动，这里固定在底部，保证分类再多也够得到）。备选方案是把分类放进独立 `Scroll`，但那会在 `SideBarContainer` 里再套一层滚动，手势与高度更麻烦。

### 2. 编辑器抽成 `components/CategoryEditor.ets`

组件拥有完整的弹层栈：遮罩、编辑卡片、调色盘、删除确认，以及名称校验、颜色状态与保存/删除调用；对外只暴露初始分类、`createOnly` 与 `onSaved` / `onDeleted` / `onCancel` 事件。`CategoryPage` 变成“仅创建”的薄宿主，`Index` 在长按分类时直接渲染它。

备选方案 A：给 `CategoryPage` 加 `editCategoryId` 路由参数，长按后跳转过去。否决原因：路由会把抽屉关掉，弹层背后变成列表页，和安卓“抽屉保持打开、被遮罩压暗”不一致，而且分类列表页仍然留着。备选方案 B：在 `Index` 里复制一份表单。否决原因：两份调色盘与删除确认必然漂移。

### 3. 长按在抽屉内打开弹层

分类行用 `LongPressGesture` 打开编辑器；编辑器放在 `Index` 最外层 `Stack` 里（与其它 `CenteredDialog` 同级），因此遮罩覆盖内容区与抽屉，抽屉保持渲染作为背景。点击行仍走 `changeSection(Category, id)` 并关闭抽屉。

### 4. 删除与刷新的责任放在 `Index`

编辑器只负责数据写入并发出 `onDeleted(id)` / `onSaved(category)`。`Index` 收到后：

- 用纯函数判断被删的是不是当前分类；是则 `changeSection(Notes, 0)`，否则 `reload()` 并刷新分类行与标题。
- 改名/改色后 `reload()` 刷新分类行、分区计数与列表行，并用新名称更新 `categoryTitle`。列表的分类色条取笔记里的分类副本，`noteRowKey` 因此把分类颜色算进行键，否则 ForEach 会复用旧行、色条停在旧颜色。

`CategoryPage` 的仅创建流程继续沿用现有 `publishCreatedCategory` + `router.back()`，不改笔记页消费逻辑。

### 5. 纯规则放 `model/DrawerCategories.ets`

新增 `drawerCategoryRows(categories, showCount)`（每行包装一个 `Category` 并附带是否显示徽标的开关）与 `shouldResetNavigation(section, currentCategoryId, deletedId)`，在主机单测里锁定排序输入、徽标开关、删除复位与“删别的分类不复位”。行数据只包装 `Category`、不复制它的字段，避免与数据层重复。

### 6. 行外观按安卓 `drawer_list_item.xml` 与 `category_count_bg.xml`

| 元素 | 安卓 | 鸿蒙 |
| --- | --- | --- |
| 行高 / 左右留白 | 48dp / 16dp | 48vp / 16vp |
| 图标 | 28dp 文件夹，按分类色 tint | 28vp `ic_folder_special_white_24dp`，PNG 用 `colorFilter(分类色)` 着色（`fillColor` 单独设置只对 SVG 生效） |
| 名称 | 16sp，选中加粗并取分类色，否则 `drawer_text` | 同（16fp） |
| 计数徽标 | `colorPrimary` 圆角 10dp，白字 11sp，内边距 7×1dp | 同（圆角 10vp、11fp、7×1vp），右外边距 16vp |
| 计数开关 | `settings_show_category_count` | 同，关闭时不渲染徽标 |

分类颜色按完整 ARGB 使用（alpha 会作用在图标与选中文字上），与安卓一致；不做额外对比度处理。

### 7. 单独处理分类很多时的抽屉高度

分类行加进上部 List 后，`layoutWeight(1)` 保证列表可滚动、设置不被挤出屏幕。实现在真机上用 20+ 分类验证滚动与长按不误触。

## Risks / Trade-offs

- **[抽取编辑器引入回归]** → 机械搬移现有卡片/调色盘/删除确认代码，先让 `CategoryPage` 的仅创建流程在设备上跑通，再接 `Index`；两处共用同一组件，避免行为漂移。
- **[抽屉与弹层层级]** → 编辑器放最外层 `Stack`，遮罩覆盖抽屉；若放进 `SideBarContainer` 的侧栏里会被裁切，验证时专门检查长按后抽屉背景仍在。
- **[删除当前分类的时序]** → 先复位导航再 reload，避免用已删除的 `categoryId` 查询；纯函数单测覆盖“删当前”和“删其它”两条分支。
- **[半透明分类色降低抽屉文字可读性]** → 与安卓一致，属于用户选择；文档注明，不做补偿。
- **[移除「类别」页后创建入口是否够用]** → 创建仍可从笔记「分类为」→「新增分类」进入，与安卓一致；真机确认这条路径未受影响。

## Migration Plan

无数据迁移。上线顺序为纯规则与单测 → 抽取编辑器并让 `CategoryPage` 继续可用 → `Index` 抽屉分类行与长按 → 删除复位与刷新 → 文档/截图。回滚只需还原 `Index.ets`、`CategoryPage.ets`、新增组件与模型文件，不涉及数据库。
