import { describe, it } from '@ohos/hypium';
import { eq, eqList, nonNull, ok } from '../TestSupport';
import { Attachment } from '../../main/ets/note/Attachment';
import { Category } from '../../main/ets/note/Category';
import { Note } from '../../main/ets/note/Note';
import {
  SaveBaselines,
  SaveDecision,
  isLockedAndUnverified,
  mergePreservingExternalChanges,
  needsLastModificationUpdate,
  noteToPersist,
  planDiscard,
  planSave,
  syncEditorText,
} from '../../main/ets/note/SaveRules';

const NOW = 1700000000000;
const categoryA = new Category(1, 'A', 'a', '#111111');
const categoryB = new Category(2, 'B', 'b', '#222222');
const originalCategory = new Category(1, 'Original', 'original', '#111111');
const externalCategory = new Category(2, 'External', 'external', '#222222');
const editorCategory = new Category(3, 'Editor', 'editor', '#333333');

/**
 * 保存笔记的规则。等价于安卓版的 NoteMergerTest、DetailFragmentBaselineTest、
 * DetailFragmentLockedSaveTest、DetailFragmentDiscardTest，以及 spec `note-editing`
 * 里关于保存、丢弃与外部变更的场景。
 */
export default function saveRulesTest() {
  describe('SaveRulesTest', () => {
    // ---- NoteMergerTest ----

    it('unchangedEditorMetadataTakesCurrentDatabaseValues', 0, () => {
      const original = note('original title', 'original content');
      const editor = original.copy();
      const current = note('database title', 'database content');
      current.category = externalCategory;
      current.archived = true;
      current.trashed = true;
      current.alarm = '2000';
      current.reminderFired = true;
      current.recurrenceRule = 'FREQ=WEEKLY';
      current.locked = true;

      const merged = mergePreservingExternalChanges(editor, original, current);

      eq(merged.title, 'original title', '标题以编辑页为准');
      eq(merged.content, 'original content', '正文以编辑页为准');
      ok(merged.category === externalCategory, '分类取数据库里的值');
      ok(merged.archived && merged.trashed && merged.locked, '归档、回收站、锁定取数据库里的值');
      eq(merged.alarm, '2000', '提醒时间取数据库里的值');
      ok(merged.reminderFired, '提醒是否已触发取数据库里的值');
      eq(merged.recurrenceRule, 'FREQ=WEEKLY', '重复规则取数据库里的值');
    });

    it('changedEditorMetadataWinsOverCurrentDatabaseValues', 0, () => {
      const original = note('original title', 'original content');
      const editor = original.copy();
      editor.category = editorCategory;
      editor.archived = true;
      editor.trashed = true;
      editor.alarm = '3000';
      editor.reminderFired = true;
      editor.recurrenceRule = 'FREQ=MONTHLY';
      editor.locked = true;
      const current = note('database title', 'database content');
      current.category = externalCategory;

      const merged = mergePreservingExternalChanges(editor, original, current);

      ok(merged.category === editorCategory, '编辑页改过的分类以编辑页为准');
      ok(merged.archived && merged.trashed && merged.locked, '归档、回收站、锁定以编辑页为准');
      eq(merged.alarm, '3000', '提醒时间以编辑页为准');
      ok(merged.reminderFired, '提醒是否已触发以编辑页为准');
      eq(merged.recurrenceRule, 'FREQ=MONTHLY', '重复规则以编辑页为准');
    });

    it('editorChangeOnlyWinsForFieldsItActuallyChanged', 0, () => {
      const original = note('original title', 'original content');
      const editor = original.copy();
      editor.category = editorCategory;
      const current = note('database title', 'database content');
      current.category = externalCategory;
      current.archived = true;

      const merged = mergePreservingExternalChanges(editor, original, current);

      ok(merged.category === editorCategory, '编辑页改过的分类以编辑页为准');
      ok(merged.archived, '没改过的归档状态取数据库里的值');
    });

    it('discardKeepsCurrentMetadataAndOriginalContent', 0, () => {
      const original = note('original title', 'original content');
      original.category = originalCategory;
      const current = note('database title', 'database content');
      current.category = externalCategory;
      current.archived = true;
      current.alarm = '2000';

      const merged = mergePreservingExternalChanges(original, original, current);

      eq(merged.title, 'original title', '放弃更改后标题回到原样');
      eq(merged.content, 'original content', '放弃更改后正文回到原样');
      ok(merged.category === externalCategory, '分类保留外部改动');
      ok(merged.archived, '归档状态保留外部改动');
      eq(merged.alarm, '2000', '提醒时间保留外部改动');
    });

    it('mergeReturnsCopyWithoutMutatingEditor', 0, () => {
      const original = note('original title', 'original content');
      const editor = original.copy();
      const current = note('database title', 'database content');
      current.category = externalCategory;

      const merged = mergePreservingExternalChanges(editor, original, current);

      ok(merged !== editor, '返回的是副本');
      ok(editor.category === null, '编辑笔记不被改动');
      ok(merged.category === externalCategory, '副本带上了数据库里的分类');
    });

    it('missingCurrentNoteKeepsEditorValues', 0, () => {
      const original = note('original title', 'original content');
      const editor = original.copy();
      editor.title = 'edited title';
      editor.category = editorCategory;

      const merged = mergePreservingExternalChanges(editor, original, null);

      eq(merged.title, 'edited title', '标题保持编辑页的值');
      ok(merged.category === editorCategory, '分类保持编辑页的值');
      ok(!merged.archived, '归档状态保持编辑页的值');
    });

    // ---- DetailFragmentBaselineTest ----

    it('metadataOnlyComparisonUsesCopyAndKeepsPersistedBaseline', 0, () => {
      const persisted = note('title', 'content', categoryA);
      const editor = persisted.copy();
      editor.category = categoryB;
      editor.archived = true;
      editor.trashed = true;
      editor.locked = true;

      ok(!needsLastModificationUpdate(persisted, editor), '只改了分类、归档、回收站、锁定时不更新修改时间');
      ok(persisted.category === categoryA, '基线的分类没被改动');
      ok(!persisted.archived && !persisted.trashed && !persisted.locked, '基线的归档、回收站、锁定没被改动');
    });

    it('contentChangeStillUpdatesLastModificationWithoutTouchingBaseline', 0, () => {
      const persisted = note('title', 'content', categoryA);
      const editor = persisted.copy();
      editor.title = 'edited';
      editor.category = categoryB;

      ok(needsLastModificationUpdate(persisted, editor), '内容变了就更新修改时间');
      eq(persisted.title, 'title', '基线的标题没被改动');
      ok(persisted.category === categoryA, '基线的分类没被改动');
    });

    it('successfulSaveAdvancesOriginalAndPersistedBaselines', 0, () => {
      const persisted = note('title', 'content', categoryA);
      const baselines = new SaveBaselines(persisted);
      const editor = note('edited', 'content', categoryB);
      editor.archived = true;

      const saved = nonNull(noteToPersist(editor, baselines, persisted, true, NOW), '保存结果');
      baselines.advanceTo(saved);

      ok(baselines.original !== saved && baselines.persisted !== saved, '两份基线各自是保存结果的副本');
      ok(baselines.original.sameAs(saved), '原始笔记推进到保存结果');
      ok(baselines.persisted.sameAs(saved), '持久化基线推进到保存结果');
      eq(baselines.original.title, 'edited', '原始笔记的标题');
      eq(baselines.persisted.title, 'edited', '持久化基线的标题');
    });

    it('successfulSaveLeavesEditorInputStateAlone', 0, () => {
      const persisted = note('title', 'content', categoryA);
      const baselines = new SaveBaselines(persisted);
      const editor = persisted.copy();
      editor.locked = true;
      editor.passwordChecked = true;
      const saved = note('title', 'content', categoryA);
      saved.locked = true;

      baselines.advanceTo(saved);

      ok(editor.passwordChecked, '编辑笔记的“已验证密码”状态保持不变');
      eq(editor.title, 'title', '编辑笔记的标题保持不变');
    });

    it('abortedSaveLeavesBaselinesUntouched', 0, () => {
      const persisted = note('title', 'content', categoryA);
      const baselines = new SaveBaselines(persisted);
      const editor = persisted.copy();
      editor.title = 'edited';

      baselines.advanceTo(null);

      ok(baselines.original.sameAs(persisted), '原始笔记保持不变');
      ok(baselines.persisted.sameAs(persisted), '持久化基线保持不变');
      eq(editor.title, 'edited', '编辑笔记保持不变');
    });

    // ---- DetailFragmentLockedSaveTest ----

    it('lockedUnverifiedSaveKeepsRealEditorTextWhenViewsAreEmpty', 0, () => {
      // 安卓版 lockedUnverifiedSaveKeepsRealNoteTmpWhenViewsAreEmpty 与 saveAndExit 的前半段
      const persisted = lockedNote(true, false);
      const editor = persisted.copy();

      syncEditorText(editor, '', '');
      const plan = planSave(editor, persisted, true, false);

      eq(editor.title, 'title', '输入框里的空内容不覆盖加密的真实标题');
      eq(editor.content, 'content', '输入框里的空内容不覆盖加密的真实正文');
      eq(plan.decision, SaveDecision.LockedUnverified, '锁定且未验证密码时不保存');
    });

    it('verifiedLockedSaveStillWorks', 0, () => {
      const persisted = lockedNote(true, true);
      const editor = persisted.copy();

      syncEditorText(editor, 'edited title', 'edited content');
      const plan = planSave(editor, persisted, false, false);

      eq(editor.title, 'edited title', '验证过密码后输入框的内容写回编辑笔记');
      eq(editor.content, 'edited content', '正文同样写回');
      eq(plan.decision, SaveDecision.Save, '验证过密码的锁定笔记照常保存');
    });

    it('unlockedSaveCopiesViewsAndSaves', 0, () => {
      const persisted = lockedNote(false, false);
      const editor = persisted.copy();

      syncEditorText(editor, 'edited title', 'edited content');
      const plan = planSave(editor, persisted, false, false);

      eq(editor.title, 'edited title', '输入框的内容写回编辑笔记');
      eq(plan.decision, SaveDecision.Save, '有改动就保存');
    });

    it('saveNotNeededBlocksLockedUnverifiedNote', 0, () => {
      const persisted = lockedNote(true, false);
      const editor = persisted.copy();
      editor.title = 'edited';
      eq(planSave(editor, persisted, false, false).decision, SaveDecision.LockedUnverified, '锁定且未验证密码时不保存');
    });

    it('saveNotNeededAllowsUnlockedNote', 0, () => {
      const persisted = lockedNote(false, false);
      const editor = persisted.copy();
      editor.title = 'edited';
      eq(planSave(editor, persisted, false, false).decision, SaveDecision.Save, '未锁定的笔记照常保存');
    });

    it('saveNotNeededAllowsVerifiedLockedNote', 0, () => {
      const persisted = lockedNote(true, true);
      const editor = persisted.copy();
      editor.title = 'edited';
      eq(planSave(editor, persisted, false, false).decision, SaveDecision.Save, '验证过密码的锁定笔记照常保存');
    });

    it('lockedUnverifiedPredicateIsFalseWithoutNote', 0, () => {
      ok(!isLockedAndUnverified(null), '没有编辑笔记时不算“锁定且未验证”');
      ok(!isLockedAndUnverified(lockedNote(false, false)), '未锁定的笔记不算');
      ok(isLockedAndUnverified(lockedNote(true, false)), '锁定且未验证密码');
      ok(!isLockedAndUnverified(lockedNote(true, true)), '锁定但已验证密码');
    });

    // ---- DetailFragmentDiscardTest ----

    it('discardDeletesOnlyAttachmentsMissingFromSavedBaselineByStableId', 0, () => {
      const original = note('title', 'content');
      original.addAttachment(attachment(1, '/storage/saved.jpg'));
      const baseline = original.copy();
      const editor = original.copy();
      editor.title = 'edited';
      editor.addAttachment(attachment(2, '/storage/new.jpg'));

      const plan = planDiscard(original, baseline, editor);

      eqList(plan.attachmentsToDelete.map((item) => item.uriPath), ['/storage/new.jpg'], '只删除进入编辑页之后新增的附件');
      ok(plan.noteToRestore !== null, '已保存过的笔记要写回原样');
    });

    it('discardWithOnlySavedAttachmentsDoesNotDeleteAnything', 0, () => {
      const original = note('title', 'content');
      original.addAttachment(attachment(1, '/storage/saved.jpg'));
      const baseline = original.copy();
      const editor = original.copy();
      editor.title = 'edited';

      const plan = planDiscard(original, baseline, editor);

      eq(plan.attachmentsToDelete.length, 0, '没有新增附件就没有要删除的');
    });

    it('discardPreservesAttachmentKnownOnlyToRefreshedBaseline', 0, () => {
      // spec `note-editing`“丢弃并保留已保存附件”：打开编辑页之后别的流程保存过的附件也要保留
      const persisted = note('title', 'content');
      const original = persisted.copy();
      const baseline = persisted.copy();
      baseline.addAttachment(attachment(1, '/storage/saved.jpg'));
      const editor = persisted.copy();
      editor.title = 'edited';
      editor.addAttachment(attachment(1, '/storage/saved.jpg'));
      editor.addAttachment(attachment(2, '/storage/new.jpg'));

      const plan = planDiscard(original, baseline, editor);

      eqList(plan.attachmentsToDelete.map((item) => item.uriPath), ['/storage/new.jpg'], '已保存的附件不删除');
    });

    it('discardOfNewNoteRestoresNothing', 0, () => {
      const original = new Note();
      original.addAttachment(attachment(1, 'saved.jpg'));
      const editor = original.copy();
      editor.addAttachment(attachment(2, 'new.jpg'));

      const plan = planDiscard(original, original.copy(), editor);

      eqList(plan.attachmentsToDelete.map((item) => item.uriPath), ['new.jpg'], '新增的附件仍然删除');
      ok(plan.noteToRestore === null, '新笔记没有可写回的内容');
    });

    it('deletedNoteDiscardSkipsSave', 0, () => {
      // 安卓版 deletedNoteDiscardDoesNotRefreshAndExitsThroughAbortCallback：
      // 写回原始内容时笔记已被删除，保存被跳过
      const original = note('title', 'content');
      const toRestore = nonNull(planDiscard(original, original.copy(), original.copy()).noteToRestore, '要写回的笔记');

      ok(noteToPersist(toRestore, new SaveBaselines(original), null, false, NOW) === null, '笔记已删除时不重新创建');
    });

    // ---- spec `note-editing` ----

    it('emptyNoteIsNotSavedWhenLeaving', 0, () => {
      // spec“空白笔记直接返回”
      const empty = new Note();
      eq(planSave(empty, new Note(), true, false).decision, SaveDecision.Empty, '离开编辑页时空笔记不保存');
      eq(planSave(empty, new Note(), false, false).decision, SaveDecision.Unchanged, '没有离开编辑页时空笔记只是无需保存');
      const withAttachment = new Note();
      withAttachment.addAttachment(attachment(1, 'a.jpg'));
      eq(planSave(withAttachment, new Note(), true, false).decision, SaveDecision.Save, '只有附件的笔记不算空笔记');
    });

    it('emptyChecklistModeIsInitialStateNotContent', 0, () => {
      // 安卓无对应用例；清单入口的初始状态取自 Fab.java（note.setChecklist(true)），
      // 空笔记不保存取自 DetailFragment 的保存流程。
      // 停在空白清单里不能因为 checklist 变化而写出空白笔记。
      const checklist = new Note();
      checklist.checklist = true;
      const baseline = checklist.copy();
      eq(planSave(checklist, baseline, false, false).decision, SaveDecision.Unchanged,
        '清单模式本身不算改动，自动保存不创建空白笔记');
      eq(planSave(checklist, baseline, true, false).decision, SaveDecision.Empty,
        '离开空白清单时不保存');
    });

    it('unchangedNoteIsNotSaved', 0, () => {
      // spec“原样返回”
      const persisted = note('title', 'content');
      eq(planSave(persisted.copy(), persisted, true, false).decision, SaveDecision.Unchanged, '没有任何变化时不保存');
    });

    it('metadataOnlyChangeKeepsLastModification', 0, () => {
      // spec“仅切换归档状态”
      const persisted = note('title', 'content');
      const editor = persisted.copy();
      editor.archived = true;
      const plan = planSave(editor, persisted, true, false);

      eq(plan.decision, SaveDecision.Save, '状态变化要保存');
      ok(!plan.updateLastModification, '但不更新修改时间');
      const saved = nonNull(noteToPersist(editor, new SaveBaselines(persisted), persisted, plan.updateLastModification, NOW), '保存结果');
      eq(saved.lastModification, persisted.lastModification, '修改时间与归档前相同');
      ok(saved.archived, '归档状态已写入');
    });

    it('contentChangeUpdatesLastModification', 0, () => {
      const persisted = note('title', 'content');
      const editor = persisted.copy();
      editor.content = 'changed';
      const plan = planSave(editor, persisted, true, false);
      ok(plan.updateLastModification, '内容变化要更新修改时间');
      const saved = nonNull(noteToPersist(editor, new SaveBaselines(persisted), persisted, plan.updateLastModification, NOW), '保存结果');
      eq(saved.lastModification, NOW, '修改时间是保存的时刻');
    });

    it('attachmentChangeUpdatesLastModification', 0, () => {
      const persisted = note('title', 'content');
      const editor = persisted.copy();
      editor.addAttachment(attachment(1, 'a.jpg'));
      ok(needsLastModificationUpdate(persisted, editor), '附件变化算内容变化');
    });

    it('externalReminderChangeIsPreserved', 0, () => {
      // spec“编辑中提醒被推迟”
      const original = note('title', 'content');
      original.alarm = String(NOW + 60 * 60 * 1000);
      original.lastModification = NOW - 10000;
      const baselines = new SaveBaselines(original);
      const editor = original.copy();
      editor.content = 'edited';
      const current = original.copy();
      const snoozed = NOW + 70 * 60 * 1000;
      current.alarm = String(snoozed);

      const saved = nonNull(noteToPersist(editor, baselines, current, true, NOW), '保存结果');

      eq(saved.content, 'edited', '用户的修改被保存');
      eq(saved.alarm, String(snoozed), '新的提醒时间被保留，不被编辑页中的旧值覆盖');
    });

    it('reminderChangedInEditorWins', 0, () => {
      const original = note('title', 'content');
      original.alarm = String(NOW + 60 * 60 * 1000);
      const baselines = new SaveBaselines(original);
      const editor = original.copy();
      const picked = NOW + 120 * 60 * 1000;
      editor.alarm = String(picked);
      const current = original.copy();
      current.alarm = String(NOW + 70 * 60 * 1000);

      const saved = nonNull(noteToPersist(editor, baselines, current, true, NOW), '保存结果');

      eq(saved.alarm, String(picked), '用户在编辑页改过的提醒时间以用户为准');
    });

    it('deletedNoteIsNotResurrected', 0, () => {
      // spec“编辑中笔记被删除”
      const original = note('title', 'content');
      const editor = original.copy();
      editor.content = 'edited';

      ok(noteToPersist(editor, new SaveBaselines(original), null, true, NOW) === null, '笔记已被删除时保存被跳过');
    });

    it('identifierStaysStableAcrossSaves', 0, () => {
      // spec“标识稳定”
      const baselines = new SaveBaselines(new Note());
      const editor = new Note();
      editor.title = 'first';
      const created = nonNull(noteToPersist(editor, baselines, null, true, NOW), '创建结果');
      eq(created.creation, NOW, '标识是创建时刻');
      eq(created.lastModification, NOW, '创建时修改时间等于创建时间');

      baselines.advanceTo(created);
      const edited = created.copy();
      edited.content = 'more';
      const saved = nonNull(noteToPersist(edited, baselines, created, true, NOW + 5000), '保存结果');
      eq(saved.creation, NOW, '再次保存时标识不变');
      eq(saved.lastModification, NOW + 5000, '修改时间是这次保存的时刻');
    });

    it('futureReminderResetsFiredFlag', 0, () => {
      const original = note('title', 'content');
      original.alarm = String(NOW - 1000);
      original.reminderFired = true;
      const baselines = new SaveBaselines(original);
      const current = original.copy();
      const editor = original.copy();
      const future = NOW + 1000;
      editor.alarm = String(future);

      const saved = nonNull(noteToPersist(editor, baselines, current, true, NOW), '保存结果');

      eq(saved.alarm, String(future), '提醒时间');
      ok(!saved.reminderFired, '提醒时间改到将来后“已触发”清零');
    });

    it('pastReminderKeepsFiredFlag', 0, () => {
      const original = note('title', 'content');
      original.alarm = String(NOW - 1000);
      original.reminderFired = true;
      const current = original.copy();
      const editor = original.copy();
      editor.content = 'edited';

      const saved = nonNull(noteToPersist(editor, new SaveBaselines(original), current, true, NOW), '保存结果');

      ok(saved.reminderFired, '提醒时间仍在过去时“已触发”保持不变');
    });

    it('autoLocationOnNewNoteDoesNotTriggerSave', 0, () => {
      const editor = new Note();
      editor.latitude = 1.5;
      editor.longitude = 2.5;
      eq(planSave(editor, new Note(), false, true).decision, SaveDecision.Unchanged, '开启自动定位时位置不算用户修改');
      eq(planSave(editor, new Note(), false, false).decision, SaveDecision.Save, '没开启时位置变化要保存');
    });

    it('persistedNoteCarriesSavedAttachmentsForTheDiff', 0, () => {
      const original = note('title', 'content');
      original.addAttachment(attachment(1, 'kept.jpg'));
      original.addAttachment(attachment(2, 'removed.jpg'));
      const baselines = new SaveBaselines(original);
      const current = original.copy();
      const editor = original.copy();
      editor.attachments = [attachment(1, 'kept.jpg'), attachment(3, 'added.jpg')];

      const saved = nonNull(noteToPersist(editor, baselines, current, true, NOW), '保存结果');

      eqList(saved.attachments.map((item) => item.uriPath), ['kept.jpg', 'added.jpg'], '当前附件');
      eqList(saved.attachmentsOld.map((item) => item.uriPath), ['kept.jpg', 'removed.jpg'], '已保存的附件随结果带回');
      eq(editor.attachmentsOld.length, 0, '编辑笔记不被改动');
    });

    it('restoresAllAttachmentsWhenEverythingWasDeletedThenDiscarded', 0, () => {
      // 任务 7.8 / 安卓 AttachmentReaddAfterDeleteTest：
      // 删掉全部附件后放弃更改，原有附件要全部回来，且没有要删除的新文件
      const original = note('title', 'content');
      original.addAttachment(attachment(1, 'one.jpg'));
      original.addAttachment(attachment(2, 'two.jpg'));
      const baselines = new SaveBaselines(original);
      const editor = original.copy();
      editor.attachments = [];

      const plan = planDiscard(original, baselines.persisted, editor);

      eq(plan.attachmentsToDelete.length, 0, '没有新增附件要删');
      const restored = nonNull(plan.noteToRestore, '要写回的笔记');
      eq(restored.attachments.length, 2, '原有附件全部回来');
      eqList(restored.attachments.map((item) => item.uriPath), ['one.jpg', 'two.jpg'], '附件顺序不变');
    });

    it('discardRestoresOriginalWithoutTouchingLastModification', 0, () => {
      const original = note('title', 'content');
      original.lastModification = 123;
      const plan = planDiscard(original, original.copy(), original.copy());
      const restored = nonNull(
        noteToPersist(nonNull(plan.noteToRestore, '要写回的笔记'), new SaveBaselines(original), original.copy(), false, NOW),
        '写回结果');
      eq(restored.lastModification, 123, '写回时不更新修改时间');
      ok(restored.sameAs(original), '写回的就是原始内容');
    });
  });
}

function note(title: string, content: string, category: Category | null = null): Note {
  const created = new Note();
  created.creation = 42;
  created.lastModification = 1000;
  created.title = title;
  created.content = content;
  created.category = category;
  return created;
}

function lockedNote(locked: boolean, passwordChecked: boolean): Note {
  const created = note('title', 'content');
  created.locked = locked;
  created.passwordChecked = passwordChecked;
  return created;
}

function attachment(id: number, path: string): Attachment {
  return new Attachment(id, path, 'image/jpeg');
}
