import { common } from '@kit.AbilityKit';
import { fileUri } from '@kit.CoreFileKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import { attachmentPath, initializeDatabase, noteById } from 'data';
import { Attachment, AttachmentKind, kindOf } from 'domain';

/**
 * 附件全屏浏览（任务 7.7）：在笔记的图片与涂鸦之间左右切换，可把当前附件交给其他应用打开或分享。
 * 分享用系统的 sendData 动作与一个临时授权的文件 URI。
 */
@Entry
@ComponentV2
struct ViewerPage {
  @Local images: Attachment[] = [];
  @Local index: number = 0;
  @Local ready: boolean = false;
  private appContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(this.appContext);
    const params = this.getUIContext().getRouter().getParams() as ViewerParams;
    const noteId = params === undefined || params === null ? 0 : (params.noteId ?? 0);
    const note = noteId === 0 ? null : await noteById(noteId);
    if (note !== null) {
      this.images = note.attachments.filter((attachment: Attachment) => {
        const kind = kindOf(attachment);
        return kind === AttachmentKind.Image || kind === AttachmentKind.Sketch;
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
      AppTitleBar({
        title: $r('app.string.attachment'),
        showBack: true,
        actionLabel: $r('app.string.share'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
        onAction: () => {
          this.share();
        },
      })

      if (this.ready && this.images.length > 0 && this.appContext !== null) {
        Stack({ alignContent: Alignment.Bottom }) {
          Image(`file://${attachmentPath(this.appContext, this.images[this.index].uriPath)}`)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)

          Row() {
            Button('‹')
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .fontSize(28)
              .enabled(this.index > 0)
              .onClick(() => {
                if (this.index > 0) {
                  this.index--;
                }
              })
            Text(`${this.index + 1} / ${this.images.length}`)
              .fontSize(14)
              .fontColor(Color.White)
              .layoutWeight(1)
              .textAlign(TextAlign.Center)
            Button('›')
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .fontSize(28)
              .enabled(this.index < this.images.length - 1)
              .onClick(() => {
                if (this.index < this.images.length - 1) {
                  this.index++;
                }
              })
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor(Color.Black)
      }
    }
    .width('100%')
    .height('100%')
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
