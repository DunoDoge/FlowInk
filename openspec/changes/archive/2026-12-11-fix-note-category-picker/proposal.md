# Proposal

## Why

鸿蒙端笔记详情页的「分类为」对话框目前只有分类列表和列表首行的「移除类别」，没有安卓版底部的「新增分类」入口：用户在整理一条笔记时想建新分类，必须先离开编辑页进入类别页，建完再回到笔记重新选择。同时「移除类别」被放在列表第一行，操作按钮没有落在安卓 MaterialDialog 的底部操作区，顺序也不一致。另外类别创建没有任何重名校验，同名分类会被重复写入。需要在笔记详情页把这条路径补齐并与安卓端对齐。

## What Changes

- **分类对话框重排**：编辑页「分类为」对话框按安卓 `DetailFragment.categorizeNote` 调整为「标题 + 分类列表 + 底部操作区」。底部操作区左侧是「移除类别」（`colorAccent` 文本按钮），右侧是「新增分类」（`colorPrimary` 文本按钮），与 MaterialDialog 的 negative/positive 位置和顺序一致；「移除类别」不再作为列表第一行。
- **新增分类入口**：点「新增分类」关闭分类对话框，进入新建分类界面。新建复用现有类别编辑卡片（名称、颜色、删除按钮隐藏），以「仅创建」模式打开，避免另写一套表单；保存成功后返回笔记页。
- **立即关联当前笔记**：新建分类保存后，返回笔记页时把新分类立即设为当前笔记的分类并保存（只改分类不更新修改时间），标题卡左侧分类色条同步更新；保存成功提示「分类已保存」。新建的取消、返回或点遮罩都回到笔记页，不创建分类、不改变原分类。
- **重名与空名**：名称去掉首尾空白后为空时沿用「缺少类别标题」提示；通过应用界面新建或改名时与已有分类同名（编辑自身除外）时提示「已存在同名分类」，不写库、不产生重复分类。该校验同时覆盖类别页的新建与改名，规则放到领域层纯函数以便主机单测；备份导入与历史数据不做重名清洗。
- **色条即时反馈**：选择、移除或新建分类后立即刷新标题卡分类色条，不再只在进入编辑页时计算一次。
- **文档同步**：更新 `harmony/docs/ui-parity.md` 的编辑页分类对话框条目与分类页 CG-7/CG-11，记录新增入口与导航方式。

明确不做：列表多选状态下的批量「设置分类」对话框（`Index.bulkCategorySheet`）保持现状；类别管理页的入口结构与抽屉结构不变；不改分类数据模型与备份格式。

## Capabilities

### New Capabilities

（无）

### Modified Capabilities

- `note-organization`: 新增「笔记详情页的分类设置」要求（分类对话框的标题、列表与底部按钮位置/顺序，选择与移除，新增分类并在保存后立即关联当前笔记，取消创建）；修改「分类的增删改」要求，补充通过应用界面新建或改名时分类名称不得与已有分类重名（编辑自身除外）。

## Impact

- 代码：`harmony/entry/src/main/ets/pages/EditPage.ets`（分类对话框重排、新增入口、返回后关联与色条刷新）、`harmony/entry/src/main/ets/pages/CategoryPage.ets`（仅创建模式、重名/空名校验、创建结果回传）、`harmony/entry/src/main/ets/model/CategoryPicker.ets`（跨页面回传键）、`harmony/domain/src/main/ets/note/Category.ets`（名称校验纯函数）与 `harmony/domain/Index.ets`（导出）。
- 测试：`harmony/domain/src/test/note/Category.test.ets` 与 `harmony/domain/src/test/List.test.ets` 登记；设备端按 `hvigorw onDeviceTest` 或真机手工走查（编辑页新建、取消、重名、空名）。
- 文案：`harmony/AppScope/resources/base/element/string.json` 与 `zh_CN`、`zh_TW` 增加「已存在同名分类」（鸿蒙专有文案，按约定至少提供 base 与 zh_CN，手工添加后重跑 `migrate-strings.mjs` 会保留）。
- 文档：`harmony/docs/ui-parity.md`。
- 兼容性：不改数据库结构、备份 JSON、分类标识规则；已有同名分类数据不清理，只阻止新的重名写入。
- 验证：`node tools/test.mjs --module domain`、`node tools/check-layers.mjs`、`hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`；真机走查编辑页分类对话框按钮位置与新建/取消/重名/空名四条路径。
