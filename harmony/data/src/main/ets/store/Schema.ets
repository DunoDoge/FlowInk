/**
 * 数据库的表结构与升级脚本。
 *
 * 只在这里写 SQL 文本，不碰数据库本身，因此可以在主机上单测；真正的建库由
 * `NoteStore.ets` 用 relationalStore 执行这里的语句。
 *
 * 约定（见设计 D2）：主键全局唯一、不自增，后续版本只允许新增列。
 * R1 一次定全列，把 R2、R3 需要的位置也留出来，避免之后再改表。
 */

/** 数据库文件名。 */
export const DATABASE_NAME: string = 'flowink.db';
/** 当前的表结构版本。每次新增列都加一，并在 UPGRADE_STEPS 里补一步。 */
export const DATABASE_VERSION: number = 1;

/** 一张表的定义。列名按建表顺序排列，表结构说明与它对得上。 */
export class TableSpec {
  name: string = '';
  /** 建表语句。 */
  createSql: string = '';
  /** 列名，与建表语句里的顺序一致。 */
  columns: string[] = [];
}

export const NOTES_TABLE: string = 'notes';
export const ATTACHMENTS_TABLE: string = 'attachments';
export const CATEGORIES_TABLE: string = 'categories';
export const WIDGET_CONFIG_TABLE: string = 'widget_config';

const NOTES_COLUMNS: string[] = [
  'creation', 'last_modification', 'title', 'content', 'archived', 'trashed', 'alarm', 'reminder_fired',
  'recurrence_rule', 'latitude', 'longitude', 'address', 'category_id', 'locked', 'checklist', 'pinned',
  'dirty',
];

const ATTACHMENTS_COLUMNS: string[] = ['attachment_id', 'note_id', 'uri', 'name', 'size', 'length', 'mime_type'];

const CATEGORIES_COLUMNS: string[] = ['category_id', 'name', 'description', 'color'];

const WIDGET_CONFIG_COLUMNS: string[] = ['widget_id', 'config', 'enabled'];

function notesSpec(): TableSpec {
  const spec = new TableSpec();
  spec.name = NOTES_TABLE;
  spec.columns = NOTES_COLUMNS;
  spec.createSql = `CREATE TABLE IF NOT EXISTS ${NOTES_TABLE} (
    creation INTEGER PRIMARY KEY NOT NULL,
    last_modification INTEGER NOT NULL DEFAULT 0,
    title TEXT NOT NULL DEFAULT '',
    content TEXT NOT NULL DEFAULT '',
    archived INTEGER NOT NULL DEFAULT 0,
    trashed INTEGER NOT NULL DEFAULT 0,
    alarm TEXT,
    reminder_fired INTEGER NOT NULL DEFAULT 0,
    recurrence_rule TEXT,
    latitude REAL,
    longitude REAL,
    address TEXT,
    category_id INTEGER,
    locked INTEGER NOT NULL DEFAULT 0,
    checklist INTEGER NOT NULL DEFAULT 0,
    pinned INTEGER NOT NULL DEFAULT 0,
    dirty INTEGER NOT NULL DEFAULT 0
  )`;
  return spec;
}

function attachmentsSpec(): TableSpec {
  const spec = new TableSpec();
  spec.name = ATTACHMENTS_TABLE;
  spec.columns = ATTACHMENTS_COLUMNS;
  spec.createSql = `CREATE TABLE IF NOT EXISTS ${ATTACHMENTS_TABLE} (
    attachment_id INTEGER PRIMARY KEY NOT NULL,
    note_id INTEGER NOT NULL,
    uri TEXT NOT NULL DEFAULT '',
    name TEXT,
    size INTEGER NOT NULL DEFAULT 0,
    length INTEGER NOT NULL DEFAULT 0,
    mime_type TEXT NOT NULL DEFAULT ''
  )`;
  return spec;
}

