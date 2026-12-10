import { CardEntry } from './CardRegistry';

/**
 * 卡片配置页的实例解析（本变更任务 5.1、5.2）。
 *
 * 桌面“长按卡片 → 编辑”在不同桌面版本里带的参数键名不一样，甚至可能不带实例标识。
 * 解析顺序：启动入参 → 最近添加的列表卡片（FormExtensionAbility 记录）→ 已登记的唯一 list 卡片。
 * 都解析不出来时返回空列表，配置页据此提示“不可配置”，而不是静默保存到一个空标识上。
 */

/** 卡片实例标识可能的入参键，按优先顺序排列。 */
export const FORM_ID_KEYS: string[] = [
  'ohos.extra.param.key.form_identity',
  'formId',
  'form_id',
];

/** 从启动参数里取卡片实例标识；没有时返回空串。 */
export function formIdOf(parameters: Record<string, Object> | undefined): string {
  if (parameters === undefined || parameters === null) {
    return '';
  }
  for (const key of FORM_ID_KEYS) {
    const value = parameters[key];
    if (value === undefined || value === null) {
      continue;
    }
    const text = String(value);
    if (text !== '') {
      return text;
    }
  }
  return '';
}

/** 启动参数的键名，供 hilog 记录（实机确认桌面到底传了什么）。 */
export function parameterKeys(parameters: Record<string, Object> | undefined): string[] {
  if (parameters === undefined || parameters === null) {
    return [];
  }
  return Object.keys(parameters).sort();
}

/**
 * 解析配置页要写入的卡片实例。
 * @param paramFormId 启动参数里的实例标识
 * @param lastAddedListFormId 最近添加的列表卡片实例标识（首选项）
 * @param entries 已登记的卡片
 */
export function resolveWidgetTargets(paramFormId: string, lastAddedListFormId: string,
  entries: CardEntry[]): string[] {
  if (paramFormId !== '') {
    return [paramFormId];
  }
  if (lastAddedListFormId !== '') {
    const known = entries.find((entry) => entry.formId === lastAddedListFormId);
    // 最近添加的卡片可能还没登记（添加后立刻编辑），仍按它处理；登记了但不是 list 时不误用
    if (known === undefined || known.name === 'list') {
      return [lastAddedListFormId];
    }
  }
  const listEntries = entries.filter((entry) => entry.name === 'list');
  if (listEntries.length === 1) {
    return [listEntries[0].formId];
  }
  return [];
}
