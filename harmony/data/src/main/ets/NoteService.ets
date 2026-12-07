import { common } from '@kit.AbilityKit';
import { Note } from 'domain';
import { deleteAttachmentFiles } from './file/AttachmentStorage';
import { DataChange, DataChangeKind, notifyDataChanged } from './event/DataChange';
import { deleteNote as deleteNoteRow, saveNote as saveNoteRow } from './store/NoteStore';

/**
 * 保存与删除的编排（设计 D3）：先在事务里写库，提交之后再删附件文件、发出数据变更事件。
 * 这样不会出现“事件先到、数据还没落库”的情况；文件删除失败也不影响数据库里已经生效的结果。
 */

/** 保存一条笔记：写库、删除被移除的附件文件、发出事件。 */
export async function saveNote(context: common.Context, note: Note, dirty: boolean): Promise<void> {
  const outcome = await saveNoteRow(note, dirty);
  if (outcome.removedFiles.length > 0) {
    deleteAttachmentFiles(context, outcome.removedFiles);
  }
  notifyDataChanged(new DataChange(DataChangeKind.Saved, note.creation ?? 0));
}

/** 删除一条笔记：删库、删除附件文件、发出事件。 */
export async function deleteNote(context: common.Context, creation: number): Promise<void> {
  const files = await deleteNoteRow(creation);
  if (files.length > 0) {
    deleteAttachmentFiles(context, files);
  }
  notifyDataChanged(new DataChange(DataChangeKind.Deleted, creation));
}
