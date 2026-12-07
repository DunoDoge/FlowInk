import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Attachment, Category, Note } from 'domain';
import { AttachmentRow, CategoryRow, NoteRow } from '../../main/ets/store/Rows';

/** 数据库一行与领域对象之间的转换。 */
export default function rowsTest() {
  describe('RowsTest', () => {
    it('mapsANoteToARowAndBack', 0, () => {
      const note = new Note();
      note.creation = 1700000000000;
      note.lastModification = 1700000500000;
      note.title = '标题';
      note.content = '正文';
      note.archived = true;
      note.trashed = false;
      note.alarm = '1700000900000';
      note.reminderFired = true;
      note.recurrenceRule = 'FREQ=DAILY';
      note.latitude = 45.5;
      note.longitude = 9.2;
      note.address = 'Milano';
      note.locked = true;
      note.checklist = true;
      note.pinned = true;
      note.category = new Category(7, '工作', '说明', '-16777216');

      const row = NoteRow.fromNote(note, true);
      eq(row.creation, note.creation, '主键');
      eq(row.categoryId, 7, '分类只存标识');
      ok(row.dirty, '标为待同步');
      // 查询会把分类的另外三列一起带回来
      row.categoryName = '工作';
      row.categoryDescription = '说明';
      row.categoryColor = '-16777216';

      const restored = row.toNote();
      eq(restored.title, '标题', '标题');
      eq(restored.content, '正文', '正文');
      eq(restored.creation, note.creation, '创建时间');
      eq(restored.lastModification, note.lastModification, '修改时间');
      ok(restored.archived, '归档状态');
      eq(restored.alarm, '1700000900000', '提醒时间');
      ok(restored.reminderFired, '提醒已触发');
      eq(restored.recurrenceRule, 'FREQ=DAILY', '重复规则');
      eq(restored.latitude, 45.5, '纬度');
      eq(restored.longitude, 9.2, '经度');
      eq(restored.address, 'Milano', '地址');
      ok(restored.locked, '锁定状态');
      ok(restored.checklist, '是否清单');
      ok(restored.pinned, '置顶');
      ok(restored.category !== null, '有分类');
      if (restored.category !== null) {
        eq(restored.category.name, '工作', '分类名');
      }
      eq(restored.attachments.length, 0, '附件由调用方补齐');
    });

    it('treatsMissingCategoryAsNoCategory', 0, () => {
      const row = new NoteRow();
      row.creation = 1;
      row.categoryId = null;
      ok(row.toNote().category === null, '没有分类标识就没有分类');
    });

    it('mapsAttachments', 0, () => {
      const attachment = new Attachment(11, '20240115_103045_123.jpeg', 'image/jpeg');
      attachment.name = 'photo.jpg';
      attachment.size = 12345;
      attachment.length = 0;

      const row = AttachmentRow.fromAttachment(attachment, 5);
      eq(row.attachmentId, 11, '附件标识');
      eq(row.noteId, 5, '所属笔记');
      eq(row.uri, '20240115_103045_123.jpeg', '只存文件名');
      eq(row.mimeType, 'image/jpeg', '类别');

      const restored = row.toAttachment();
      eq(restored.id, 11, '还原后的标识');
      eq(restored.uriPath, '20240115_103045_123.jpeg', '还原后的路径');
      eq(restored.name, 'photo.jpg', '显示名');
      eq(restored.size, 12345, '大小');
      eq(restored.noteId, 5, '所属笔记');
    });

    it('mapsCategories', 0, () => {
      const category = new Category(7, '工作', '说明', '-16777216');
      const row = CategoryRow.fromCategory(category);
      eq(row.categoryId, 7, '分类标识');
      eq(row.name, '工作', '名称');
      eq(row.color, '-16777216', '颜色');
      const restored = row.toCategory(3);
      eq(restored.id, 7, '还原后的标识');
      eq(restored.count, 3, '笔记数量来自查询');
      ok(restored.sameAs(category), '与原分类相同');
    });
  });
}
