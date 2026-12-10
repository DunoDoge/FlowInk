# Tasks

## 1. 数据层：标签注册表与迁移

- [x] 1.1 在 `data/src/main/ets/store/Schema.ets` 新增 `tags(text TEXT PRIMARY KEY NOT NULL)` 表定义，加入 `CREATE_STATEMENTS`，把 `DATABASE_VERSION` 升到 2，并在升级语句中补 `CREATE TABLE IF NOT EXISTS`；验证：新增/更新 `data/src/test/store/Schema.test.ets` 覆盖 v1→v2 升级语句与幂等建表，运行 `node tools/test.mjs --module data` 通过
- [x] 1.2 在 `data/src/main/ets/store/NoteStore.ets` 增加 `listTags()/registerTags()/clearTags()`，`clearAllData()` 一并清理 `tags`，并从 `data` 入口导出；验证：`NoteStore` 单测覆盖注册、去重、排序与清空，`node tools/test.mjs --module data` 通过
- [x] 1.3 更新 `docs/data-schema.md` 记录 `tags` 表与版本 2；验证：文档中的表结构与 `Schema.ets` 一致

## 2. 标签目录与页面接入

- [x] 2.1 在 `domain/src/main/ets/tag/Tags.ets` 增加 `mergeTagCatalog(registry, notes)`：注册表顺序优先、计数来自当前未锁定笔记、注册表独有标签计数为 0；验证：新增 `domain/src/test/tag/Tags.test.ets` 用例覆盖“移除最后一个引用仍保留”和合并顺序，`node tools/test.mjs --module domain` 通过
- [x] 2.2 `entry/src/main/ets/pages/Index.ets` 的 `openBulkTags()` 与 `entry/src/main/ets/pages/EditPage.ets` 的 `openTags()` 改用注册表 ∪ 派生目录，并在打开时把新派生标签写回注册表；验证：新增/更新 entry 单测覆盖空目录仍可打开（有注册表标签时）与标签回写，`node tools/test.mjs --module entry` 通过
- [x] 2.3 标签应用路径（编辑页 `applyTags()`、列表 `applyBulkTags()`）把新增标签写入注册表，移除标签不删除注册表条目；验证：entry 单测覆盖应用后注册表包含新标签、移除后仍保留，`node tools/test.mjs --module entry` 通过

## 3. 锁定内容展示与访问开关即时生效

- [x] 3.1 `entry/src/main/ets/model/ListModel.ets` 的 `displayContent()` 对 `ENC1:` 前缀返回空串，防止任何调用方渲染密文；验证：`ListModel` 单测覆盖密文输入与空输出
- [x] 3.2 `entry/src/main/ets/pages/Index.ets` 在 `reload()` 中构建展示副本：访问密码开启且 `isUnlocked()` 时解密锁定笔记，失败保持遮蔽；展示副本不进入保存路径；验证：新增单测覆盖“可解密→明文、不可解密→遮蔽、关闭访问密码→遮蔽”，`node tools/test.mjs --module entry` 通过
- [x] 3.3 `Index` 的 `noteRowKey()` 纳入遮蔽相关状态（访问密码开关与解锁态），保证切换开关后行立即重建；验证：单测覆盖键随开关变化；在设备上关闭开关后返回列表，锁定笔记立即只显示标题（无重启）
- [x] 3.4 关闭访问密码后同时触发 `refreshCards()`，避免卡片保留旧签名；验证：`node tools/test.mjs --module entry` 通过，并在设备上确认卡片仍按锁定规则显示

## 4. 分享改用系统分享面板

- [x] 4.1 在 `entry/src/main/ets/model/ShareRules.ets` 增加可单测的分享记录构造：文本记录（标题/明文正文）与每个附件的 UTD + 文件 URI；锁定笔记调用前必须是明文；验证：单测覆盖纯文本、单附件、多附件、明文断言，`node tools/test.mjs --module entry` 通过
- [x] 4.2 `platform/src/main/ets/share/ShareService.ets` 改用 `@kit.ShareKit` 的 `systemShare.SharedData` 与 `ShareController.show(..., {selectionMode: BATCH, previewMode: DETAIL})`，删除出站隐式 `startAbility(sendData)`；失败时返回 false 由上层 toast；验证：`node tools/test.mjs --module platform`（或编译检查）通过，设备上分享文本/附件均拉起系统分享面板
- [x] 4.3 编辑页与列表分享入口改用新接口，保留锁定笔记先验密与附件路径解析；验证：设备上分享带附件笔记，面板一次包含文本与全部附件；分享锁定笔记（解锁后）面板文本为明文且无 `ENC1:`

## 5. 卡片配置持久化与即时刷新

- [x] 5.1 `entry/src/main/ets/widgetconfig/WidgetConfigAbility.ets` 扩展实例解析：读取 `ohos.extra.param.key.form_identity`、`formId`、`form_id` 等候选键，并用 hilog 记录入参键名；验证：设备上用 `hdc shell hilog` 捕获长按“编辑”的实际入参，并记录命中的键
- [x] 5.2 `entry/src/main/ets/entryformability/EntryFormAbility.ets` 记录最近添加的列表卡片实例标识；`WidgetConfigPage.load()/save()` 按“入参 → 最近添加 → 唯一已登记 list 卡片”的顺序解析目标，逐个保存并 `fillCard()`，目标缺失时提示不可配置；验证：新增纯函数/单测覆盖解析顺序，`node tools/test.mjs --module entry` 通过；设备上长按编辑关闭缩略图/时间戳并确认，重开配置仍为关闭，卡片立即刷新
- [x] 5.3 `entry/src/main/ets/pages/Index.ets` 的数据变更回调增加防抖的 `refreshCards()`；验证：设备上将卡片上的笔记移入回收站后立即返回桌面，卡片条目消失（无需重启）
- [x] 5.4 更新 `docs/ui-parity.md`（卡片配置与刷新条目）或 `CHANGELOG.md` 记录本次行为修复；验证：文档描述与实现一致

## 6. 验收口径与集成验证

- [x] 6.1 更新验收/测试映射文档（`docs/test-mapping.md` 或验收记录）：批量标签/分类改为“先验密、解锁后全量执行”，分享按单条先验密（列表多选不显示分享入口），跳过提示仅作防御；验证：文档中的用例与 `note-lock`、`note-sharing` 规格场景一致
- [x] 6.2 在真机/具备 Share Kit 面板的设备重跑 P0-2、P0-3、P1-6、P1-11 与深色检查：验证列表无 `ENC1:`、卡片配置保存并刷新、分享面板含明文与附件、关闭访问密码即时遮蔽；保留截图与 dump 证据
- [x] 6.3 运行全量本地单测 `node tools/test.mjs`（在 `harmony/` 下）并确认通过

## Workflow follow-up

- 本变更使用 MODIFIED delta，必须先归档 `port-omninotes-to-harmonyos`，再归档本变更，保证目标主规格已存在。
- 归档后按项目评审要求复核规格合并结果。
