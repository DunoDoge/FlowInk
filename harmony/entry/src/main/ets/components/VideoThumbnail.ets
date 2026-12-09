import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { media } from '@kit.MediaKit';

/**
 * 视频附件的缩略图（任务 13.4 的 A-11）：用 AVImageGenerator 取首帧（安卓版用 ThumbnailUtils），
 * 取不到时回落到录像机图标。
 */
@ComponentV2
export struct VideoThumbnail {
  @Param path: string = '';
  @Local frame: image.PixelMap | undefined = undefined;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    if (this.path === '') {
      return;
    }
    let file: fileIo.File | null = null;
    let generator: media.AVImageGenerator | null = null;
    try {
      file = fileIo.openSync(this.path, fileIo.OpenMode.READ_ONLY);
      generator = await media.createAVImageGenerator();
      generator.fdSrc = { fd: file.fd };
      const params: media.PixelMapParams = { width: 320, height: 320 };
      this.frame = await generator.fetchFrameByTime(0, media.AVImageQueryOptions.AV_IMAGE_QUERY_NEXT_SYNC, params);
    } catch (error) {
      this.frame = undefined;
    } finally {
      if (generator !== null) {
        try {
          await generator.release();
        } catch (error) {
        }
      }
      if (file !== null) {
        try {
          fileIo.closeSync(file);
        } catch (error) {
        }
      }
    }
  }

  build() {
    Stack() {
      if (this.frame !== undefined) {
        Image(this.frame)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
      } else {
        Column() {
          Image($r('app.media.ic_videocam_black_24dp'))
            .width(40)
            .height(40)
            .objectFit(ImageFit.Contain)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.gray_bg'))
      }
    }
    .width('100%')
    .height('100%')
  }
}
