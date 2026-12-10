# Design

## Context

- 现状与验收证据见 `proposal.md`，需求契约见各 delta spec。
- 列表遮蔽：`ListModel.listItemOf()` 用 `masked = note.locked && !options.passwordAccess` 决定是否清空正文；`Index.listOptions()` 从设置读取 `passwordAccess`。锁定正文在库中是 `ENC1:` 密文，访问密码开启时直接进入 `displayContent()`，于是列表出现密文。
- 列表渲染：`Index` 的 `ForEach` 使用 `noteRowKey()`（含归档/回收站/锁定/置顶/提醒/分类）作为键；仅切换访问密码不会改变键，行会被复用，这是“关掉开关仍显示旧内容、重启才恢复”的直接原因。
- 标签：`domain/tag/Tags.ets` 的 `retrieveAllTags()` 完全由笔记正文派生；`Index.openBulkTags()` 与 `EditPage.openTags()` 在标签列表为空时直接退出，因此移除最后一个 `#work` 后标签池消失。
- 分享：`platform/share/ShareService.ets` 用 `context.startAbility({action:'ohos.want.action.sendData'})` 隐式投递；本机无分享目标时被 FlowInk 自身的 `ShareLaunch.handleLaunch()` 接收并按“入站分享”新建笔记，造成重复。
- 卡片：`WidgetConfigAbility` 只读取 `ohos.extra.param.key.form_identity`；`WidgetConfigPage.save()` 仅在 `formId !== ''` 时写库并 `fillCard`。长按“编辑”路径下实例标识缺失时，配置写不进去也不刷新。卡片刷新 `CardRefresh.refreshCards()` 只在 `Index.onPageShow()` 调用。
- 数据库：`DATABASE_VERSION = 1`，`Schema.ets` 汇总 `CREATE_STATEMENTS` 与 `UPGRADE_STEPS`；`clearAllData()` 删除各表。

## Goals / Non-Goals

**Goals:**
- 锁定正文在“访问密码开启且已解锁”时可读，其余状态遮蔽，任何界面不出现 `ENC1:`。
- 标签集合持久化并可再次选择；清空数据时同步清空。
- 出站分享使用系统分享面板，一次携带明文文本与全部附件；入站分享语义不变。
- 卡片配置在长按编辑路径可保存并立即刷新；数据变化时卡片即时刷新。
- 与上游一致的“批量操作先验密”语义在规格与验收口径中固定下来。

**Non-Goals:**
- 不改动视觉还原与深色主题实现；不改备份文件格式；不引入生物识别/防截屏；不解决模拟器相机缺失；不重构统计页。

## Decisions

### D1 锁定内容的展示：解密视图 + 双保险遮蔽

- `Index.reload()` 在内存已解锁（`isUnlocked()`）且 `passwordAccess` 开启时，把锁定笔记复制为“展示副本”，用 `decryptContent()` 得到明文后再交给 `listItemOf()`；解密失败或未解锁时保持原样。
- `displayContent()` 增加兜底：正文以 `ENC1:` 开头时返回空串；`noteRowKey()` 追加遮蔽相关状态（`passwordAccess` 与解锁状态），使开关切换立即可见，不再依赖重启。
- 展示副本只用于渲染，不进入保存路径，避免把明文写回锁定笔记。
- 备选方案：始终遮蔽（放弃访问密码开启时的可读性）——与上游行为不符，弃用；在查询层解密——RDB 查询无法调用异步解密，弃用。

### D2 标签注册表：独立表 + 合并目录

- 数据库版本 1→2，新增 `tags(text TEXT PRIMARY KEY NOT NULL)`；`CREATE_STATEMENTS` 对新库建表，`UPGRADE_STEPS` 对老库执行 `CREATE TABLE IF NOT EXISTS`。
- 新增 `NoteStore.listTags()/registerTags()/clearTags()`；`clearAllData()` 一并删除 `tags`。
- `domain/tag/Tags.ets` 增加 `mergeTagCatalog(registry: string[], notes: Note[]): Tag[]`：使用计数来自当前（未锁定）笔记，注册表独有标签计数为 0，顺序按注册表插入顺序，末尾追加新派生标签。
- 标签弹层（编辑页与批量）改为“注册表 ∪ 派生”，打开时把新派生标签写回注册表；应用标签时把新增标签写回注册表；移除标签不删除注册表条目。
- 老库首次打开标签目录时惰性回填：从现有未锁定笔记派生并注册（锁定笔记的密文无法派生，升级前已锁笔记的标签可能缺失；解锁并保存后会重新注册）。
- 备选方案：继续派生并允许空目录提示——无法满足“再次添加”验收，弃用；把标签存进首选项——与数据库事务/清空数据一致性差，弃用。

### D3 分享：系统分享面板一次性携带文本与附件

