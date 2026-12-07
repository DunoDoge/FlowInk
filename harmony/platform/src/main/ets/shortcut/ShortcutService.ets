import { shortcutManager } from '@kit.AbilityKit';

/**
 * 动态快捷方式（任务 11.5、11.6）。
 *
 * 核对 SDK 26.0.0 的结果：`@ohos.bundle.shortcutManager` 只提供查询本应用快捷方式、
 * 设置快捷方式可见性与“是否支持”的判断，没有创建或删除单条笔记快捷方式的接口；
 * 应用能创建的只有清单里声明的静态快捷方式。因此“把单条笔记固定到桌面/快捷方式”
 * 在当前系统上不可用，任务 11.6 的结论按“不可用”记录，原因写进 CHANGELOG 与设计文档。
 */

/** 系统是否支持快捷方式。 */
export function isShortcutSupported(): boolean {
  try {
    return shortcutManager.isShortcutSupported();
  } catch (error) {
    return false;
  }
}

/** 本应用已声明的快捷方式标识。 */
export async function shortcutIds(): Promise<string[]> {
  try {
    const shortcuts = await shortcutManager.getAllShortcutInfoForSelf();
    const ids: string[] = [];
    for (const shortcut of shortcuts) {
      ids.push(shortcut.id);
    }
    return ids;
  } catch (error) {
    return [];
  }
}

/**
 * 显示或隐藏一个已声明的快捷方式。
 * 系统没有提供创建新快捷方式的接口，所以这里只能切换清单里已有的那两条。
 */
export async function setShortcutVisible(id: string, visible: boolean): Promise<boolean> {
  try {
    await shortcutManager.setShortcutVisibleForSelf(id, visible);
    return true;
  } catch (error) {
    return false;
  }
}
