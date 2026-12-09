import { describe, it } from '@ohos/hypium';
import { eq } from '../TestSupport';
import { Note } from '../../main/ets/note/Note';
import {
  DefaultWordCounter,
  IdeogramsWordCounter,
  wordCounterForLocale,
} from '../../main/ets/count/WordCounter';

/**
 * 字数与字符数的统计。
 * 等价于安卓单测 `DefaultWordCounterTest` 与 `IdeogramsWordCounterTest` 的全部用例。
 */
const CHECKED_SYM: string = '[x] ';
const UNCHECKED_SYM: string = '[ ] ';

function noteOf(title: string, content: string): Note {
  const note = new Note();
  note.title = title;
  note.content = content;
  return note;
}

export default function wordCounterTest() {
  describe('WordCounterTest', () => {
    // DefaultWordCounterTest.countChars
    it('defaultCountChars', 0, () => {
      eq(new DefaultWordCounter().countChars(noteOf('one two', 'three four five\nAnother line')), 30, '字符数');
    });

    // DefaultWordCounterTest.countChecklistChars
    it('defaultCountChecklistChars', 0, () => {
      const note = noteOf('checklist', `${CHECKED_SYM}done\n${UNCHECKED_SYM}undone yet`);
      note.checklist = true;
      eq(new DefaultWordCounter().countChars(note), 22, '去掉勾选标记后的字符数');
    });

    // DefaultWordCounterTest.getWords
    it('defaultGetWords', 0, () => {
      const counter = new DefaultWordCounter();
      eq(counter.countWords(noteOf('one two', 'three\n four five')), 5, '词数');
      eq(counter.countWords(noteOf('singleword', 'three\n four five')), 4, '标题换成一个词后的词数');
    });

    // DefaultWordCounterTest.getChecklistWords
    it('defaultGetChecklistWords', 0, () => {
      const note = noteOf('checklist', `${CHECKED_SYM}done\n${UNCHECKED_SYM}undone yet`);
      note.checklist = true;
      eq(new DefaultWordCounter().countWords(note), 4, '去掉勾选标记后的词数');
    });

    // IdeogramsWordCounterTest.countChars
    it('ideogramsCountChars', 0, () => {
      eq(new IdeogramsWordCounter().countChars(noteOf('这是中文测试', '這是中文測試\n これは日本語のテストです')), 24, '字符数');
    });

    // IdeogramsWordCounterTest.countChecklistChars
    it('ideogramsCountChecklistChars', 0, () => {
      const note = noteOf('这是中文测试', `${CHECKED_SYM}這是中文測試\n${UNCHECKED_SYM}これは日本語のテストです`);
      note.checklist = true;
      eq(new IdeogramsWordCounter().countChars(note), 24, '去掉勾选标记后的字符数');
    });

    // IdeogramsWordCounterTest.getWords
    it('ideogramsGetWords', 0, () => {
      const counter = new IdeogramsWordCounter();
      eq(counter.countWords(noteOf('这是中文测试', '這是中文測試\n これは日本語のテストです')), 24, '字数与字符数相同');
      eq(counter.countWords(noteOf('这', '這是中文測試\n これは日本語のテストです')), 19, '标题换成一个字后的字数');
    });

    // IdeogramsWordCounterTest.getChecklistWords
    it('ideogramsGetChecklistWords', 0, () => {
      const note = noteOf('这是中文测试', `${CHECKED_SYM}這是中文測試\n${UNCHECKED_SYM}これは日本語のテストです`);
      note.checklist = true;
      eq(new IdeogramsWordCounter().countWords(note), 24, '去掉勾选标记后的字数');
    });

    // spec `note-editing`：字数与字符数统计规则（同一文本在两种语言下结果不同）
    it('mixedTextCountsDifferentlyByLanguage', 0, () => {
      const note = noteOf('', 'Hello 世界');
      eq(new DefaultWordCounter().countWords(note), 2, '英文环境按字母串计：Hello 一个词，世界一个词');
      eq(new IdeogramsWordCounter().countWords(note), 7, '中文环境按非空白字符计');
    });

    it('checkMarksAreCountedWhenTheNoteIsNotAChecklist', 0, () => {
      eq(new DefaultWordCounter().countChars(noteOf('', '[x] done')), 7, '非清单笔记里的方括号照常计入');
    });

    // CountFactory.getCounterInstanceByLocale
    it('counterIsChosenByLocale', 0, () => {
      okInstance(wordCounterForLocale('ja_JP'), 'IdeogramsWordCounter', '日语');
      okInstance(wordCounterForLocale('zh_CN'), 'IdeogramsWordCounter', '简体中文');
      okInstance(wordCounterForLocale('zh_TW'), 'IdeogramsWordCounter', '繁体中文');
      okInstance(wordCounterForLocale('en_US'), 'DefaultWordCounter', '英语');
      okInstance(wordCounterForLocale('it_IT'), 'DefaultWordCounter', '意大利语');
      okInstance(wordCounterForLocale('zh_HK'), 'DefaultWordCounter', '不在名单内的中文地区按默认规则');
      okInstance(wordCounterForLocale('zh-Hans-CN'), 'IdeogramsWordCounter', '带书写系统的简体中文折回 zh_CN');
      okInstance(wordCounterForLocale('ja-JP'), 'IdeogramsWordCounter', '横线写法的日语');
      okInstance(wordCounterForLocale('en-US'), 'DefaultWordCounter', '横线写法的英语按默认规则');
      okInstance(wordCounterForLocale(null), 'DefaultWordCounter', '没有语言信息时按默认规则');
    });
  });
}

function okInstance(counter: Object, expected: string, label: string): void {
  if (counter.constructor.name !== expected) {
    throw new Error(`${label}：期望 ${expected}，实际 ${counter.constructor.name}`);
  }
}
