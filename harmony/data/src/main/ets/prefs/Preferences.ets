import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { SettingKind, defaultOf, kindOf, parseBooleanSetting, parseNumberSetting } from './Settings';

/**
 * 设置项的读写。键名与默认值来自 `Settings.ets`（纯逻辑，已单测）；
 * 这里只负责把值放进 preferences。需要系统能力，只能在设备上验证。
 */

const PREFERENCES_NAME: string = 'flowink_settings';

let store: preferences.Preferences | null = null;

function requireStore(): preferences.Preferences {
  if (store === null) {
    throw new Error('设置尚未初始化');
  }
  return store;
}

/** 打开设置存储。 */
export async function initializePreferences(context: common.Context): Promise<void> {
  store = await preferences.getPreferences(context, PREFERENCES_NAME);
}

/** 读一个设置项的文本值；没有存过时返回默认值。 */
export async function getSetting(key: string): Promise<string> {
  const current = requireStore();
  const stored = await current.get(key, '');
  if (typeof stored === 'string' && stored !== '') {
    return stored;
  }
  const defaultValue = defaultOf(key);
  return defaultValue === null ? '' : defaultValue;
}

/** 写一个设置项。 */
export async function setSetting(key: string, value: string): Promise<void> {
  const current = requireStore();
  await current.put(key, value);
  await current.flush();
}

/** 读一个开关型设置项。 */
export async function getBooleanSetting(key: string): Promise<boolean> {
  const current = requireStore();
  const stored = await current.get(key, defaultOf(key) === 'true');
  return typeof stored === 'boolean' ? stored : parseBooleanSetting(String(stored), key);
}

/** 写一个开关型设置项。 */
export async function setBooleanSetting(key: string, value: boolean): Promise<void> {
  const current = requireStore();
  await current.put(key, value);
  await current.flush();
}

/** 读一个数字型设置项。 */
export async function getNumberSetting(key: string, fallback: number): Promise<number> {
  const current = requireStore();
  const stored = await current.get(key, fallback);
  return typeof stored === 'number' ? stored : parseNumberSetting(String(stored), key, fallback);
}

/** 写一个数字型设置项。 */
export async function setNumberSetting(key: string, value: number): Promise<void> {
  const current = requireStore();
  await current.put(key, value);
  await current.flush();
}

/** 按设置项的种类读值，省得调用方各自判断。 */
export async function getSettingValue(key: string, numericFallback: number): Promise<string> {
  switch (kindOf(key)) {
    case SettingKind.Boolean:
      return (await getBooleanSetting(key)) ? 'true' : 'false';
    case SettingKind.Number:
      return String(await getNumberSetting(key, numericFallback));
    default:
      return getSetting(key);
  }
}

/** 删除一个设置项（恢复默认值）。 */
export async function resetSetting(key: string): Promise<void> {
  const current = requireStore();
  await current.delete(key);
  await current.flush();
}
