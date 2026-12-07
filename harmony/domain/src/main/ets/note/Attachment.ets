/** 附件的类别在安卓版用 MIME 类型表示，鸿蒙版沿用同样的取值，保证备份互通。 */
export const MIME_TYPE_IMAGE: string = 'image/jpeg';
export const MIME_TYPE_AUDIO: string = 'audio/amr';
export const MIME_TYPE_VIDEO: string = 'video/mp4';
export const MIME_TYPE_SKETCH: string = 'image/png';
export const MIME_TYPE_FILES: string = 'file/*';

export const MIME_TYPE_IMAGE_EXT: string = '.jpeg';
export const MIME_TYPE_AUDIO_EXT: string = '.amr';
export const MIME_TYPE_VIDEO_EXT: string = '.mp4';
export const MIME_TYPE_SKETCH_EXT: string = '.png';
export const MIME_TYPE_CONTACT_EXT: string = '.vcf';

/**
 * 笔记的一条附件。
 * 与安卓版的差别：uriPath 只存附件目录内的文件名，不再存绝对路径；备份时再拼回安卓期待的形式。
 */
export class Attachment {
  /** 标识。安卓版用创建时刻的毫秒时间戳。 */
  id: number | null = null;
  uriPath: string = '';
  name: string | null = null;
  size: number = 0;
  /** 录音与视频的时长，毫秒。 */
  length: number = 0;
  mimeType: string = '';
  noteId: number | null = null;

  constructor(id: number | null = null, uriPath: string = '', mimeType: string = '') {
    this.id = id;
    this.uriPath = uriPath;
    this.mimeType = mimeType;
  }

  copy(): Attachment {
    const attachment = new Attachment(this.id, this.uriPath, this.mimeType);
    attachment.name = this.name;
    attachment.size = this.size;
    attachment.length = this.length;
    attachment.noteId = this.noteId;
    return attachment;
  }

  /** 文件名：路径的最后一段。备份靠它在笔记与附件文件之间建立关联。 */
  fileName(): string {
    const separator = this.uriPath.lastIndexOf('/');
    return separator < 0 ? this.uriPath : this.uriPath.substring(separator + 1);
  }

  /**
   * 是否与另一条附件是同一条。安卓版用对象相等（即同一个实例），
   * 这里放宽为标识相同：经过序列化再恢复的副本是不同的实例，但标识不变。
   * 没有标识的附件仍然按实例比较。
   */
  sameAs(other: Attachment | null): boolean {
    if (other === null) {
      return false;
    }
    if (this.id === null || other.id === null) {
      return this === other;
    }
    return this.id === other.id;
  }
}

/** 列表里是否已有这条附件，判据同 Attachment.sameAs。 */
export function containsAttachment(attachments: Attachment[], candidate: Attachment): boolean {
  return attachments.some((attachment) => attachment.sameAs(candidate));
}

/** 当前列表里有哪些是已保存列表中没有的（本次新增的附件）。 */
export function getAddedAttachments(saved: Attachment[], current: Attachment[]): Attachment[] {
  return current.filter((attachment) => !containsAttachment(saved, attachment));
}
