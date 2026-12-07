import { common } from '@kit.AbilityKit';
import { fileUri } from '@kit.CoreFileKit';

/**
 * 分享笔记（任务 10.1）：把标题与正文作为纯文本分享，或把附件文件交给其他应用。
 * 用系统的 sendData 动作；文件通过临时授权的文件 URI 分享。只能在真机验证。
 */

/** 分享一段文字。返回是否成功发起。 */
export async function shareText(context: common.UIAbilityContext, text: string): Promise<boolean> {
  try {
    await context.startAbility({
      action: 'ohos.want.action.sendData',
      type: 'text/plain',
      parameters: { text: text },
    });
    return true;
  } catch (error) {
    return false;
  }
}

/** 分享一个文件（按类别给出类型）。 */
export async function shareFile(context: common.UIAbilityContext, path: string, mimeType: string): Promise<boolean> {
  try {
    await context.startAbility({
      action: 'ohos.want.action.sendData',
      type: mimeType,
      uri: fileUri.getUriFromPath(path),
      flags: 0x00000001,
    });
    return true;
  } catch (error) {
    return false;
  }
}
