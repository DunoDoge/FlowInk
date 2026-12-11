# Design

## Context

编辑页的分类选择目前是一个居中的 `CenteredDialog`：标题「分类为」、固定 360vp 高、「移除类别」作为列表第一行，后面是分类列表，没有新增入口（`EditPage.categorySheet()`）。类别管理页 `CategoryPage` 已经实现了与安卓 `CategoryActivity` 对齐的居中编辑卡片（宽 60%、名称居中输入、19 色色板、RGB 滑杆、删除确认），并已有 `flowink.pendingCategory` 这种用 `AppStorage` 在页面间回传选择的先例。安卓 `DetailFragment.categorizeNote()` 的契约是：MaterialDialog 的 positive 按钮「新增分类」启动 Dialog 主题的 `CategoryActivity`，返回 `RESULT_OK` 时把 extra 里的分类设给 `noteTmp`；取消返回则不改分类。

约束：界面状态管理只能用 V2；页面只做展示与转发，可单测的判断下沉到领域层；新增文案手工放在 `AppScope/resources/`（至少 base 与 `zh_CN`），字符串迁移脚本会保留；本地单测走 `node tools/test.mjs`。

## Goals / Non-Goals

**Goals:**

- 分类对话框的按钮位置与顺序、新增分类的路径与返回结果都对齐安卓。
- 新建的分类保存后立即关联到当前笔记并落库，且不刷新笔记的修改时间。
- 空名、重名、取消创建三条边界有明确且可测试的行为。
- 复用既有分类编辑界面，不复制一份表单，也不破坏类别管理页现有行为。

**Non-Goals:**

- 不把分类创建做成编辑页内嵌的独立表单（会复制色板、删除确认与返回键处理）。
- 不改批量分类对话框、抽屉分类结构和分类数据模型。
- 不清理数据库中已经存在的同名分类。

## Decisions

### 1. 新建类别复用 `CategoryPage` 的「仅创建」模式

`CategoryPage` 已经不是普通的列表页：它的编辑卡片本身就是安卓 Dialog 主题 `CategoryActivity` 的等价物（`docs/ui-parity.md` CG-1–CG-10），项目里 `StatsPage` 也用同样的「整页渲染成居中卡片」方式模拟 Dialog Activity。新增一个 `createOnly` 路由参数：

- `aboutToAppear` 读取 `router.getParams()`，`createOnly === true` 时跳过标题栏与分类列表的渲染，加载完分类后立刻 `startAdd()`。
- `build()` 在 `createOnly` 时只渲染遮罩与编辑卡片，保持与安卓相同的宽 60% 白卡、名称输入、色圈、确定按钮；删除按钮因为 `editingId === 0` 自然隐藏。
- 保存成功时不再停留在列表，而是把新分类标识写入 `AppStorage` 后 `router.back()`。
- 取消（返回键、点遮罩）在 `createOnly` 下直接 `router.back()`，不写库。

备选方案：在 `EditPage` 内嵌一份创建表单。否掉的原因是必须重复色板、RGB 滑杆、删除确认和返回键分层，或者把 `CategoryPage` 的状态抽成公共组件并重做返回键处理，风险与收益不成比例。备选方案：直接打开普通 `CategoryPage`。否掉的原因是会先看到分类列表，与安卓「点新增直接进编辑卡片」的顺序不一致。

### 2. 用 `AppStorage` 的专用键回传新建结果

`router.back()` 没有结果参数，沿用项目已有的 `flowink.pendingCategory` 模式，新增 `flowink.pendingCreatedCategory` 保存新建分类的标识：

- `CategoryPage` 仅在新建成功且 `createOnly` 时写入该键。
- `EditPage.onPageShow()` 先读取并**立即删除**该键，再按标识取回分类、设为 `editor.category`、刷新色条并 `save(false)`，最后提示「分类已保存」。
- 删除键保证 `Index.onPageShow()` 不会在之后误消费；只在成功路径写键保证取消时笔记原分类不受影响。

`save(false)` 与现有「选择分类」走同一条保存路径：`planSave` 只看到分类差异，`noteToPersist` 会合并外部改动并保持修改时间不变（`needsLastModificationUpdate` 把分类排除在内容变化之外）。

编辑页离开时会自动保存一次；如果返回笔记页时这次保存仍在进行，直接写新分类会被它随后用数据库副本覆盖。因此消费新建分类前先等待正在进行的保存结束（最多约 5 秒），保存函数返回“是否已处于已保存状态”，只有成功才提示「分类已保存」，锁定未验证、笔记已删除等被拒绝的情况不再假报成功。

### 3. 空名与重名校验下沉到领域层

在 `domain/src/main/ets/note/Category.ets` 增加：

```ts
export enum CategoryNameProblem { None, Empty, Duplicate }
export function categoryNameProblem(name: string, existing: Category[], editingId: number | null): CategoryNameProblem
```

规则：先去首尾空白；为空返回 `Empty`；与 `existing` 中 `id !== editingId` 的分类名称（同样去空白后）完全相同返回 `Duplicate`；否则 `None`。比较区分大小写，保持与安卓按名称原样保存的行为一致，只阻止完全同名的重复记录。

