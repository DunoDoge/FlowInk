import { common } from '@kit.AbilityKit';
import { fileIo, fileUri } from '@kit.CoreFileKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { systemShare } from '@kit.ShareKit';

/**
 * 分享笔记（任务 10.1，本变更任务 4.2）：改用系统分享组件 `@kit.ShareKit`。
 *
 * 用 `systemShare.SharedData` + `ShareController.show(..., BATCH, DETAIL)` 打开系统分享面板，
 * 一次携带明文文本与全部附件；不再用隐式的 `ohos.want.action.sendData` 广播，
 * 因此不会把内容投递给 FlowInk 自身生成重复笔记（入站分享处理保留在 ShareLaunch）。
 *
 * 平台限制：BATCH（多选）模式只接受文件类型的记录，纯文本记录不能与文件混在同一次分享里。
 * 因此带附件时先把文本写进缓存目录的 `.txt` 文件，再与附件一起以文件记录批量分享，
 * 保证同一次面板里同时有明文文本与全部附件。
 */

/** 一条要分享的记录：文本用 content，文件用 uri。由界面层按 `model/ShareRules` 构造。 */
export class ShareRecord {
  utd: string = '';
  title: string = '';
  content: string = '';
  uri: string = '';
}

/** 把沙箱路径转成系统分享需要的文件 URI。 */
export function fileUriOf(path: string): string {
  return fileUri.getUriFromPath(path);
}

function utdOfMimeType(mimeType: string): string {
  if (mimeType.startsWith('image/')) {
    return uniformTypeDescriptor.UniformDataType.IMAGE;
  }
  if (mimeType.startsWith('video/')) {
    return uniformTypeDescriptor.UniformDataType.VIDEO;
  }
  if (mimeType.startsWith('audio/')) {
    return uniformTypeDescriptor.UniformDataType.AUDIO;
  }
  return uniformTypeDescriptor.UniformDataType.FILE;
}

/**
 * 文本记录的正文：标题单独通过 `title` 传递，这里只拼正文，避免接收方看到标题出现两次。
 * 只有标题、没有正文的笔记才退回用标题当正文，否则纯标题笔记无法分享。
 */
function textMessage(records: ShareRecord[]): string {
  const parts: string[] = [];
  for (const record of records) {
    if (record.uri !== '') {
      continue;
    }
    const text = record.content !== '' ? record.content : record.title;
    if (text !== '') {
      parts.push(text);
    }
  }
  return parts.join('\n\n');
}

function textTitle(records: ShareRecord[]): string {
  for (const record of records) {
    if (record.uri === '' && record.title !== '') {
      return record.title;
    }
  }
  return '';
}

function fileRecordsOf(records: ShareRecord[]): systemShare.SharedRecord[] {
  const fileRecords: systemShare.SharedRecord[] = [];
  for (const record of records) {
    if (record.uri === '') {
      continue;
    }
    const fileRecord: systemShare.SharedRecord = {
      utd: record.utd === '' ? uniformTypeDescriptor.UniformDataType.FILE : record.utd,
      uri: record.uri,
    };
    if (record.title !== '') {
      fileRecord.title = record.title;
    }
    fileRecords.push(fileRecord);
  }
  return fileRecords;
}

/** 分享文本的临时文件前缀：下次分享前清掉上一次可能残留的明文。 */
const SHARE_TEXT_PREFIX: string = 'flowink-share-';

/** 清理缓存目录里本模块写过的分享文本，避免锁定笔记的明文长期留在缓存。 */
function cleanupShareTexts(context: common.UIAbilityContext): void {
  try {
    for (const name of fileIo.listFileSync(context.cacheDir)) {
      if (!name.startsWith(SHARE_TEXT_PREFIX)) {
        continue;
      }
      try {
        fileIo.unlinkSync(`${context.cacheDir}/${name}`);
      } catch (error) {
        // 文件已被面板关闭回调删掉时忽略
      }
    }
  } catch (error) {
    // 列目录失败不影响本次分享
  }
}

