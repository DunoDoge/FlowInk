import { emitter } from '@kit.BasicServicesKit';

/**
 * 数据变更事件。按设计 D3，保存事务提交之后再发出，界面与卡片据此刷新。
 * 与安卓版的 EventBus 作用相同；这里只带变更的种类与笔记标识。
 */

/** 事件名。 */
export const DATA_CHANGED_EVENT: string = 'flowink.data.changed';

export enum DataChangeKind {
  Saved = 0,
  Deleted = 1,
  CategoryChanged = 2,
  Bulk = 3,
}

export class DataChange {
  kind: DataChangeKind = DataChangeKind.Saved;
  /** 相关的笔记标识；批量操作时为空。 */
  noteId: number = 0;

  constructor(kind: DataChangeKind = DataChangeKind.Saved, noteId: number = 0) {
    this.kind = kind;
    this.noteId = noteId;
  }
}

/** 发出数据变更事件。 */
export function notifyDataChanged(change: DataChange): void {
  const data: emitter.EventData = {
    data: {
      'kind': change.kind,
      'noteId': change.noteId,
    },
  };
  emitter.emit(DATA_CHANGED_EVENT, data);
}

/** 订阅数据变更事件。 */
export function onDataChanged(callback: (change: DataChange) => void): void {
  emitter.on(DATA_CHANGED_EVENT, (event: emitter.EventData) => {
    const payload = event.data;
    const kind = payload === undefined ? 0 : Number(payload['kind']);
    const noteId = payload === undefined ? 0 : Number(payload['noteId']);
    callback(new DataChange(kind, noteId));
  });
}

/** 取消订阅。 */
export function offDataChanged(): void {
  emitter.off(DATA_CHANGED_EVENT);
}