function categoriesSpec(): TableSpec {
  const spec = new TableSpec();
  spec.name = CATEGORIES_TABLE;
  spec.columns = CATEGORIES_COLUMNS;
  spec.createSql = `CREATE TABLE IF NOT EXISTS ${CATEGORIES_TABLE} (
    category_id INTEGER PRIMARY KEY NOT NULL,
    name TEXT NOT NULL DEFAULT '',
    description TEXT NOT NULL DEFAULT '',
    color TEXT NOT NULL DEFAULT ''
  )`;
  return spec;
}

function widgetConfigSpec(): TableSpec {
  const spec = new TableSpec();
  spec.name = WIDGET_CONFIG_TABLE;
  spec.columns = WIDGET_CONFIG_COLUMNS;
  spec.createSql = `CREATE TABLE IF NOT EXISTS ${WIDGET_CONFIG_TABLE} (
    widget_id TEXT PRIMARY KEY NOT NULL,
    config TEXT NOT NULL DEFAULT '{}',
    enabled INTEGER NOT NULL DEFAULT 0
  )`;
  return spec;
}

/** 四张表的定义，顺序即建表顺序。 */
export const TABLES: TableSpec[] = [notesSpec(), attachmentsSpec(), categoriesSpec(), widgetConfigSpec()];

/** 建表与建索引的语句，按顺序执行。 */
export const CREATE_STATEMENTS: string[] = [
  TABLES[0].createSql,
  TABLES[1].createSql,
  TABLES[2].createSql,
  TABLES[3].createSql,
  `CREATE INDEX IF NOT EXISTS idx_attachments_note ON ${ATTACHMENTS_TABLE}(note_id)`,
  `CREATE INDEX IF NOT EXISTS idx_notes_last_modification ON ${NOTES_TABLE}(last_modification)`,
  `CREATE INDEX IF NOT EXISTS idx_notes_trashed ON ${NOTES_TABLE}(trashed, archived)`,
];

/** 一次表结构升级。 */
export class UpgradeStep {
  /** 升到哪个版本。 */
  version: number = 0;
  statements: string[] = [];
}

/**
 * 从版本 1 起的升级步骤。版本 1 是首次建库，不需要升级语句；
 * 之后每加一版都在这里追加一项，且只允许 ALTER TABLE ... ADD COLUMN。
 */
export const UPGRADE_STEPS: UpgradeStep[] = [];

/** 某张表的列名；表不存在时返回空数组。 */
export function columnsOf(table: string): string[] {
  const spec = TABLES.find((candidate) => candidate.name === table);
  return spec === undefined ? [] : spec.columns;
}

/**
 * 从 fromVersion 升到 toVersion 需要执行的语句。
 * 已经是最新版本时返回空数组；跨多个版本时按顺序拼接。
 */
export function collectUpgradeStatements(steps: UpgradeStep[], fromVersion: number, toVersion: number): string[] {
  const statements: string[] = [];
  for (const step of steps) {
    if (step.version > fromVersion && step.version <= toVersion) {
      for (const statement of step.statements) {
        statements.push(statement);
      }
    }
  }
  return statements;
}

/** 从当前已安装版本升级到最新版本要执行的语句。 */
export function upgradeStatements(fromVersion: number): string[] {
  return collectUpgradeStatements(UPGRADE_STEPS, fromVersion, DATABASE_VERSION);
}

/**
 * 一组升级语句是否只做“新增列”。后续版本的表结构变更都要通过这个检查：
 * 允许 ALTER TABLE ... ADD COLUMN，以及为新增列建索引，其他改动一律不允许。
 */
export function isAdditiveOnly(statements: string[]): boolean {
  for (const statement of statements) {
    const normalized = statement.trim().replace(/\s+/g, ' ').toUpperCase();
    const addsColumn = normalized.startsWith('ALTER TABLE ') && normalized.includes(' ADD COLUMN ');
    const createsIndex = normalized.startsWith('CREATE INDEX ');
    if (!addsColumn && !createsIndex) {
      return false;
    }
  }
  return true;
}
