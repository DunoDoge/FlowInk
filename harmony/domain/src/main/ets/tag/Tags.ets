import { Note } from '../note/Note';
import { Tag } from '../note/Tag';
import { findHashtag } from './HashtagPattern';

/**
 * 从标题和正文中识别标签。做法与安卓版一致：把换行换成空格后按空格切成词，
 * 每个词里找标签；返回每个标签出现的次数。
 */
export function retrieveTags(note: Note): Map<string, number> {
  const tags = new Map<string, number>();
  const text = `${note.title} ${note.content}`.replace(/\n/g, ' ').trim();
  for (const word of text.split(' ')) {
    const hashtag = findHashtag(word);
    if (hashtag !== '') {
      tags.set(hashtag, (tags.get(hashtag) ?? 0) + 1);
    }
  }
  return tags;
}

/** 一组笔记里出现过的全部标签，按首次出现的顺序排列。 */
export function retrieveAllTags(notes: Note[]): Tag[] {
  const counts = new Map<string, number>();
  for (const note of notes) {
    retrieveTags(note).forEach((count, tag) => {
      counts.set(tag, (counts.get(tag) ?? 0) + count);
    });
  }
  const tags: Tag[] = [];
  counts.forEach((count, tag) => {
    tags.push(new Tag(tag, count));
  });
  return tags;
}

/**
 * 标签目录（任务 2.1）：注册表顺序优先，末尾追加当前笔记里新识别出的标签。
 *
 * - 计数只来自传入的未锁定笔记；锁定笔记的正文是密文，可能一条标签都识别不出来。
 * - 注册表里已有、但当前没有任何笔记引用的标签计数为 0，仍保留在目录里，
 *   这样移除最后一个引用后还能再次勾选（spec `note-organization`）。
 */
export function mergeTagCatalog(registry: string[], notes: Note[]): Tag[] {
  const derived = new Map<string, number>();
  for (const note of notes) {
    if (note.locked) {
      continue;
    }
    retrieveTags(note).forEach((count, tag) => {
      derived.set(tag, (derived.get(tag) ?? 0) + count);
    });
  }
  const ordered: string[] = [];
  const seen = new Set<string>();
  for (const tag of registry) {
    if (tag === '' || seen.has(tag)) {
      continue;
    }
    seen.add(tag);
    ordered.push(tag);
  }
  derived.forEach((count, tag) => {
    if (!seen.has(tag)) {
      seen.add(tag);
      ordered.push(tag);
    }
  });
  const tags: Tag[] = [];
  for (const tag of ordered) {
    tags.push(new Tag(tag, derived.get(tag) ?? 0));
  }
  return tags;
}

/** 标签选择框一次操作的结果。 */
export class TaggingResult {
  /** 需要写入笔记的标签，多个之间用空格分隔。 */
  tagsToAdd: string = '';
  /** 需要从笔记中移除的标签。 */
  tagsToRemove: Tag[] = [];
}

/**
 * 根据标签选择框的选择决定增删：候选标签里，笔记原本没有且被选中的要添加；
 * 笔记原本就有但被取消选中的要移除。
 */
export function planTagging(tags: string[], selectedIndexes: number[], note: Note): TaggingResult {
  const result = new TaggingResult();
  const existing = retrieveTags(note);
  const selected = new Set<number>(selectedIndexes);
  const toAdd: string[] = [];
  for (let i = 0; i < tags.length; i++) {
    const tag = tags[i];
    if (existing.has(tag)) {
      if (!selected.has(i)) {
        result.tagsToRemove.push(new Tag(tag));
      }
    } else if (selected.has(i)) {
      toAdd.push(tag);
    }
  }
  result.tagsToAdd = toAdd.join(' ');
  return result;
}

function escapeRegExp(text: string): string {
  return text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** 从一个词里去掉标签：只有当这个词以该标签开头、其后只跟着非字母数字字符时才去掉。 */
export function removeTagFromWord(word: string, tag: string): string {
  const pattern = new RegExp(`^${escapeRegExp(tag)}(\\W+.*)*$`);
  return pattern.test(word) ? word.replace(tag, '') : word;
}

function tokenizeAndRemoveTag(text: string, separator: string, tag: string): string {
  const pieces = text.split(separator).map((word) => removeTagFromWord(word, tag));
  return pieces.join(separator).trim();
}

function removeTag(text: string, tag: string): string {
  const spaceProcessed = tokenizeAndRemoveTag(text, ' ', tag);
  return tokenizeAndRemoveTag(spaceProcessed, '\n', tag);
}

/** 从一段文本里移除指定的标签。文本为空时原样返回。 */
export function removeTags(text: string | null, tagsToRemove: Tag[]): string | null {
  if (text === null || text.trim() === '') {
    return text;
  }
  let result = text;
  for (const tag of tagsToRemove) {
    result = removeTag(result, tag.text);
  }
  return result;
}

/**
 * 标签选择框里哪些候选标签应当预先选中：只要所选笔记中有一条含有该标签就选中。
 */
export function preselectedTagIndexes(notes: Note[], tags: string[]): number[] {
  const indexes = new Set<number>();
  for (const note of notes) {
    const noteTags = retrieveTags(note);
    for (let i = 0; i < tags.length; i++) {
      if (noteTags.has(tags[i])) {
        indexes.add(i);
      }
    }
  }
  const result: number[] = [];
  indexes.forEach((index) => {
    result.push(index);
  });
  return result;
}

/** 标签选择框里显示的文字：“名称 (数量)”，不带开头的 #。 */
export function tagLabel(tag: Tag): string {
  return `${tag.text.substring(1)} (${tag.count})`;
}
