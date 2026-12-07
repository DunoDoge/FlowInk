import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

/**
 * 选择图片与文件（任务 7.3）。图片用系统相册选择器，文件用文档选择器；
 * 返回的都是临时 URI，复制进沙箱由数据层的附件存储负责。需要系统能力，只能在设备上验证。
 */

/** 一次可以选的图片数量。 */
export const MAX_PICKED_IMAGES: number = 10;

/** 选择图片，返回临时 URI 列表。用户取消时返回空数组。 */
export async function pickImages(maxCount: number): Promise<string[]> {
  const options = new photoAccessHelper.PhotoSelectOptions();
  options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
  options.maxSelectNumber = maxCount;
  const selector = new photoAccessHelper.PhotoViewPicker();
  try {
    const result = await selector.select(options);
    return result.photoUris;
  } catch (error) {
    return [];
  }
}

/** 选择一个或多个文件，返回临时 URI 列表。用户取消时返回空数组。 */
export async function pickFiles(maxCount: number): Promise<string[]> {
  const options = new picker.DocumentSelectOptions();
  options.maxSelectNumber = maxCount;
  const documentPicker = new picker.DocumentViewPicker();
  try {
    const uris = await documentPicker.select(options);
    return uris;
  } catch (error) {
    return [];
  }
}

/** 从 URI 的路径部分取文件名。 */
export function fileNameOfUri(uri: string): string {
  const withoutQuery = uri.split('?')[0];
  const slash = withoutQuery.lastIndexOf('/');
  return slash < 0 ? withoutQuery : withoutQuery.substring(slash + 1);
}