/** 把文本写进缓存目录的 .txt 文件，返回路径；失败时返回空串。 */
async function writeTextFile(context: common.UIAbilityContext, title: string, text: string): Promise<string> {
  try {
    const safe = title.replace(/[\\/:*?"<>|\s]/g, '_').substring(0, 40);
    const name = safe === '' ? 'note' : safe;
    const path = `${context.cacheDir}/${SHARE_TEXT_PREFIX}${name}-${Date.now()}.txt`;
    const file = fileIo.openSync(path,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, text);
    } finally {
      fileIo.closeSync(file);
    }
    return path;
  } catch (error) {
    return '';
  }
}

async function showPanel(context: common.UIAbilityContext, records: systemShare.SharedRecord[],
  mode: systemShare.SelectionMode, cleanupPath: string = ''): Promise<void> {
  const data = new systemShare.SharedData(records[0]);
  for (let i = 1; i < records.length; i++) {
    data.addRecord(records[i]);
  }
  const controller = new systemShare.ShareController(data);
  if (cleanupPath !== '') {
    controller.on('dismiss', () => {
      // 面板关闭后延迟删除，给接收方留出读取文件的时间；下次分享前还会兜底清理
      setTimeout(() => {
        try {
          fileIo.unlinkSync(cleanupPath);
        } catch (error) {
          // 已被下一次分享的清理删掉时忽略
        }
      }, 60000);
    });
  }
  await controller.show(context, {
    selectionMode: mode,
    previewMode: systemShare.SharePreviewMode.DETAIL,
  });
}

/**
 * 打开系统分享面板，一次分享文本与全部附件。返回是否成功拉起（失败由上层 toast）。
 */
export async function share(context: common.UIAbilityContext, records: ShareRecord[]): Promise<boolean> {
  if (records.length === 0) {
    return false;
  }
  // 上一次分享可能没走到关闭回调，先清掉残留的明文文本
  cleanupShareTexts(context);
  const files = fileRecordsOf(records);
  const text = textMessage(records);
  let textPath = '';
  try {
    if (files.length === 0) {
      if (text === '') {
        return false;
      }
      const textRecord: systemShare.SharedRecord = {
        utd: uniformTypeDescriptor.UniformDataType.PLAIN_TEXT,
        content: text,
      };
      const title = textTitle(records);
      if (title !== '') {
        textRecord.title = title;
      }
      try {
        // 按设计先试批量模式；纯文本记录在部分版本会被拒绝，再退回单选模式打开同一个面板
        await showPanel(context, [textRecord], systemShare.SelectionMode.BATCH);
        return true;
      } catch (error) {
        await showPanel(context, [textRecord], systemShare.SelectionMode.SINGLE);
        return true;
      }
    }
    const batch: systemShare.SharedRecord[] = [];
    const title = textTitle(records);
    if (text !== '') {
      textPath = await writeTextFile(context, title, text);
      if (textPath === '') {
        return false;
      }
      const textFile: systemShare.SharedRecord = {
        utd: uniformTypeDescriptor.UniformDataType.FILE,
        uri: fileUri.getUriFromPath(textPath),
        title: `${title === '' ? 'note' : title}.txt`,
      };
      batch.push(textFile);
    }
    for (const file of files) {
      batch.push(file);
    }
    if (batch.length === 0) {
      return false;
    }
    try {
      await showPanel(context, batch, systemShare.SelectionMode.BATCH, textPath);
      return true;
    } catch (error) {
      // 只有一条文件记录时，部分版本也会拒绝 BATCH，退回单选模式再试
      if (batch.length !== 1) {
        if (textPath !== '') {
          try {
            fileIo.unlinkSync(textPath);
          } catch (cleanupError) {
            // 文件可能已被关闭回调删除
          }
        }
        return false;
      }
      await showPanel(context, batch, systemShare.SelectionMode.SINGLE, textPath);
      return true;
    }
  } catch (error) {
    // 拉起面板失败时不再需要临时明文文件
    if (textPath !== '') {
      try {
        fileIo.unlinkSync(textPath);
      } catch (cleanupError) {
        // 文件可能已被关闭回调删除
      }
    }
    return false;
  }
}

/** 分享一个文件（附件操作菜单里的“分享”）；走同一个系统分享面板。 */
export async function shareFile(context: common.UIAbilityContext, path: string, mimeType: string): Promise<boolean> {
  try {
    const record = new ShareRecord();
    record.utd = utdOfMimeType(mimeType);
    record.uri = fileUri.getUriFromPath(path);
    return await share(context, [record]);
  } catch (error) {
    return false;
  }
}
