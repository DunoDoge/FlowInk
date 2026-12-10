/**
 * 标签注册表的纯逻辑（任务组 2）：规范化、去重、写入计划与语句。
 *
 * 注册表是 `tags` 表，主键即标签文本（含开头的 `#`），因此重复注册由主键与
 * `INSERT OR IGNORE` 消化；查询按插入顺序（`rowid`）返回，标签目录的顺序才稳定。
 * 这里不碰数据库，相关语句与规范化都能在主机上单测。
 */

/** 按插入顺序读出全部已注册标签。 */
export const LIST_TAGS_SQL: string = 'SELECT text FROM tags ORDER BY rowid';

/** 注册一个标签；重复时忽略，不改变原有顺序。 */
export const INSERT_TAG_SQL: string = 'INSERT OR IGNORE INTO tags(text) VALUES(?)';

/** 清空标签注册表（清空所有数据时使用）。 */
export const CLEAR_TAGS_SQL: string = 'DELETE FROM tags';

/**
 * 规范化一组待注册标签：去掉首尾空白与空项、去重，并保持首次出现的顺序。
 * 标签文本与 Tag.text 一致，保留开头的 `#`。
 */
export function tagsToRegister(tags: string[]): string[] {
  const seen = new Set<string>();
  const result: string[] = [];
  for (const tag of tags) {
    const text = tag.trim();
    if (text === '' || seen.has(text)) {
      continue;
    }
    seen.add(text);
    result.push(text);
  }
  return result;
}

/**
 * 已有的注册表加上新标签后，仍需写入的新标签：保持 additions 的顺序、跳过已有项。
 * 用于“打开标签目录时把新派生标签回填”与“应用标签后注册新增标签”。
 */
export function pendingRegistrations(registry: string[], additions: string[]): string[] {
  const known = new Set<string>(registry);
  const result: string[] = [];
  for (const tag of tagsToRegister(additions)) {
    if (known.has(tag)) {
      continue;
    }
    known.add(tag);
    result.push(tag);
  }
  return result;
}

/** 合并注册表与一组标签的显示顺序：注册表在前，新标签按出现顺序追加。 */
export function catalogOrder(registry: string[], additions: string[]): string[] {
  const result: string[] = [];
  const seen = new Set<string>();
  for (const tag of tagsToRegister(registry.concat(additions))) {
    if (seen.has(tag)) {
      continue;
    }
    seen.add(tag);
    result.push(tag);
  }
  return result;
}