`CategoryPage.save()` 在写库前用**当场重新读取**的 `categories()` 调用该校验（避免页面打开后列表过期）：`Empty` 显示 `category_missing_title`，`Duplicate` 显示新增的 `category_name_exists`，两种情况都不写库、不关闭卡片。该函数有纯单测，覆盖空名、同名新建、改名撞名、编辑自身不算重名、首尾空白等用例。校验只覆盖应用界面的新建与改名；备份导入和历史数据可能已有同名分类，本次不做清洗（proposal 的 Impact 已说明）。

保存函数自带进行中保护：`确定` 被连点时第二次直接返回，避免两次用同一份分类快照通过重名校验、写入两条同名分类，也避免 `createOnly` 下重复 `router.back()` 多退一层。

新增文案 `category_name_exists`：

- base: `Category name already exists`
- zh_CN: `已存在同名分类`
- zh_TW: `已存在同名分類`

按约定手工添加，`node tools/migrate-strings.mjs --check` 不会把它删掉。

### 4. 分类对话框布局：标题 + 列表 + 底部操作区

保持 `CenteredDialog`（宽 80%、固定 360vp）与标题「分类为」，把「移除类别」从列表首行移到卡片底部：

- 列表只放分类，当前分类仍显示 ✓（现有的可见状态，不额外改动）。
- 底部操作区固定在卡片底部，左侧 `Button(remove_category)` 用 `ButtonStyleMode.TEXTUAL` + `colorAccent`，右侧 `Button(add_category)` 用 `ButtonStyleMode.TEXTUAL` + `colorPrimary`，中间 `Blank()` 撑开。这与 MaterialDialog 的 negative（左）/ positive（右）一致，也和类别页删除/确定的配色一致。
- 没有分类时列表为空，底部两个按钮仍然显示（安卓在没有分类时同样只有操作按钮）。
- 固定高度使操作区不随列表滚动，避免把按钮放进外层 `CenteredDialog` 的 `Scroll` 里；列表继续用 `layoutWeight(1)` 在卡片内部滚动。

「新增分类」点击后先关闭分类对话框再 `pushUrl('pages/CategoryPage', { createOnly: true })`，避免返回时旧对话框还在。

### 5. 分类色条即时刷新

`EditPage` 目前只在 `load()` 里根据 `usesCategoryStrip(colorModeOf(settings_colors_app))` 计算一次 `categoryStrip`。改为保存一个 `stripEnabled` 状态并抽出 `applyCategory(category | null)`：

- 选择、移除、以及返回后消费新建分类时都调用它。
- 它设置 `editor.category`、按配色设置与分类颜色重算 `categoryStrip` 并 `refreshInfo()`。
- 配色设置为「禁用」或「仅列表」时色条始终为空，保持现有规则。

安卓 `setTagMarkerColor()` 在选择和新建后都会立即改标记色；鸿蒙当前不刷新是可见缺口，一并补上。

### 6. `createOnly` 的返回键分层

新建卡片打开时：颜色面板打开 → 先关面板并回滚颜色；编辑卡片打开 → `router.back()` 取消创建（不保存）；其余情况交给默认返回。点遮罩与系统返回走同一取消路径。这样「取消创建」不会先回到分类列表页，符合安卓取消后直接回到笔记的顺序。

## Risks / Trade-offs

- **[路由页代替 Dialog 主题 Activity]** → 安卓是 Activity 切换，鸿蒙是路由切换，转场动画不同。`createOnly` 只渲染遮罩与宽 60% 卡片，视觉结果一致；在 `ui-parity.md` 记录为端口结构差异，不伪装成像素级一致。
- **[`AppStorage` 键残留导致误关联]** → 只在新建成功路径写键，`EditPage.onPageShow()` 读取后立即删除；取消路径不写键。
- **[从笔记跳转到类别页时 `onPageHide` 自动保存与返回后的保存竞争]** → 消费新建分类前等待正在进行的保存结束（约 5 秒上限）；保存函数返回是否成功，只有成功才提示，避免假报成功。
- **[重名校验基于读取快照]** → 保存前重新 `await categories()` 再校验，避免用页面打开时的旧列表。
- **[数据库中已存在的同名分类]** → 本次只阻止新的重复写入，不做数据清洗，避免在未确认的情况下改动用户数据；在文档中注明。
- **[固定 360vp 高度在无分类时留白]** → 与现有对话框一致，优先保证底部操作区固定与列表滚动稳定；不引入嵌套滚动改造。
- **[创建空笔记时选中/新建分类会立即落一条只有分类的笔记]** → 这是现有「选择分类立即保存」的既有路径，本次不改变其语义，也不在需求中新增空笔记规则。

## Migration Plan

无数据库结构与备份格式变更。上线步骤：领域层校验函数与单测 → 类别页 `createOnly` 与校验 → 编辑页对话框与回传 → 字符串资源 → 文档。回滚只需还原这些文件；已经写入的分类与笔记数据不需要迁移。

## Open Questions

（无）
