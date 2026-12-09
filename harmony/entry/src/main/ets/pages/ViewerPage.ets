import { common } from '@kit.AbilityKit';
import { fileUri } from '@kit.CoreFileKit';
import { promptAction, window } from '@kit.ArkUI';
import { VideoThumbnail } from '../components/VideoThumbnail';
import { attachmentPath, initializeDatabase, noteById } from 'data';
import { Attachment, AttachmentKind, kindOf } from 'domain';

/**
 * 附件全屏浏览（任务 7.7）：在笔记的图片、涂鸦与视频之间左右切换，可把当前附件交给其他应用打开或分享。
 * 视觉按安卓 GalleryActivity（任务 13.4）：黑底、顶部覆盖式标题栏（笔记标题 + 页码 + 分享），
 * 左右滑动翻页；视频页显示首帧缩略图，单击交给系统播放器。
 */
@Entry
@ComponentV2
struct ViewerPage {
  @Local images: Attachment[] = [];
  @Local index: number = 0;
  @Local noteTitle: string = '';
  @Local ready: boolean = false;
  private appContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.setViewerWindow(true);
    this.load();
  }

  aboutToDisappear(): void {
    this.setViewerWindow(false);
  }

  /** 安卓看图页是黑底、状态栏与导航栏都变黑；离开时恢复成应用主题色。 */
  private async setViewerWindow(dark: boolean): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const win = await window.getLastWindow(context);
      if (dark) {
        win.setWindowSystemBarProperties({
          statusBarColor: '#FF000000',
          statusBarContentColor: '#FFFFFFFF',
          navigationBarColor: '#FF000000',
          navigationBarContentColor: '#FFFFFFFF',
        });
      } else {
        const argb = context.resourceManager.getColorSync($r('app.color.colorPrimaryDark').id);
        const color = `#${argb.toString(16).padStart(8, '0').toUpperCase()}`;
        win.setWindowSystemBarProperties({
          statusBarColor: color,
          statusBarContentColor: '#FFFFFFFF',
          navigationBarColor: color,
          navigationBarContentColor: '#FFFFFFFF',
        });
      }
    } catch (error) {
      // 窗口属性不可用时保持默认外观
    }
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(this.appContext);
    const params = this.getUIContext().getRouter().getParams() as ViewerParams;
    const noteId = params === undefined || params === null ? 0 : (params.noteId ?? 0);
    const note = noteId === 0 ? null : await noteById(noteId);
    if (note !== null) {
      this.noteTitle = note.title;
      this.images = note.attachments.filter((attachment: Attachment) => {
        const kind = kindOf(attachment);
        return kind === AttachmentKind.Image || kind === AttachmentKind.Sketch
          || kind === AttachmentKind.Video;
      });
      this.index = params?.index ?? 0;
      if (this.index >= this.images.length) {
        this.index = 0;
      }
    }
    this.ready = true;
  }

  build() {
    Column() {
      Row() {
        Image($r('app.media.ic_arrow_back'))
          .width(24)
          .height(24)
          .fillColor(Color.White)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
        Column() {
          Text(this.noteTitle)
            .fontSize(20)
            .fontColor(Color.White)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          Text(`(${this.index + 1}/${this.images.length})`)
            .fontSize(14)
            .fontColor('#B3FFFFFF')
            .width('100%')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 24 })
        if (this.ready && this.images.length > 0) {
          Image($r('app.media.ic_share_white_24dp'))
            .width(24)
            .height(24)
            .onClick(() => {
              this.share();
            })
          Image($r('app.media.ic_image_white_24dp'))
            .width(24)
            .height(24)
            .margin({ left: 24 })
            .onClick(() => {
              this.openGallery();
            })
        }
      }
      .width('100%')
      .height(64)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.Black)

      if (this.ready && this.images.length > 0 && this.appContext !== null) {
        Swiper() {
          ForEach(this.images, (attachment: Attachment) => {
            if (kindOf(attachment) === AttachmentKind.Video) {
              Stack() {
                VideoThumbnail({
                  path: attachmentPath(this.appContext as common.UIAbilityContext, attachment.uriPath),
                })
                Button({ type: ButtonType.Circle }) {
                  Image($r('app.media.ic_videocam_black_24dp'))
                    .width(40)
                    .height(40)
                    .fillColor(Color.White)
                }
                .width(88)
                .height(88)
                .backgroundColor('#88000000')
                .onClick(() => {
                  this.openVideo(attachment);
                })
              }
              .width('100%')
              .height('100%')
              .onClick(() => {
                this.openVideo(attachment);
              })
            } else {
              Image(`file://${attachmentPath(this.appContext as common.UIAbilityContext, attachment.uriPath)}`)
                .width('100%')
                .height('100%')
                .objectFit(ImageFit.Contain)
            }
          }, (attachment: Attachment) => String(attachment.id))
        }
        .index(this.index)
        .onChange((index: number) => {
          this.index = index;
        })
        .indicator(false)
        .layoutWeight(1)
        .width('100%')
        .backgroundColor(Color.Black)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black)
  }

  /** 视频页单击：交给系统打开（安卓版在浏览页内播放；系统播放器由宿主决定）。 */
  private async openVideo(attachment: Attachment): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    const path = attachmentPath(this.appContext, attachment.uriPath);
    try {
      await this.appContext.startAbility({
        action: 'ohos.want.action.viewData',
        type: attachment.mimeType,
        uri: fileUri.getUriFromPath(path),
        flags: 0x00000001,
      });
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }

  /** 用系统看图应用打开当前附件（安卓菜单里的「图库」）。 */
  private async openGallery(): Promise<void> {
    if (this.appContext === null || this.images.length === 0) {
      return;
    }
    const attachment = this.images[this.index];
    const path = attachmentPath(this.appContext, attachment.uriPath);
    try {
      await this.appContext.startAbility({
        action: 'ohos.want.action.viewData',
        type: attachment.mimeType,
        uri: fileUri.getUriFromPath(path),
        flags: 0x00000001,
      });
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }

  /** 把当前附件交给其他应用（分享）。 */
  private async share(): Promise<void> {
    if (this.appContext === null || this.images.length === 0) {
      return;
    }
    const attachment = this.images[this.index];
    const path = attachmentPath(this.appContext, attachment.uriPath);
    try {
      await this.appContext.startAbility({
        action: 'ohos.want.action.sendData',
        type: attachment.mimeType,
        uri: fileUri.getUriFromPath(path),
        flags: 0x00000001,
      });
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }
}

class ViewerParams {
  noteId?: number = undefined;
  index?: number = undefined;
}
