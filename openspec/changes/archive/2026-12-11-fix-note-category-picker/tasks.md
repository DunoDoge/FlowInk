# Tasks

## 1. 领域层：分类名称校验

- [x] 1.1 在 `harmony/domain/src/main/ets/note/Category.ets` 增加 `CategoryNameProblem` 与 `categoryNameProblem(name, existing, editingId)`：先去掉首尾空白，空名返回 `Empty`，与 `id !== editingId` 的分类同名返回 `Duplicate`，否则 `None`；在 `harmony/domain/Index.ets` 导出。验证 `node tools/check-layers.mjs` 通过且 `domain` 没有引入系统 Kit
- [x] 1.2 新增 `harmony/domain/src/test/note/Category.test.ets`，覆盖空名、首尾空白、同名新建、改名撞名、编辑自身不算重名与不区分大小写之外的普通同名；在 `harmony/domain/src/test/List.test.ets` 登记。验证 `node tools/test.mjs --module domain` 全部通过

## 2. 类别页：仅创建模式与名称校验

- [x] 2.1 在 `harmony/AppScope/resources/base/element/string.json`、`zh_CN`、`zh_TW` 手工添加 `category_name_exists`（英文 `Category name already exists`、简中 `已存在同名分类`、繁中 `已存在同名分類`）。验证 `node tools/migrate-strings.mjs --check` 通过，且三个目录都能用 `$r('app.string.category_name_exists')` 取到
- [x] 2.2 `CategoryPage.aboutToAppear()` 读取路由参数 `createOnly`；为真时 `build()` 只渲染遮罩与编辑卡片（不渲染标题栏与分类列表），加载完分类后立即 `startAdd()`。验证带 `{ createOnly: true }` 打开页面时首屏就是宽 60% 的编辑卡片，没有分类列表与标题栏
- [x] 2.3 `CategoryPage.save()` 在写库前 `await categories()` 取当前分类，用 `categoryNameProblem` 校验：空名显示 `category_missing_title`，重名显示 `category_name_exists`，两种情况都不写库、不关闭卡片。验证在设备上分别用空名与已有名称保存，卡片保持打开且提示正确，分类列表数量不变
- [x] 2.4 `CategoryPage` 在 `createOnly` 且新建成功时把新分类标识写入 `AppStorage` 的 `flowink.pendingCreatedCategory` 后 `router.back()`；取消（点遮罩、系统返回）在 `createOnly` 下直接 `router.back()`，不写库；普通管理模式保持「保存后停留在列表」的现有行为。验证从笔记页进入新建后保存会返回上页，取消则原样返回且数据库没有新增记录
- [x] 2.5 更新 `harmony/docs/ui-parity.md` 分类一节：CG-7 补充「新增分类从笔记分类对话框进入」，CG-11 把「豁免」改为已实现并说明用 `createOnly` 路由复用编辑卡片。验证文档中的入口描述与 2.4 的实际路径一致

## 3. 编辑页：分类对话框与新建关联

- [x] 3.1 重写 `EditPage.categorySheet()`：保留标题「分类为」，列表只放分类（当前分类继续显示 ✓），底部固定操作区左侧是「移除类别」（`TEXTUAL` + `colorAccent`）、右侧是「新增分类」（`TEXTUAL` + `colorPrimary`），删除原列表首行的移除项；保持固定高度让列表独立滚动。验证对话框在 0 个、1 个、多个分类时都显示两个按钮，位置与顺序和安卓截图一致
- [x] 3.2 在 `EditPage` 增加 `stripEnabled` 状态与 `applyCategory(category | null)`：选择、移除分类都走它来设置 `editor.category`、按分类配色重算 `categoryStrip` 并刷新信息面板。验证选择分类后标题卡左侧立即出现该分类颜色、移除后立即消失，且 `settings_colors_app` 为「禁用 / 仅列表」时不显示色条
- [x] 3.3 「新增分类」先关闭分类对话框，再 `pushUrl('pages/CategoryPage', { createOnly: true })`。验证点击后不再看到旧的「分类为」对话框，返回时直接回到笔记页
- [x] 3.4 `EditPage.onPageShow()` 读取并立即删除 `flowink.pendingCreatedCategory`，按标识取回分类后调用 `applyCategory`、`save(false)` 并提示 `category_saved`。验证新建分类保存后返回笔记，笔记立即归入新分类、分类色条更新、重新打开笔记时分类仍在，且笔记的修改时间不变
- [x] 3.5 保持分类对话框与新建页面的返回键行为：分类对话框打开时返回只关闭对话框；新建卡片里颜色面板打开时先关面板，编辑卡片打开时返回即取消创建并回到笔记。验证系统返回与点遮罩两条路径都不会创建分类、不会改变原分类
- [x] 3.6 更新 `harmony/docs/ui-parity.md` 编辑页一节：新增「分类为对话框」条目，记录标题、分类列表、底部「移除类别 / 新增分类」的位置与颜色，以及从该对话框进入新建分类的路径。验证条目与实际实现和安卓截图一致

## 4. 变更说明

- [x] 4.1 在 `harmony/CHANGELOG.md` 的「未发布」下新增本变更的小节，记录分类对话框重排、新增分类立即关联、重名/空名/取消处理与文档更新。验证小节标题包含 OpenSpec 变更名，内容与实现一致

## 5. 集成验证

- [x] 5.1 运行 `node tools/check-layers.mjs`、`node tools/test.mjs` 与 `hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`，确认分层检查、全部本地单测与构建通过
- [x] 5.2 在真机按验收矩阵走查并留存截图：标题栏分类入口仍在附件之后、标签之前；打开分类对话框、选择分类、移除分类、无分类时的新增按钮、新建并立即关联、取消新建、空名、重名。确认按钮位置/顺序与安卓一致，且重名不产生重复分类

## 6. 评审修复（复现问题）

- [x] 6.1 `CategoryPage.save()` 增加进行中保护，连点「确定」只写一条分类，`createOnly` 只返回一次
- [x] 6.2 `EditPage` 保存函数返回是否已保存；消费新建分类前等待正在进行的保存，只有保存成功才提示「分类已保存」；回传协议收进 `CategoryPicker` 的 `publishCreatedCategory` / `takeCreatedCategoryId`
- [x] 6.3 修正 `ui-parity.md`：新条目改用未被书面豁免占用的 E-11、结论改为「已修复」，CG-11 保持「豁免」，编辑页差异数改为 10
- [x] 6.4 `Category.test.ets` 注释明确说明没有对应的安卓测试类，重名规则为本端口新增
- [x] 6.5 重跑 domain/全量本地单测、字符串检查与 `assembleHap`，并在真机复验连点「确定」只产生一条分类
- [x] 6.6 新增 `entry/src/ohosTest/ets/test/CategoryPickerDevice.test.ets`，在设备上验证回传标识写入、取走即删除与无效标识忽略；`hvigorw onDeviceTest -p module=entry` 中该套件 2 个用例通过（既有的 DataDevice 5 个用例因测试上下文不可用报错，与本次改动无关）
