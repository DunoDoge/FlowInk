import { common } from '@kit.AbilityKit';
import { componentSnapshot } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import { hsvHex } from '../model/ColorRules';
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
  @Local erasing: boolean = false;
  @Local canUndo: boolean = false;
  @Local canRedo: boolean = false;
  @Local penPanelVisible: boolean = false;
  @Local eraserPanelVisible: boolean = false;
  @Local penWidth: number = 4;
  @Local eraserWidth: number = 24;
  /** 取色器状态：色相、饱和度、明度与不透明度（对应安卓 HoloColorPicker + OpacityBar）。 */
  @Local penHue: number = 0;
  @Local penSaturation: number = 1;
  @Local penValue: number = 0;
  @Local penAlpha: number = 1;
  private undoStack: ImageData[] = [];
  private redoStack: ImageData[] = [];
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
    this.applyPen();
    this.ready = true;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.sketch'),
        showBack: true,
        onBack: () => {
          this.save();
        },
      })

      if (this.ready) {
        Row() {
          Row() {
            Image($r('app.media.sketch_pen'))
              .width(30)
              .height(30)
              .objectFit(ImageFit.Contain)
              .opacity(this.erasing ? 0.4 : 1)
          }
          .layoutWeight(1)
          .height(40)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            if (this.erasing) {
              this.erasing = false;
              this.eraserPanelVisible = false;
              this.applyPen();
            } else {
              this.penPanelVisible = !this.penPanelVisible;
            }
          })
          .bindPopup(this.penPanelVisible, {
            builder: this.penPanel,
            placement: Placement.Bottom,
            enableArrow: false,
            autoCancel: true,
            onStateChange: (event) => {
              if (!event.isVisible) {
                this.penPanelVisible = false;
              }
            },
          })
          Row() {
            Image($r('app.media.sketch_eraser'))
              .width(30)
              .height(30)
              .objectFit(ImageFit.Contain)
              .opacity(this.erasing ? 1 : 0.4)
          }
          .layoutWeight(1)
          .height(40)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            if (!this.erasing) {
              this.erasing = true;
              this.penPanelVisible = false;
              this.applyEraser();
            } else {
              this.eraserPanelVisible = !this.eraserPanelVisible;
            }
          })
          .bindPopup(this.eraserPanelVisible, {
            builder: this.eraserPanel,
            placement: Placement.Bottom,
            enableArrow: false,
            autoCancel: true,
            onStateChange: (event) => {
              if (!event.isVisible) {
                this.eraserPanelVisible = false;
              }
            },
          })
          this.toolIcon($r('app.media.sketch_undo'), this.canUndo ? 1 : 0.4, () => {
            this.undo();
          })
          this.toolIcon($r('app.media.sketch_redo'), this.canRedo ? 1 : 0.4, () => {
            this.redo();
          })
          this.toolIcon($r('app.media.sketch_delete'), 1, () => {
            this.askForErase();
          })
        }
        .width('100%')
        .height(40)
        .backgroundColor(Color.White)

        Canvas(this.context2d)
          .id(this.canvasId)
          .width('100%')
          .layoutWeight(1)
          .backgroundColor(Color.White)
          .onReady(() => {
            this.context2d.clearRect(0, 0, this.context2d.width, this.context2d.height);
            this.drawBase();
          })
          .gesture(
            PanGesture()
              .onActionStart((event: GestureEvent) => {
                this.pushHistory();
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
    }
    .width('100%')
    .height('100%')
  }

  onBackPress(): boolean {
    if (this.ready && this.noteId !== 0) {
      this.save();
      return true;
    }
    return false;
  }

  /** 从已有涂鸦进入时，把原图铺到画布上作为底图（安卓 SketchFragment 的 base）。 */
  private async drawBase(): Promise<void> {
    if (this.appContext === null || this.attachmentId === 0) {
      return;
    }
    const note = await noteById(this.noteId);
    if (note === null) {
      return;
    }
    const existing = note.attachments.find((candidate: Attachment) => candidate.id === this.attachmentId);
    if (existing === undefined) {
      return;
    }
    try {
      const file = fileIo.openSync(attachmentPath(this.appContext, existing.uriPath), fileIo.OpenMode.READ_ONLY);
      try {
        const source = image.createImageSource(file.fd);
        const pixelMap = await source.createPixelMap();
        this.context2d.drawImage(pixelMap, 0, 0, this.context2d.width, this.context2d.height);
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      // 底图读不出来时从空白画布开始
    }
    const snapshot = this.context2d.getImageData(0, 0, this.context2d.width, this.context2d.height);
    this.undoStack.push(snapshot);
    this.canUndo = true;
  }

  @Builder
  toolIcon(icon: Resource, opacity: number, onTap: () => void) {
    Row() {
      Image(icon)
        .width(30)
        .height(30)
        .objectFit(ImageFit.Contain)
        .opacity(opacity)
    }
    .layoutWeight(1)
    .height(40)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      onTap();
    })
  }

  /**
   * 笔面板（popup_sketch_stroke.xml）：笔触大小滑杆、色相条、饱和度条与不透明度条。
   * 与 Canvas 状态实时联动；取值规则近似安卓的 HSV 取色（明度固定为最大）。
   */
  @Builder
  penPanel() {
    Column() {
      Text($r('app.string.stroke'))
        .fontSize(11)
        .fontColor($r('app.color.text_color_lighter'))
        .width('100%')
      Row() {
        Circle({ width: 16, height: 16 })
          .fill(this.penHex())
        Slider({ value: this.penWidth, min: 1, max: 40, step: 1 })
          .layoutWeight(1)
          .trackColor($r('app.color.gray_bg'))
          .selectedColor($r('app.color.colorPrimary'))
          .onChange((value: number) => {
            this.penWidth = value;
            this.applyPen();
          })
      }
      .width('100%')
      .margin({ top: 4 })

      Stack() {
        Row()
          .width('100%')
          .height(18)
          .borderRadius(2)
          .linearGradient({
            direction: GradientDirection.Right,
            colors: [['#FFFF0000', 0.0], ['#FFFFFF00', 0.17], ['#FF00FF00', 0.33], ['#FF00FFFF', 0.5],
              ['#FF0000FF', 0.67], ['#FFFF00FF', 0.83], ['#FFFF0000', 1.0]],
          })
        Slider({ value: this.penHue, min: 0, max: 360, step: 1 })
          .width('100%')
          .trackColor(Color.Transparent)
          .selectedColor(Color.Transparent)
          .blockColor(Color.White)
          .onChange((value: number) => {
            this.penHue = value;
            this.applyPen();
          })
      }
      .width('100%')
      .height(32)
      .margin({ top: 6 })

      Text($r('app.string.saturation'))
        .fontSize(11)
        .fontColor($r('app.color.text_color_lighter'))
        .width('100%')
      Stack() {
        Row()
          .width('100%')
          .height(18)
          .borderRadius(2)
          .linearGradient({
            direction: GradientDirection.Right,
            colors: [['#FFFFFFFF', 0.0], [this.maxHex(), 1.0]],
          })
        Slider({ value: this.penSaturation * 100, min: 0, max: 100, step: 1 })
          .width('100%')
          .trackColor(Color.Transparent)
          .selectedColor(Color.Transparent)
          .blockColor(Color.White)
          .onChange((value: number) => {
            this.penSaturation = value / 100;
            this.applyPen();
          })
      }
      .width('100%')
      .height(32)

      Text($r('app.string.brightness'))
        .fontSize(11)
        .fontColor($r('app.color.text_color_lighter'))
        .width('100%')
      Stack() {
        Row()
          .width('100%')
          .height(18)
          .borderRadius(2)
          .linearGradient({
            direction: GradientDirection.Right,
            colors: [['#FF000000', 0.0], [this.maxHex(), 1.0]],
          })
        Slider({ value: this.penValue * 100, min: 0, max: 100, step: 1 })
          .width('100%')
          .trackColor(Color.Transparent)
          .selectedColor(Color.Transparent)
          .blockColor(Color.White)
          .onChange((value: number) => {
            this.penValue = value / 100;
            this.applyPen();
          })
      }
      .width('100%')
      .height(32)

      Text($r('app.string.opacity'))
        .fontSize(11)
        .fontColor($r('app.color.text_color_lighter'))
        .width('100%')
      Stack() {
        Row()
          .width('100%')
          .height(18)
          .borderRadius(2)
          .linearGradient({
            direction: GradientDirection.Right,
            colors: [['#00' + this.fullHex().slice(1), 0.0], [this.fullHex(), 1.0]],
          })
        Slider({ value: this.penAlpha * 100, min: 0, max: 100, step: 1 })
          .width('100%')
          .trackColor(Color.Transparent)
          .selectedColor(Color.Transparent)
          .blockColor(Color.White)
          .onChange((value: number) => {
            this.penAlpha = value / 100;
            this.applyPen();
          })
      }
      .width('100%')
      .height(32)
    }
    .width(220)
    .padding(16)
    .borderRadius(2)
    .backgroundColor(Color.White)
    .shadow({ radius: 8, color: '#66000000', offsetX: 0, offsetY: 2 })
  }

  /** 橡皮面板（popup_sketch_eraser.xml）：只有笔触大小。 */
  @Builder
  eraserPanel() {
    Column() {
      Text($r('app.string.stroke'))
        .fontSize(11)
        .fontColor($r('app.color.text_color_lighter'))
        .width('100%')
      Row() {
        Circle({ width: 16, height: 16 })
          .fill(Color.White)
          .stroke($r('app.color.text_color_lighter'))
        Slider({ value: this.eraserWidth, min: 4, max: 80, step: 1 })
          .layoutWeight(1)
          .trackColor($r('app.color.gray_bg'))
          .selectedColor($r('app.color.colorPrimary'))
          .onChange((value: number) => {
            this.eraserWidth = value;
            this.applyEraser();
          })
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width(210)
    .padding(16)
    .borderRadius(2)
    .backgroundColor(Color.White)
    .shadow({ radius: 8, color: '#66000000', offsetX: 0, offsetY: 2 })
  }

  /** 当前色相、饱和度与明度的 RGB 形式。 */
  private fullHex(): string {
    return hsvHex(this.penHue, this.penSaturation, this.penValue);
  }

  /** 明度拉满时的颜色，用于渐变条的右端。 */
  private maxHex(): string {
    return hsvHex(this.penHue, this.penSaturation, 1);
  }

  private penHex(): string {
    return this.fullHex();
  }

  /** Canvas 的 rgba 颜色：色相与饱和度取当前值，透明度取不透明度条。 */
  private penStroke(): string {
    const hex = this.fullHex();
    const red = parseInt(hex.slice(1, 3), 16);
    const green = parseInt(hex.slice(3, 5), 16);
    const blue = parseInt(hex.slice(5, 7), 16);
    return `rgba(${red},${green},${blue},${this.penAlpha})`;
  }

  private applyPen(): void {
    this.context2d.lineWidth = this.penWidth;
    this.context2d.strokeStyle = this.penStroke();
    this.context2d.lineCap = 'round';
    this.context2d.lineJoin = 'round';
  }

  /** 画布是白底，橡皮用粗白线擦除。 */
  private applyEraser(): void {
    this.context2d.lineWidth = this.eraserWidth;
    this.context2d.strokeStyle = '#FFFFFF';
    this.context2d.lineCap = 'round';
    this.context2d.lineJoin = 'round';
  }

  private pushHistory(): void {
    const snapshot = this.context2d.getImageData(0, 0, this.context2d.width, this.context2d.height);
    this.undoStack.push(snapshot);
    if (this.undoStack.length > 20) {
      this.undoStack.shift();
    }
    this.redoStack = [];
    this.canUndo = true;
    this.canRedo = false;
  }

  private undo(): void {
    if (this.undoStack.length === 0) {
      return;
    }
    this.redoStack.push(this.context2d.getImageData(0, 0, this.context2d.width, this.context2d.height));
    const previous = this.undoStack.pop();
    if (previous !== undefined) {
      this.context2d.putImageData(previous, 0, 0);
    }
    this.canUndo = this.undoStack.length > 0;
    this.canRedo = true;
  }

  private redo(): void {
    if (this.redoStack.length === 0) {
      return;
    }
    this.undoStack.push(this.context2d.getImageData(0, 0, this.context2d.width, this.context2d.height));
    const next = this.redoStack.pop();
    if (next !== undefined) {
      this.context2d.putImageData(next, 0, 0);
    }
    this.canUndo = true;
    this.canRedo = this.redoStack.length > 0;
  }

  private askForErase(): void {
    this.getUIContext().showAlertDialog({
      message: $r('app.string.erase_sketch'),
      primaryButton: {
        value: $r('app.string.confirm'),
        action: () => {
          this.pushHistory();
          this.context2d.clearRect(0, 0, this.context2d.width, this.context2d.height);
        },
      },
    });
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
        // 安卓版在 onPause 里保存笔记，附件变化算内容变化，会更新修改时间
        note.lastModification = Date.now();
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
