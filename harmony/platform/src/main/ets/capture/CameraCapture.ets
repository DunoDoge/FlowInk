import { common } from '@kit.AbilityKit';
import { cameraPicker } from '@kit.CameraKit';
import { camera } from '@kit.CameraKit';

/**
 * 拍照与录像（任务 7.2）。用系统的相机选择器，返回临时 URI，由附件存储复制进沙箱。
 * 需要系统能力与相机权限，只能在设备上验证。
 */

export enum CaptureMode {
  Photo = 0,
  Video = 1,
}

/** 打开相机拍一张照片或录一段视频；用户取消时返回空字符串。 */
export async function captureMedia(context: common.Context, mode: CaptureMode): Promise<string> {
  try {
    const mediaTypes: cameraPicker.PickerMediaType[] = mode === CaptureMode.Photo
      ? [cameraPicker.PickerMediaType.PHOTO]
      : [cameraPicker.PickerMediaType.VIDEO];
    const profile: cameraPicker.PickerProfile = {
      cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK,
    };
    const result = await cameraPicker.pick(context, mediaTypes, profile);
    if (result.resultCode !== 0 || result.resultUri === undefined) {
      return '';
    }
    return result.resultUri;
  } catch (error) {
    return '';
  }
}