- 用 `@kit.ShareKit` 的 `systemShare.SharedData` + `ShareController.show(context, {selectionMode: BATCH, previewMode: DETAIL})` 替代隐式 `sendData`。
- 实机发现系统限制：BATCH（多选）模式只接受文件类型的记录，纯文本记录不能与文件混在同一次分享里（错误码 1003702001）。因此：纯文本笔记用 TEXT 记录发起（BATCH 被拒绝时退回 SINGLE 打开同一面板）；带附件时先把明文文本写入缓存目录的 `.txt` 文件，再与全部附件一起以文件记录 BATCH 分享，保证同一次面板里同时有明文文本与全部附件（文本以明文文件形式提供，接收方拿到的仍是明文，不出现 `ENC1:`）。该临时文件在分享面板关闭后延迟删除，下次分享前再兜底清理一次。
- 数据组装放在 entry 的 `ShareRules`（纯函数，可单测）：文本记录 `utd: uniformTypeDescriptor.UniformDataType.PLAIN_TEXT, title: note.title, content: 明文正文`；每个附件一条记录，UTD 由 mimeType 映射（图片/视频/音频/通用文件），`uri` 使用 `fileUri.getUriFromPath()`。
- 锁定笔记沿用先验密；分享前 `decryptContent()`，失败则提示并中止。附件数量与描述信息受 Share Kit 200KB 描述上限约束，超限时提示不可分享（设计取舍，不在 spec 中展开）。
- 出站不再广播，因此不会出现“分享给自己生成重复笔记”；`EntryAbility` 的入站 `sendData` 处理保留。
- 备选方案：仅防止自接收——分享面板仍缺失，弃用。

### D4 卡片配置：实例解析链 + 保存即刷新

- `WidgetConfigAbility.remember()` 解析多个候选键：`ohos.extra.param.key.form_identity`、`formId`、`form_id`；同时用 hilog 记录入参键名，实机确认长按编辑实际传递的字段。
- `EntryFormAbility.onAddForm()` 记录最近添加的卡片实例标识（首选项或 AppStorage），作为兜底。
- `WidgetConfigPage.load()` 解析顺序：入参标识 → 最近添加的列表卡片 → 已登记 `list` 卡片（唯一时）。`save()` 对解析出的目标逐个 `saveWidgetConfig()` 并 `fillCard()`；目标缺失时提示不可配置而非静默成功。
- 保存后调用 `refreshCards()` 更新登记签名，确保下一次数据刷新不会因签名陈旧而跳过。
- 备选方案：仅修入参键名——依赖桌面实现细节，风险高，弃用；把所有列表卡片统一配置——在多卡片场景下会误改，作为最后兜底并记录。

### D5 卡片刷新时机

- `Index` 的 `onDataChanged` 回调除 `reload()` 外增加防抖（约 300ms）的 `refreshCards()`；回收站/删除/恢复/标签/分类等操作都走该数据变更通道。
- `CardRefresh.refreshCards()` 已按内容签名跳过无变化实例，重复调用成本可控。
- 备选方案：在每个操作后手动刷新——容易漏改，弃用。

### D6 批量操作守卫口径

- 保留 `Index.withPassword()` 与 `pendingGuardedAction`：标签、分类、移入回收站等批量操作在含锁定笔记时先验密，验证通过后补做原操作；分享与编辑页入口是单条操作，按 `note-sharing` 的“分享锁定笔记前验证”处理。
- `applyBulkTags()` 的“跳过”计数保留为防御逻辑（仅在弹层已打开而解锁态丢失时触发），不作为正常验收路径。
- 验收文档与测试用例改为“未解锁操作 → 密码弹层 → 解锁后全量执行”，避免以“跳过提示”作为通过标准。

## Risks / Trade-offs

- [数据库升级] 老库新增 `tags` 表失败或重复执行 → `CREATE TABLE IF NOT EXISTS` 幂等；版本号只在成功执行后提交；补升级单测。
- [锁定笔记标签回填] 升级前已锁笔记的标签无法从密文派生 → 首次解锁/编辑这些笔记时重新注册；在发布说明中注明。
- [列表解密开销] 访问密码开启时每次 reload 解密全部锁定笔记 → 依赖 AES-GCM 与笔记规模，可接受；仅内存副本，不写库。
- [FOR_EACH 键变化] 行键加入遮蔽状态会导致开关切换时整体重建 → 可接受，换取立即正确。
- [桌面入参不确定] 长按“编辑”的入参键名因桌面版本而异 → 实机 hilog 确认 + 兜底链；兜底为“最后添加的列表卡片”，多卡片且无法唯一确定时配置页提示不可配置而不误改，已在 `note-widgets-shortcuts` 规格场景中固定。
- [分享面板可用性] 模拟器可能仍无可用分享目标 → 验收使用具备 Share Kit 面板的设备；无目标时至少应出现系统面板或失败提示，不再静默拉起无关应用。
- [归档顺序] 本变更使用 MODIFIED delta，目标能力的主规格尚未落盘 → 必须先归档 `port-omninotes-to-harmonyos`，再归档本变更；已在任务中注明。

## Migration Plan

1. 提升 `DATABASE_VERSION` 到 2，执行 `tags` 表迁移；启动后首次打开标签目录时惰性回填。
2. 分享与卡片改动无数据迁移；卡片配置沿用 `widget_config` 表。
3. 回滚策略：`tags` 表对旧版本无副作用，可保留；分享与遮蔽修复无需回滚数据。
4. 发布顺序：先合并并归档 `port-omninotes-to-harmonyos`，再归档本变更，保证 MODIFIED 规格有落点。

## Open Questions

（无阻塞问题。实现阶段已在模拟器上用 hilog 确认：桌面长按“编辑”传入的实例参数键是 `formId`（不是 `ohos.extra.param.key.form_identity`），解析链已覆盖。）
