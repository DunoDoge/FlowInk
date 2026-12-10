# 表结构说明

数据库文件是应用沙箱内的 `flowink.db`，表结构由 `data/src/main/ets/store/Schema.ets` 定义，读写由 `NoteStore.ets` 执行。约定：主键全局唯一、不自增，后续版本只允许新增列或新增表；每次变更都把 `DATABASE_VERSION` 加一，并在 `UPGRADE_STEPS` 里补一步（`ALTER TABLE ... ADD COLUMN` 或 `CREATE TABLE IF NOT EXISTS`），由 `isAdditiveOnly` 检查。

本文件与 `Schema.ets` 的一致性由 `tools/test/schema-doc.test.mjs` 检查。

## notes

一条笔记。主键沿用安卓版的语义：首次创建时刻的 13 位毫秒时间戳，导出的备份文件名要用它。

| 列 | 类型 | 说明 |
|---|---|---|
| `creation` | INTEGER | 主键，13 位毫秒时间戳，创建后不变 |
| `last_modification` | INTEGER | 修改时间；只改分类、归档、回收站、锁定状态时不更新 |
| `title` | TEXT | 标题 |
| `content` | TEXT | 正文；锁定笔记存密文，鸿蒙版加密的内容带 `ENC1:` 前缀 |
| `archived` | INTEGER | 是否归档（0/1） |
| `trashed` | INTEGER | 是否在回收站（0/1） |
| `alarm` | TEXT | 提醒时间的字符串形式，与安卓版一致 |
| `reminder_fired` | INTEGER | 提醒是否已触发（0/1） |
| `recurrence_rule` | TEXT | 重复规则（RRULE，不带 `RRULE:` 前缀） |
| `latitude` | REAL | 纬度 |
| `longitude` | REAL | 经度 |
| `address` | TEXT | 地址 |
| `category_id` | INTEGER | 所属分类；空表示未分类 |
| `locked` | INTEGER | 是否锁定（0/1） |
| `checklist` | INTEGER | 是否清单笔记（0/1） |
| `pinned` | INTEGER | 是否置顶（0/1），鸿蒙版新增 |
| `dirty` | INTEGER | 本地有尚未同步的修改（0/1），为端云同步预留 |

索引：`idx_notes_last_modification`（按修改时间排序）、`idx_notes_trashed`（回收站与归档过滤）。

## attachments

一条附件。文件平铺在沙箱的 `attachments` 目录里，本表只记文件名。

| 列 | 类型 | 说明 |
|---|---|---|
| `attachment_id` | INTEGER | 主键，创建时刻的 13 位毫秒时间戳 |
| `note_id` | INTEGER | 所属笔记的 `creation` |
| `uri` | TEXT | 附件目录内的文件名，不存绝对路径 |
| `name` | TEXT | 附件的显示名（导入时保留原文件名） |
| `size` | INTEGER | 文件大小，字节 |
| `length` | INTEGER | 录音与视频的时长，毫秒 |
| `mime_type` | TEXT | 附件类别，与安卓版一致（图片、视频、录音、涂鸦、文件） |

索引：`idx_attachments_note`（按笔记查附件）。

## categories

分类。颜色统一存带符号的十进制 ARGB 整数字符串；导入旧版备份时把 `#RRGGBB` 转成这种形式。

| 列 | 类型 | 说明 |
|---|---|---|
| `category_id` | INTEGER | 主键，创建时刻的 13 位毫秒时间戳 |
| `name` | TEXT | 名称 |
| `description` | TEXT | 描述 |
| `color` | TEXT | 带符号十进制 ARGB，如 `-16777216` |

## widget_config

桌面卡片的配置，每个卡片实例一行。安卓版把原始 SQL 片段存在首选项里、开关不持久化，这里改成结构化配置。

| 列 | 类型 | 说明 |
|---|---|---|
| `widget_id` | TEXT | 主键，系统给的卡片实例标识 |
| `config` | TEXT | 配置的 JSON：分类、搜索词、排序、开关 |
| `enabled` | INTEGER | 卡片是否启用（0/1） |

## tags

标签注册表（版本 2 新增）：标签文本是主键，本身即去重。标签被应用到任意笔记（含锁定笔记）时写入本表；即使没有任何笔记再引用也保留，直到“清空所有数据”。标签目录的显示顺序按插入顺序（`rowid`），计数来自当前未锁定笔记。

| 列 | 类型 | 说明 |
|---|---|---|
| `text` | TEXT | 主键，标签文本（含开头的 `#`，如 `#work`） |

## 与安卓版的对应关系

| 安卓 | 鸿蒙 | 说明 |
|---|---|---|
| `notes.creation` | `notes.creation` | 相同 |
| `notes.category_id` | `notes.category_id` | 相同 |
| `attachments.uri` | `attachments.uri` | 安卓存完整 URI，鸿蒙只存文件名 |
| 无 | `notes.pinned` | 鸿蒙版新增，置顶持久化 |
| 无 | `notes.dirty` | 鸿蒙版新增，端云同步用 |
| 首选项里的 `widget_<id>` 原始 SQL | `widget_config` 表 | 鸿蒙版改成结构化配置 |

## 升级策略

- 版本 1：首次建库，四张表与三条索引（`CREATE TABLE IF NOT EXISTS` / `CREATE INDEX IF NOT EXISTS`，可重复执行）。
- 版本 2：新增 `tags` 表（`CREATE TABLE IF NOT EXISTS tags (text TEXT PRIMARY KEY NOT NULL)`）；老库升级后由标签目录的首次打开惰性回填（从现有未锁定笔记派生并注册）。
- 之后每加一版：在 `UPGRADE_STEPS` 里追加一步，语句只允许 `ALTER TABLE ... ADD COLUMN`、新增表的 `CREATE TABLE IF NOT EXISTS` 与为新增列建索引，不允许删表、改名、删列。已有数据在升级时保持不变。
- 升级在 `initializeDatabase` 里执行：先建表（幂等），再执行 `upgradeStatements(已安装版本)`，最后把 `version` 写成 `DATABASE_VERSION`。
