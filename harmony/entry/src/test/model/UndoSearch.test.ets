import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Note } from 'domain';
import {
  NoteSnapshot,
  UndoEntry,
  UndoKind,
  UndoState,
  archiveMessageResource,
  snapshotOf,
  trashMessageResource,
  uncategorizeMessageResource,
} from '../../main/ets/model/Undo';
import {
  SearchMode,
  SearchState,
  closeSearch,
  hasSearchCriteria,
  matchesTags,
  openSearch,
  shouldSearchOnType,
  toggleTag,
} from '../../main/ets/model/Search';

/** 撤销条的状态机（任务 5.6）与搜索状态（任务 5.8）。 */
export default function undoSearchTest() {
  describe('UndoSearchTest', () => {
    it('keepsOnlyOnePendingUndo', 0, () => {
      // 新的操作先提交上一次的变更
      const state = new UndoState();
      const first = new UndoEntry(UndoKind.Archive, [], 'note_archived');
      const second = new UndoEntry(UndoKind.Trash, [], 'note_trashed');
      ok(state.remember(first) === null, '第一次没有待提交的');
      const previous = state.remember(second);
      ok(previous !== null, '第二次返回上一次的条目');
      ok(state.hasPending(), '还有待撤销的');
      eq(state.pending?.kind, UndoKind.Trash, '留下的是最近一次');
    });

    it('commitsAndClears', 0, () => {
      const state = new UndoState();
      state.remember(new UndoEntry(UndoKind.Archive, [], 'note_archived'));
      const committed = state.commit();
      ok(committed !== null, '提交返回条目');
      ok(!state.hasPending(), '提交后没有待撤销的');
      ok(state.commit() === null, '重复提交返回空');
    });

    it('undoConsumesTheEntry', 0, () => {
      const state = new UndoState();
      state.remember(new UndoEntry(UndoKind.Trash, [], 'note_trashed'));
      ok(state.undo() !== null, '撤销拿到条目');
      ok(!state.hasPending(), '撤销后清空');
    });

    it('snapshotsThePreviousState', 0, () => {
      // 撤销移入回收站时要重新登记提醒，所以快照里要有提醒时间
      const note = new Note();
      note.creation = 42;
      note.archived = true;
      note.trashed = true;
      note.alarm = '1700000900000';
      note.recurrenceRule = 'FREQ=DAILY';
      const snapshot = snapshotOf(note);
      eq(snapshot.noteId, 42, '笔记标识');
      ok(snapshot.archived && snapshot.trashed, '归档与回收站状态');
      eq(snapshot.alarm, '1700000900000', '提醒时间');
      eq(snapshot.recurrenceRule, 'FREQ=DAILY', '重复规则');
      ok(snapshot.categoryId === null, '没有分类');
    });

    it('usesTheAndroidMessages', 0, () => {
      eq(archiveMessageResource(true), 'note_archived', '归档');
      eq(archiveMessageResource(false), 'note_unarchived', '取消归档');
      eq(trashMessageResource(true), 'note_trashed', '移入回收站');
      eq(trashMessageResource(false), 'note_untrashed', '移出回收站');
      eq(uncategorizeMessageResource(), 'notes_category_removed', '移除分类');
    });

    it('opensAndClosesSearch', 0, () => {
      const state = new SearchState();
      ok(!state.active, '默认没有搜索');
      openSearch(state, SearchMode.Text);
      state.query = '购物';
      ok(state.active, '打开搜索');
      closeSearch(state);
      ok(!state.active, '退出搜索');
      eq(state.query, '', '退出时清空关键字');
      eq(state.selectedTags.length, 0, '退出时清空标签');
      eq(state.mode, SearchMode.Text, '退出后回到关键字搜索');
    });

    it('searchesOnTypeOnlyWhenInstant', 0, () => {
      const state = new SearchState();
      openSearch(state, SearchMode.Text);
      state.query = '购物';
      ok(!shouldSearchOnType(state), '默认不即时搜索');
      state.instant = true;
      ok(shouldSearchOnType(state), '开启即时搜索后边输入边搜');
      state.query = '   ';
      ok(!shouldSearchOnType(state), '只有空白时不搜');
    });

    it('knowsWhenThereAreCriteria', 0, () => {
      const state = new SearchState();
      ok(!hasSearchCriteria(state), '没有条件');
      state.query = 'x';
      ok(hasSearchCriteria(state), '有关键字');
      state.mode = SearchMode.Tags;
      ok(!hasSearchCriteria(state), '标签模式下没有选标签就不搜');
      toggleTag(state, '#work');
      ok(hasSearchCriteria(state), '选了标签就搜');
      state.mode = SearchMode.UncompletedChecklists;
      ok(hasSearchCriteria(state), '未完成清单模式总是搜');
    });

    it('togglesTagsInOrder', 0, () => {
      const state = new SearchState();
      openSearch(state, SearchMode.Tags);
      toggleTag(state, '#a');
      toggleTag(state, '#b');
      eq(state.selectedTags.join(','), '#a,#b', '按选中的顺序排列');
      toggleTag(state, '#a');
      eq(state.selectedTags.join(','), '#b', '再点一次取消');
    });

    it('matchesAllTagsLikeAndroid', 0, () => {
      const note = new Note();
      note.title = '购物 #work';
      note.content = '买牛奶 #home';
      ok(matchesTags(note, ['#work']), '标题里的标签');
      ok(matchesTags(note, ['#home']), '正文里的标签');
      ok(matchesTags(note, ['#work', '#home']), '多个标签是“且”');
      ok(!matchesTags(note, ['#work', '#missing']), '缺一个就不匹配');
      ok(!matchesTags(note, ['#wor']), '标签要完整匹配，不能只匹配前缀');
    });
  });
}
