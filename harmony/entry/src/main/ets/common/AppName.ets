import { common } from '@kit.AbilityKit';

/** 取当前语言下的应用显示名：中文版为“流墨”，其他语言为 FlowInk。 */
export function localizedAppName(context: common.Context): string {
  return context.resourceManager.getStringSync($r('app.string.app_name').id);
}
