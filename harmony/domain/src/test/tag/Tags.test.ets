import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import { Note } from '../../main/ets/note/Note';
import { Tag } from '../../main/ets/note/Tag';
import {
  mergeTagCatalog,
  planTagging,
  preselectedTagIndexes,
  removeTagFromWord,
  removeTags,
  retrieveAllTags,
  retrieveTags,
  tagLabel,
} from '../../main/ets/tag/Tags';

/**
 * 标签的识别、添加与移除。
 * 等价于安卓单测 `TagsHelperTest` 的全部用例，另含 spec `note-organization` 中标签识别的两个场景。
 * 标签的识别正则取自安卓版依赖的 pixlui 库，行为与其一致。
 */
const TAG1: string = '#mixed';
const TAG2: string = '#tags';
const TAG3: string = '#tag';
const TAG4: string = '#numberedAfter123';
const TAG_INVALID: string = '#123numbered';

function stripped(text: string | null, tags: Tag[]): string {
  return removeTags(text, tags) ?? '';
}

function sampleNote(): Note {
  const note = new Note();
  note.content = (`Random content with ${TAG1} ${TAG_INVALID} ${TAG2}(and another with similar prefix: ${TAG3}) and ${TAG4}`);
  return note;
}

export default function tagsTest() {
  describe('TagsTest', () => {
    // TagsHelperTest.retrievesTagsFromNote
    it('retrievesTagsFromNote', 0, () => {
      const tags = retrieveTags(sampleNote());
      eq(tags.size, 4, '识别出的标签数量');
      ok(tags.has(TAG1) && tags.has(TAG2) && tags.has(TAG3) && tags.has(TAG4), '四个标签都被识别');
      ok(!tags.has(TAG_INVALID), '以数字开头的不是标签');
    });

    // TagsHelperTest.retrievesTagsFromNoteMultilanguage
    it('retrievesTagsFromNoteMultilanguage', 0, () => {
      const note = new Note();
      note.content = '#привет';
      ok(retrieveTags(note).has('#привет'), '西里尔字母标签');
      note.content = '#中华人民共和国';
      ok(retrieveTags(note).has('#中华人民共和国'), '中文标签');
    });

    // spec `note-organization`：标签被识别；下划线不是标签的一部分
    it('recognizesTagsByTheAndroidRule', 0, () => {
      const note = new Note();
      note.content = '#travel Paris';
      ok(retrieveTags(note).has('#travel'), 'travel 被识别为标签');
      note.content = '#todo_list';
      ok(retrieveTags(note).has('#todo'), '下划线截断标签');
      ok(!retrieveTags(note).has('#todo_list'), '带下划线的整体不是标签');
    });

    it('countsTagOccurrencesInTitleAndContent', 0, () => {
      const note = new Note();
      note.title = '#work';
      note.content = '#work\n#work again';
      eq(retrieveTags(note).get('#work'), 3, '标题与正文里的出现次数都计入');
    });

    // TagsHelperTest.getPreselectedTagsArray
    it('getPreselectedTagsArray', 0, () => {
      const anotherTag = '#anotherTag';
      const anotherNote = new Note();
      anotherNote.content = `${TAG1} ${TAG2} ${anotherTag}`;
      const note = sampleNote();
      note.content = note.content.replace(TAG4, '');

      const tags = [TAG1, TAG2, TAG3, TAG4, anotherTag];
      const preselected = preselectedTagIndexes([note, anotherNote], tags);
      eq(preselected.length, 4, '预先选中的标签数量');
      ok(!preselected.includes(tags.indexOf(TAG4)), '不再出现在笔记里的标签不预选');
      eqList(preselected.slice().sort((a, b) => a - b).map((value) => String(value)), ['0', '1', '2', '4'], '预先选中的下标');
    });

    // TagsHelperTest.removesTags_noteCheck
    it('removesTagsNoteCheck', 0, () => {
      const note = sampleNote();
      note.title = stripped(note.title, [new Tag(TAG3, 4)]);
      note.content = stripped(note.content, [new Tag(TAG3, 4)]);

      const tags = retrieveTags(note);
      ok(tags.has(TAG1), '其余标签保留');
      ok(tags.has(TAG2), '其余标签保留');
      ok(!tags.has(TAG_INVALID), '无效的标签仍然不存在');
      ok(!tags.has(TAG3), '指定的标签被移除');
    });

    // TagsHelperTest.addsTagsToNote
    it('addsTagsToNote', 0, () => {
      const newTag = '#addedTag';
      const result = planTagging([newTag, TAG2], [0, 1], sampleNote());
      ok(result.tagsToAdd.includes(newTag), '笔记里没有的标签被加入');
      ok(!result.tagsToAdd.includes(TAG2), '笔记里已有的标签不重复加入');
      eqList(result.tagsToRemove.map((tag) => tag.text), [], '仍被选中的已有标签不移除');
    });

    // TagsHelperTest.TestTagWithComma
    it('testTagWithComma', 0, () => {
      const newTag = '#comma,comma';
      const note = sampleNote();
      const result = planTagging([newTag], [0, 1], note);
      ok(result.tagsToAdd.includes(newTag), '带逗号的标签文本被加入');
      ok(!retrieveTags(note).has(newTag), '带逗号的文本不会被识别成标签');
    });

    it('unselectingAnExistingTagRemovesIt', 0, () => {
      // spec `note-organization`：取消已有标签
      const note = new Note();
      note.content = '#travel to Paris and #work';
      const result = planTagging(['#travel', '#work'], [1], note);
      eqList(result.tagsToRemove.map((tag) => tag.text), ['#travel'], '被取消选中的已有标签要移除');
      eq(result.tagsToAdd, '', '没有需要添加的标签');
      note.content = stripped(note.content, result.tagsToRemove);
      eq(note.content, 'to Paris and #work', '移除后其余文字不变');
    });

    // TagsHelperTest.removeTags_specialCharsKept
    it('removeTagsSpecialCharsKept', 0, () => {
      const text = '<>[],-.(){}!?\n\t text';
      eq(removeTags(`${text} ${TAG1}`, [new Tag(TAG1)]), text, '特殊字符与换行、制表符保持不变');
    });

    // TagsHelperTest.removeTags_mixedCarriageReturns
    it('removeTagsMixedCarriageReturns', 0, () => {
      const text = `some text\n${TAG1} other following text ending with ${TAG2}`;
      eq(removeTags(text, [new Tag(TAG1)]), `some text\n other following text ending with ${TAG2}`, '跨行的标签被移除');
    });

    // TagsHelperTest.removeTagFromWord
    it('removeTagFromWord', 0, () => {
      eq(removeTagFromWord(`${TAG3}(and`, TAG3), '(and', '标签后跟标点时只去掉标签');
      eq(removeTagFromWord(`${TAG3}s`, TAG3), `${TAG3}s`, '标签后紧跟字母时不是这个标签');
      eq(removeTagFromWord(TAG3, TAG3), '', '整个词就是标签');
    });

    it('removeTagsKeepsBlankTextAndIgnoresMissingTags', 0, () => {
      eq(removeTags('', [new Tag(TAG1)]), '', '空文本原样返回');
      eq(removeTags('   ', [new Tag(TAG1)]), '   ', '只有空白的文本原样返回');
      eq(removeTags('plain text', [new Tag(TAG1)]), 'plain text', '不含标签的文本不变');
    });

    it('aggregatesTagsAcrossNotesAndFormatsLabels', 0, () => {
      const first = new Note();
      first.content = '#alpha #beta';
      const second = new Note();
      second.title = '#beta';
      const tags = retrieveAllTags([first, second]);
      eqList(tags.map((tag) => tagLabel(tag)), ['alpha (1)', 'beta (2)'], '按首次出现的顺序汇总并计数');
    });

    it('keepsRegistryOrderAndCountsFromUnlockedNotes', 0, () => {
      // 任务 2.1：注册表顺序优先；计数来自未锁定笔记；注册表独有的计数为 0
      const note = new Note();
      note.content = '#travel #idea';
      const tags = mergeTagCatalog(['#work', '#travel'], [note]);
      eqList(tags.map((tag) => tagLabel(tag)), ['work (0)', 'travel (1)', 'idea (1)'],
        '注册表在前，新派生标签追加在后');
    });

    it('keepsTagsAfterTheLastReferenceIsRemoved', 0, () => {
      // spec `note-organization`：移除最后一个 #work 后标签目录仍保留 work
      const note = new Note();
      note.content = 'no tags now';
      const tags = mergeTagCatalog(['#work'], [note]);
      eqList(tags.map((tag) => tagLabel(tag)), ['work (0)'], '没有引用也保留注册表标签');
    });

    it('ignoresTagsFromLockedNotes', 0, () => {
      // 锁定笔记正文是密文，不能从它派生计数；注册表里的标签照样保留
      const locked = new Note();
      locked.locked = true;
      locked.content = 'ENC1:secret';
      const tags = mergeTagCatalog(['#work'], [locked]);
      eqList(tags.map((tag) => tagLabel(tag)), ['work (0)'], '锁定笔记不计入');
    });

    it('mergesDuplicatesInTheRegistry', 0, () => {
      const note = new Note();
      note.content = '#work';
      const tags = mergeTagCatalog(['#work', '#work', ''], [note]);
      eqList(tags.map((tag) => tagLabel(tag)), ['work (1)'], '重复注册表项合并为一个');
    });
  });
}
