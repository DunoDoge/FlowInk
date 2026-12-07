import { common } from '@kit.AbilityKit';
import { componentSnapshot } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import {
  attachmentPath,
  initializeDatabase,
  newAttachmentName,
  noteById,
  saveNote,
} from 'data';
import { Attachment, MIME_TYPE_SKETCH, replaceAttachment } from 'domain';

/**
 * 涂鸦绘制页（任务 7.6）：在画布上手绘，保存时快照成 PNG 写入附件目录。
 * 从已有涂鸦进入时替换原图；从编辑页新建时新增一个涂鸦附件。
 */
@Entry
@ComponentV2
struct SketchPage {
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context2d: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private canvasId: string = 'sketchCanvas';
  @Local ready: boolean = false;
  private noteId: number = 0;
  private attachmentId: number = 0;
  private appContext: common.UIAbilityContext | null = null;
  private lastX: number = -1;
  private lastY: number = -1;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(this.appContext);
    const params = this.getUIContext().getRouter().getParams() as SketchParams;
    if (params !== undefined && params !== null) {
      this.noteId = params.noteId ?? 0;
      this.attachmentId = params.attachmentId ?? 0;
    }
    this.context2d.lineWidth = 4;
    this.context2d.strokeStyle = '#000000';
    this.context2d.lineCap = 'round';
    this.context2d.lineJoin = 'round';
    this.ready = true;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.sketch'),
        showBack: true,
        actionLabel: $r('app.string.done'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
        onAction: () => {
          this.save();
        },
      })

      if (this.ready) {
        Canvas(this.context2d)
          .id(this.canvasId)
          .width('100%')
          .layoutWeight(1)
          .backgroundColor(Color.White)
          .onReady(() => {
            this.context2d.clearRect(0, 0, this.context2d.width, this.context2d.height);
          })
          .gesture(
            PanGesture()
              .onActionStart((event: GestureEvent) => {
                this.lastX = event.offsetX;
                this.lastY = event.offsetY;
              })
              .onActionUpdate((event: GestureEvent) => {
                if (this.lastX < 0) {
                  this.lastX = event.offsetX;
                  this.lastY = event.offsetY;
                  return;
                }
                this.context2d.beginPath();
                this.context2d.moveTo(this.lastX, this.lastY);
                this.context2d.lineTo(event.offsetX, event.offsetY);
                this.context2d.stroke();
                this.lastX = event.offsetX;
                this.lastY = event.offsetY;
              })
              .onActionEnd(() => {
                this.lastX = -1;
                this.lastY = -1;
              }),
          )
      }

      Row() {
        Button($r('app.string.clear'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.context2d.clearRect(0, 0, this.context2d.width, this.context2d.height);
          })
      }
      .width('100%')
      .height(56)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
  }

  /** 把画布快照成 PNG 写入附件目录，并挂到笔记上。 */
  private async save(): Promise<void> {
    if (this.appContext === null || this.noteId === 0) {
      this.getUIContext().getRouter().back();
      return;
    }
    try {
      const pixelMap = await componentSnapshot.get(this.canvasId);
      const packer = image.createImagePacker();
      const buffer = await packer.packing(pixelMap, { format: 'image/png', quality: 100 });
      const fileName = newAttachmentName(this.appContext, MIME_TYPE_SKETCH, null, Date.now());
      const file = fileIo.openSync(attachmentPath(this.appContext, fileName),
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(file.fd, buffer);
      } finally {
        fileIo.closeSync(file);
      }
      const note = await noteById(this.noteId);
      if (note !== null) {
        let attachment = new Attachment();
        attachment.id = this.attachmentId === 0 ? Date.now() : this.attachmentId;
        attachment.uriPath = fileName;
        attachment.mimeType = MIME_TYPE_SKETCH;
        attachment.size = buffer.byteLength;
        if (this.attachmentId === 0) {
          note.addAttachment(attachment);
        } else {
          const existing = note.attachments.find((candidate: Attachment) => candidate.id === this.attachmentId);
          if (existing !== undefined) {
            attachment.name = existing.name;
          }
          note.attachments = replaceAttachment(note.attachments, attachment);
        }
        await saveNote(this.appContext, note, true);
      }
      this.getUIContext().getRouter().back();
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.error_saving_attachments') });
    }
  }
}

class SketchParams {
  noteId?: number = undefined;
  attachmentId?: number = undefined;
}
