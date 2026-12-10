import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  ATTACHMENTS_TABLE,
  CATEGORIES_TABLE,
  CREATE_STATEMENTS,
  DATABASE_VERSION,
  NOTES_TABLE,
  TABLES,
  TAGS_TABLE,
  UPGRADE_STEPS,
  UpgradeStep,
  WIDGET_CONFIG_TABLE,
  collectUpgradeStatements,
  columnsOf,
  isAdditiveOnly,
  upgradeStatements,
} from '../../main/ets/store/Schema';

/**
 * 建表语句与升级策略。升级只允许“新增列”，这里用合成的升级步骤验证机制本身；
 * 真正在数据库上执行语句由设备端用例覆盖（relationalStore 无法在主机单测里加载）。
 */
export default function schemaTest() {
  describe('SchemaTest', () => {
    it('definesTheFiveTables', 0, () => {
      eq(TABLES.length, 5, '五张表');
      eq(TABLES[0].name, NOTES_TABLE, '笔记表');
      eq(TABLES[1].name, ATTACHMENTS_TABLE, '附件表');
      eq(TABLES[2].name, CATEGORIES_TABLE, '分类表');
      eq(TABLES[3].name, WIDGET_CONFIG_TABLE, '卡片配置表');
      eq(TABLES[4].name, TAGS_TABLE, '标签注册表');
    });

    it('notesTableHasEveryColumnTheDesignNeeds', 0, () => {
      // 设计 D2：R1 一次定全列，含置顶与同步用的本地脏标记
      const columns = columnsOf(NOTES_TABLE);
      for (const column of ['creation', 'last_modification', 'title', 'content', 'archived', 'trashed',
        'alarm', 'reminder_fired', 'recurrence_rule', 'latitude', 'longitude', 'address', 'category_id',
        'locked', 'checklist', 'pinned', 'dirty']) {
        ok(columns.includes(column), `笔记表含列 ${column}`);
      }
    });

    it('primaryKeysAreGlobalIds', 0, () => {
      // 主键全局唯一、不自增
      const notesSql = TABLES[0].createSql;
      ok(notesSql.includes('creation INTEGER PRIMARY KEY NOT NULL'), '笔记主键是 creation');
      ok(!notesSql.toUpperCase().includes('AUTOINCREMENT'), '笔记主键不自增');
      const attachmentsSql = TABLES[1].createSql;
      ok(attachmentsSql.includes('attachment_id INTEGER PRIMARY KEY NOT NULL'), '附件主键');
      ok(!attachmentsSql.toUpperCase().includes('AUTOINCREMENT'), '附件主键不自增');
      ok(TABLES[2].createSql.includes('category_id INTEGER PRIMARY KEY NOT NULL'), '分类主键');
      ok(TABLES[3].createSql.includes('widget_id TEXT PRIMARY KEY NOT NULL'), '卡片配置按实例标识');
      ok(TABLES[4].createSql.includes('text TEXT PRIMARY KEY NOT NULL'), '标签文本即主键');
    });

    it('createsIndexesForTheCommonQueries', 0, () => {
      const all = CREATE_STATEMENTS.join('\n');
      ok(all.includes('idx_attachments_note'), '附件按笔记查');
      ok(all.includes('idx_notes_last_modification'), '按修改时间排序');
      ok(all.includes('idx_notes_trashed'), '回收站与归档过滤');
      eq(CREATE_STATEMENTS.length, 8, '五条建表加三条建索引');
    });

    it('createsTablesIdempotently', 0, () => {
      for (const statement of CREATE_STATEMENTS) {
        ok(statement.startsWith('CREATE TABLE IF NOT EXISTS') || statement.startsWith('CREATE INDEX IF NOT EXISTS'),
          '建表与建索引都可重复执行');
      }
    });

    it('upgradesFromVersionOneToVersionTwoWithTheTagsTable', 0, () => {
      eq(DATABASE_VERSION, 2, '当前版本是 2');
      eq(UPGRADE_STEPS.length, 1, '只有 1→2 一步');
      eq(UPGRADE_STEPS[0].version, 2, '升级到版本 2');
      const statements = upgradeStatements(1);
      eq(statements.length, 1, '从版本 1 升到 2 只有一句');
      ok(statements[0].includes(`CREATE TABLE IF NOT EXISTS ${TAGS_TABLE}`), '新增标签注册表');
      ok(isAdditiveOnly(statements), '新增表不破坏已有数据');
      eq(upgradeStatements(2).length, 0, '已是最新版本时不执行');
      eq(upgradeStatements(0).length, 1, '全新安装也会幂等补建标签表');
    });

    it('appliesOnlyTheStepsBetweenVersions', 0, () => {
      const steps: UpgradeStep[] = [];
      const first = new UpgradeStep();
      first.version = 2;
      first.statements = ['ALTER TABLE notes ADD COLUMN extra TEXT'];
      const second = new UpgradeStep();
      second.version = 3;
      second.statements = ['ALTER TABLE notes ADD COLUMN extra2 TEXT'];
      steps.push(first, second);
      eq(collectUpgradeStatements(steps, 1, 3).length, 2, '跨两个版本时两句都要执行');
      eq(collectUpgradeStatements(steps, 2, 3).length, 1, '已经升到 2 的只执行第 3 版');
      eq(collectUpgradeStatements(steps, 3, 3).length, 0, '已是最新版本时不执行');
    });

    it('addsExactlyOneColumnInTheSingleColumnUpgrade', 0, () => {
      // 任务要求的“只新增一列”的升级用例
      const step = new UpgradeStep();
      step.version = 2;
      step.statements = ['ALTER TABLE notes ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0'];
      const statements = collectUpgradeStatements([step], 1, 2);
      eq(statements.length, 1, '只有一句语句');
      ok(statements[0].includes('ADD COLUMN pinned'), '新增的是 pinned 列');
      ok(isAdditiveOnly(statements), '只新增列');
    });

    it('acceptsNewTablesAsAdditive', 0, () => {
      ok(isAdditiveOnly(['CREATE TABLE IF NOT EXISTS tags (text TEXT PRIMARY KEY NOT NULL)']),
        '新增表是允许的升级');
      ok(isAdditiveOnly(['create   table if not exists tags (text TEXT)']), '大小写与空白不影响判断');
    });

    it('rejectsDestructiveUpgrades', 0, () => {
      ok(!isAdditiveOnly(['DROP TABLE notes']), '删表不允许');
      ok(!isAdditiveOnly(['ALTER TABLE notes RENAME TO notes_tmp']), '改名不允许');
      ok(!isAdditiveOnly(['ALTER TABLE notes DROP COLUMN title']), '删列不允许');
      ok(isAdditiveOnly(['CREATE INDEX idx_x ON notes(title)']), '为新增列建索引允许');
      ok(isAdditiveOnly(['alter table notes  add column  x TEXT']), '大小写与空白不影响判断');
    });
  });
}
