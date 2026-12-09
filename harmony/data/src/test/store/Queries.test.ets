import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  NoteSection,
  SortColumn,
  allAttachmentsQuery,
  attachmentsQuery,
  categoriesQuery,
  escapeLike,
  listNotesQuery,
  noteByIdQuery,
  notesWithLocationQuery,
  scheduledRemindersQuery,
  searchQuery,
  tagQuery,
  uncompletedChecklistQuery,
} from '../../main/ets/store/Queries';

const NOW = 1700000000000;

/**
 * 列表与检索用的 SQL 片段。分区与排序照搬安卓版 `DbHelper`，
 * 每个用例注明对应的安卓方法。
 */
export default function queriesTest() {
  describe('QueriesTest', () => {
    it('listsTheActiveSection', 0, () => {
      // DbHelper.getNotesActive
      const query = listNotesQuery(NoteSection.Notes, SortColumn.Title, 0, false, NOW);
      ok(query.sql.includes('n.archived IS NOT 1 AND n.trashed IS NOT 1'), '不含归档与回收站');
      ok(query.sql.includes('COLLATE NOCASE ASC'), '按标题不区分大小写升序');
      eq(query.args.length, 0, '没有需要绑定的参数');
    });

    it('listsTheArchiveSection', 0, () => {
      // DbHelper.getNotesArchived
      const query = listNotesQuery(NoteSection.Archive, SortColumn.Creation, 0, false, NOW);
      ok(query.sql.includes('n.archived = 1 AND n.trashed IS NOT 1'), '只有归档且不在回收站');
      ok(query.sql.includes('ORDER BY n.creation DESC'), '按创建时间倒序');
    });

    it('listsTheTrashSection', 0, () => {
      // DbHelper.getNotesTrashed
      const query = listNotesQuery(NoteSection.Trash, SortColumn.LastModification, 0, false, NOW);
      ok(query.sql.includes('n.trashed = 1'), '回收站里的全部笔记');
      ok(query.sql.includes('ORDER BY n.last_modification DESC'), '按修改时间倒序');
    });

    it('listsRemindersSortedByAlarm', 0, () => {
      // DbHelper.getNotesWithReminder：提醒分区强制按提醒时间排序
      const query = listNotesQuery(NoteSection.Reminders, SortColumn.Title, 0, false, NOW);
      ok(query.sql.includes('n.alarm IS NOT NULL'), '只看有提醒的');
      ok(query.sql.includes('IFNULL(n.alarm, 0) ASC'), '按提醒时间升序，没有提醒的排最后');
      ok(query.sql.includes('n.archived IS NOT 1 AND n.trashed IS NOT 1'), '不含归档与回收站');
    });

    it('filtersPastRemindersWhenAsked', 0, () => {
      const query = listNotesQuery(NoteSection.Reminders, SortColumn.Reminder, 0, true, NOW);
      ok(query.sql.includes(`n.alarm >= ${NOW}`), '只看还没到的提醒');
    });

    it('listsUncategorizedNotes', 0, () => {
      // DbHelper.getNotesUncategorized
      const query = listNotesQuery(NoteSection.Uncategorized, SortColumn.Title, 0, false, NOW);
      ok(query.sql.includes('(n.category_id IS NULL OR n.category_id = 0)'), '没有分类');
      ok(query.sql.includes('n.trashed IS NOT 1'), '不含回收站');
    });

    it('listsOneCategory', 0, () => {
      // DbHelper.getNotesByCategory
      const query = listNotesQuery(NoteSection.Category, SortColumn.Title, 42, false, NOW);
      ok(query.sql.includes('n.category_id = 42'), '按分类过滤');
      ok(query.sql.includes('n.trashed IS NOT 1'), '不含回收站');
      ok(!query.sql.includes('n.archived IS NOT 1'), '默认不隐藏归档');
      const filtered = listNotesQuery(NoteSection.Category, SortColumn.Title, 42, false, NOW, true);
      ok(filtered.sql.includes('n.archived IS NOT 1'), '打开筛选后隐藏归档');
    });

    it('joinsCategoryColumns', 0, () => {
      const query = listNotesQuery(NoteSection.Notes, SortColumn.Title, 0, false, NOW);
      ok(query.sql.includes('LEFT JOIN categories c'), '分类一次查出');
      ok(query.sql.includes('c.name,c.description,c.color'), '带上分类的名称、描述与颜色');
    });

    it('searchesTitleAndContentButOnlyTheTitleOfLockedNotes', 0, () => {
      // DbHelper.getNotesByPattern
      const query = searchQuery(NoteSection.Notes, '购物', 0, SortColumn.Title);
      ok(query.sql.includes('n.locked IS NOT 1 AND (n.title LIKE ?'), '未锁定的标题与正文都匹配');
      ok(query.sql.includes('n.locked = 1 AND n.title LIKE ?'), '锁定的只匹配标题');
      ok(query.sql.includes("ESCAPE '\\'"), '反斜杠转义');
      eq(query.args.length, 3, '三个匹配参数');
      eq(query.args[0], '%购物%', '参数带上通配符');
    });

    it('escapesLikeWildcards', 0, () => {
      eq(escapeLike('100%'), '100\\%', '百分号');
      eq(escapeLike('a_b'), 'a\\_b', '下划线');
      eq(escapeLike('c:\\x'), 'c:\\\\x', '反斜杠自身');
      eq(escapeLike('普通文字'), '普通文字', '普通文字不变');
    });

    it('findsNotesByTagRespectingTrash', 0, () => {
      // DbHelper.getNotesByTag
      const active = tagQuery('#work', false, SortColumn.Title);
      ok(active.sql.includes('n.trashed IS NOT 1'), '不在回收站');
      eq(active.args[0], '%#work%', '标签参数');
      const trash = tagQuery('#work', true, SortColumn.Title);
      ok(trash.sql.includes('n.trashed IS 1'), '在回收站里时只看回收站');
    });

    it('findsUncompletedChecklists', 0, () => {
      // DbHelper.getNotesByUncompleteChecklist
      const query = uncompletedChecklistQuery(false, SortColumn.Title);
      ok(query.sql.includes('n.checklist = 1'), '只查清单笔记');
      ok(query.sql.includes("n.content LIKE '%[ ] %'"), '含未勾选的清单项');
      ok(query.sql.includes('n.trashed IS NOT 1'), '不含回收站');
    });

    it('findsNotesWithLocation', 0, () => {
      // DbHelper.getNotesWithLocation
      const query = notesWithLocationQuery(SortColumn.Title);
      ok(query.sql.includes('n.longitude IS NOT NULL AND n.longitude != 0'), '经度有值且不为 0');
    });

    it('findsNotesThatNeedReminders', 0, () => {
      const query = scheduledRemindersQuery();
      ok(query.sql.includes('n.alarm IS NOT NULL'), '有提醒');
      ok(query.sql.includes('n.archived IS NOT 1'), '不含归档');
      ok(query.sql.includes('n.trashed IS NOT 1'), '不含回收站');
    });

    it('queriesAttachments', 0, () => {
      const one = attachmentsQuery(7);
      ok(one.sql.includes('WHERE note_id = ?'), '按笔记过滤');
      eq(one.args[0], '7', '绑定的笔记标识');
      ok(one.sql.includes('ORDER BY attachment_id ASC'), '按标识排序');
      const all = allAttachmentsQuery();
      ok(!all.sql.includes('WHERE'), '统计时取全部附件');
      eq(all.args.length, 0, '没有参数');
    });

    it('queriesCategoriesWithNoteCounts', 0, () => {
      const query = categoriesQuery();
      ok(query.sql.includes('COUNT(*)'), '带上笔记数量');
      ok(query.sql.includes('n.trashed IS NOT 1'), '不含回收站里的笔记');
      ok(query.sql.includes('ORDER BY'), '按名称排序');
    });

    it('queriesOneNoteById', 0, () => {
      const query = noteByIdQuery(1700000000000);
      ok(query.sql.includes('WHERE n.creation = ?'), '按主键');
      eq(query.args[0], '1700000000000', '绑定的主键');
    });
  });
}
