import { Note } from 'domain';

/**
 * 搜索状态（任务 5.8）：关键字搜索、即时搜索、标签筛选、未完成清单、退出搜索。
 * 安卓版的搜索框在标题栏里，打开后列表只显示匹配的笔记；标签筛选是一个可复选的列表。
 */

/** 搜索的进入方式。 */
export enum SearchMode {
  /** 普通关键字搜索：按回车或点搜索才执行（除非开了“即时搜索”）。 */
  Text = 0,
  /** 按标签筛选：选中的标签之间是“且”的关系。 */
  Tags = 1,
  /** 只看未完成清单。 */
  UncompletedChecklists = 2,
}

export class SearchState {
  active: boolean = false;
  mode: SearchMode = SearchMode.Text;
  /** 关键字。 */
  query: string = '';
  /** 选中的标签（带 #）。 */
  selectedTags: string[] = [];
  /** 是否开启了即时搜索（边输入边搜）。 */
  instant: boolean = false;
  /** 分区：回收站里的搜索也要能在回收站里进行。 */
  inTrash: boolean = false;
}

/** 打开搜索。 */
export function openSearch(state: SearchState, mode: SearchMode): SearchState {
  state.active = true;
  state.mode = mode;
  return state;
}

/** 退出搜索：清掉关键字与选中的标签。 */
export function closeSearch(state: SearchState): SearchState {
  state.active = false;
  state.mode = SearchMode.Text;
  state.query = '';
  state.selectedTags = [];
  return state;
}

/** 输入变化时是否立即搜索：开了即时搜索并且有关键字。 */
export function shouldSearchOnType(state: SearchState): boolean {
  return state.active && state.mode === SearchMode.Text && state.instant && state.query.trim() !== '';
}

/** 当前搜索是否该显示结果：关键字为空且没有选标签时不搜。 */
export function hasSearchCriteria(state: SearchState): boolean {
  switch (state.mode) {
    case SearchMode.Tags:
      return state.selectedTags.length > 0;
    case SearchMode.UncompletedChecklists:
      return true;
    default:
      return state.query.trim() !== '';
  }
}

/** 选中或取消一个标签，返回新的选中列表（保持原有顺序）。 */
export function toggleTag(state: SearchState, tag: string): string[] {
  const exists = state.selectedTags.includes(tag);
  state.selectedTags = exists
    ? state.selectedTags.filter((candidate) => candidate !== tag)
    : state.selectedTags.concat([tag]);
  return state.selectedTags;
}

/**
 * 标签筛选的匹配规则：每个选中的标签都要在“标题 正文”里出现，且前后是空白或文本边界。
 * 与安卓版 `DbHelper.getNotesByTag` 的正则一致。
 */
export function matchesTags(note: Note, tags: string[]): boolean {
  const text = `${note.title} ${note.content}`;
  for (const tag of tags) {
    const pattern = new RegExp(`(\\s|^)${escapeRegExp(tag)}(\\s|$)`);
    if (!pattern.test(text)) {
      return false;
    }
  }
  return true;
}

function escapeRegExp(text: string): string {
  return text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}
