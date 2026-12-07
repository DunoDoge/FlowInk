import { Note } from '../note/Note';
import { CHECKED_SYM, UNCHECKED_SYM } from '../note/ChecklistCodec';

/**
 * 字数与字符数的统计规则。按界面语言分两套：
 * 中文和日文按非空白字符计数；其他语言按连续的字母串计词数，字符数统计所有非空白字符。
 * 统计前先去掉清单的勾选标记。
 */
export interface WordCounter {
  countWords(note: Note): number;

  countChars(note: Note): number;
}

const CHECK_MARKS_PATTERN: RegExp = /\[x\] |\[ \] /g;
/** 单个字母。按 UTF-16 码元逐个判断，与安卓版逐字符判断的结果一致。 */
const LETTER_PATTERN: RegExp = /\p{L}/u;
/** Java 正则里的 \s：只包含这六个 ASCII 空白字符。 */
const ASCII_WHITESPACE_PATTERN: RegExp = /[ \t\n\x0B\f\r]/;

/** 去掉正文里的清单勾选标记；不是清单笔记时原样返回。 */
export function stripCheckMarks(note: Note, field: string): string {
  return note.checklist ? field.replace(CHECK_MARKS_PATTERN, '') : field;
}

function countWordsInField(field: string): number {
  let count = 0;
  let inWord = false;
  const endOfLine = field.length - 1;
  for (let i = 0; i < field.length; i++) {
    const isLetter = LETTER_PATTERN.test(field.charAt(i));
    if (isLetter && i !== endOfLine) {
      inWord = true;
    } else if (!isLetter && inWord) {
      count++;
      inWord = false;
    } else if (isLetter && i === endOfLine) {
      count++;
    }
  }
  return count;
}

/** 适用于字母文字语言的统计方式。 */
export class DefaultWordCounter implements WordCounter {
  countWords(note: Note): number {
    return countWordsInField(stripCheckMarks(note, note.title)) + countWordsInField(stripCheckMarks(note, note.content));
  }

  /** 标题与正文合计的非空白字符数。与安卓版一致：只有 ASCII 空白与控制字符不算，不换行空格要算。 */
  countChars(note: Note): number {
    const text = stripCheckMarks(note, `${note.title}\n${note.content}`);
    let count = 0;
    for (let i = 0; i < text.length; i++) {
      if (text.charCodeAt(i) > 0x20) {
        count++;
      }
    }
    return count;
  }
}

/** 适用于中文、日文的统计方式：字数与字符数相同，都按非空白字符计。 */
export class IdeogramsWordCounter implements WordCounter {
  countWords(note: Note): number {
    return this.countChars(note);
  }

  countChars(note: Note): number {
    const text = stripCheckMarks(note, `${note.title}\n${note.content}`);
    let count = 0;
    for (let i = 0; i < text.length; i++) {
      if (!ASCII_WHITESPACE_PATTERN.test(text.charAt(i))) {
        count++;
      }
    }
    return count;
  }
}

const IDEOGRAPH_LOCALES: string[] = ['ja_JP', 'zh_CN', 'zh_TW'];

/** 按界面语言选用统计方式。 */
export function wordCounterForLocale(locale: string | null): WordCounter {
  return locale !== null && IDEOGRAPH_LOCALES.includes(locale) ? new IdeogramsWordCounter() : new DefaultWordCounter();
}
