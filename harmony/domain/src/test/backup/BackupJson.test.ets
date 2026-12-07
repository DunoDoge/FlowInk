import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import { Attachment } from '../../main/ets/note/Attachment';
import { Category } from '../../main/ets/note/Category';
import { Note } from '../../main/ets/note/Note';
import { noteFromJson, noteToJson, parseCategoryColor } from '../../main/ets/backup/BackupJson';
import { JsonKind, jsonDouble, jsonString, parseJson } from '../../main/ets/backup/Json';

/** 安卓版导出的笔记 JSON：字段名与取值范围都照真实数据写。 */
const ANDROID_JSON = '{'
  + '"title":"购物清单",'
  + '"content":"[ ] 牛奶\\n[x] 面包",'
  + '"creation":1700000000000,'
  + '"lastModification":1700000500000,'
  + '"archived":false,'
  + '"trashed":true,'
  + '"alarm":"1700000900000",'
  + '"reminderFired":true,'
  + '"recurrenceRule":"FREQ=WEEKLY;WKST=MO;BYDAY=MO,TH",'
  + '"latitude":45.4642,"longitude":9.19,'
  + '"address":"Piazza del Duomo, Milano",'
  + '"baseCategory":{"id":1700000000001,"name":"工作","description":"","color":"-16777216","count":3},'
  + '"locked":false,'
  + '"checklist":true,'
  + '"attachmentsList":['
  + '{"id":1700000000002,"uriPath":"file:///storage/emulated/0/Android/data/it.feio.android.omninotes.foss/'
  + 'files/20240115_103045_123.jpeg","name":"photo.jpg","size":12345,"length":0,"mime_type":"image/jpeg"},'
  + '{"id":1700000000003,"uriPath":"20240115_103046_456.amr","size":0,"length":65000,"mime_type":"audio/amr"}'
  + '],'
  + '"passwordChecked":true,'
  + '"unknownField":"忽略"'
  + '}';

/**
 * 备份里笔记的 JSON 读写。场景对应 spec `note-backup-migration` 的
 * “导出的笔记文件内容”与“导入时的字段兼容”。
 */
export default function backupJsonTest() {
  describe('BackupJsonTest', () => {
    it('writesTheAndroidFieldNames', 0, () => {
      // spec：JSON 文件含有 title、content、creation、lastModification、alarm、recurrenceRule、baseCategory
      const note = new Note();
      note.title = '标题';
      note.content = '正文';
      note.creation = 1700000000000;
      note.lastModification = 1700000500000;
      note.alarm = '1700000900000';
      note.recurrenceRule = 'FREQ=DAILY';
      note.category = new Category(1700000000001, '工作', '', '-16777216');

      const json = noteToJson(note);

      for (const field of ['title', 'content', 'creation', 'lastModification', 'alarm', 'recurrenceRule',
        'baseCategory', 'attachmentsList', 'archived', 'trashed', 'reminderFired', 'locked', 'checklist']) {
        ok(json.includes(`"${field}":`), `含有字段 ${field}`);
      }
      ok(json.includes('"mime_type"') === false, '没有附件时不写附件字段');
      ok(json.includes('"alarm":"1700000900000"'), '提醒时间是字符串');
      ok(json.includes('"baseCategory":{"id":1700000000001,"name":"工作"'), '分类字段与安卓版一致');
    });

    it('omitsEmptyValues', 0, () => {
      const note = new Note();
      note.title = 'title';
      const json = noteToJson(note);
      ok(!json.includes('"creation"'), '没有创建时间时不写');
      ok(!json.includes('"alarm"'), '没有提醒时不写');
      ok(!json.includes('"baseCategory"'), '没有分类时不写');
      ok(!json.includes('"latitude"'), '没有位置时不写');
      ok(json.includes('"attachmentsList":[]'), '附件列表始终写出');
    });

    it('readsAndroidJson', 0, () => {
      const note = noteFromJson(ANDROID_JSON);
      ok(note !== null, '解析成功');
      const parsed = note as Note;
      eq(parsed.title, '购物清单', '标题');
      eq(parsed.content, '[ ] 牛奶\n[x] 面包', '正文里的换行');
      eq(parsed.creation, 1700000000000, '创建时间');
      eq(parsed.lastModification, 1700000500000, '修改时间');
      ok(!parsed.archived, '归档状态');
      ok(parsed.trashed, '回收站状态');
      eq(parsed.alarm, '1700000900000', '提醒时间是字符串');
      ok(parsed.reminderFired, '提醒已触发');
      eq(parsed.recurrenceRule, 'FREQ=WEEKLY;WKST=MO;BYDAY=MO,TH', '重复规则');
      eq(parsed.latitude, 45.4642, '纬度');
      eq(parsed.longitude, 9.19, '经度');
      eq(parsed.address, 'Piazza del Duomo, Milano', '地址');
      ok(!parsed.locked, '锁定状态');
      ok(parsed.checklist, '是否清单');
      ok(parsed.passwordChecked === true, '密码已验证');
    });

    it('readsTheCategory', 0, () => {
      const note = noteFromJson(ANDROID_JSON) as Note;
      ok(note.category !== null, '有分类');
      const category = note.category as Category;
      eq(category.id, 1700000000001, '分类标识');
      eq(category.name, '工作', '分类名');
      eq(category.color, '-16777216', '颜色原样保留');
      eq(category.count, 3, '分类下的笔记数');
      eq(parseCategoryColor(category.color), -16777216, '带符号的十进制颜色');
    });

    it('readsTheAttachments', 0, () => {
      const note = noteFromJson(ANDROID_JSON) as Note;
      eq(note.attachments.length, 2, '附件数量');
      eq(note.attachments[0].id, 1700000000002, '附件标识');
      eq(note.attachments[0].uriPath, '20240115_103045_123.jpeg', '只保留文件名');
      eq(note.attachments[0].name, 'photo.jpg', '附件显示名');
      eq(note.attachments[0].size, 12345, '文件大小');
      eq(note.attachments[0].mimeType, 'image/jpeg', '附件类别字段 mime_type');
      eq(note.attachments[1].uriPath, '20240115_103046_456.amr', '裸文件名原样保留');
      eq(note.attachments[1].length, 65000, '录音时长');
      eq(note.attachments[1].mimeType, 'audio/amr', '录音类别');
    });

    it('roundTripsThroughJson', 0, () => {
      const note = new Note();
      note.title = '带"引号"与\\反斜杠';
      note.content = '第一行\n第二行\t制表符 😀';
      note.creation = 1700000000123;
      note.lastModification = 1700000000456;
      note.archived = true;
      note.trashed = false;
      note.alarm = '1700000900000';
      note.reminderFired = false;
      note.recurrenceRule = 'FREQ=MONTHLY';
      note.latitude = 0;
      note.longitude = -122.4194;
      note.address = 'San Francisco';
      note.locked = true;
      note.checklist = true;
      note.category = new Category(7, '分类', '说明', '#FF5722');
      note.category.count = 2;
      note.addAttachment(new Attachment(11, 'a.jpg', 'image/jpeg'));
      note.attachments[0].size = 10;
      note.attachments[0].length = 20;

      const restored = noteFromJson(noteToJson(note));

      ok(restored !== null, '往返后可以解析');
      const copy = restored as Note;
      eq(copy.title, note.title, '标题里的引号与反斜杠');
      eq(copy.content, note.content, '正文里的换行与 emoji');
      eq(copy.creation, note.creation, '创建时间');
      eq(copy.lastModification, note.lastModification, '修改时间');
      ok(copy.archived && !copy.trashed, '归档与回收站');
      eq(copy.alarm, note.alarm, '提醒时间');
      ok(!copy.reminderFired, '提醒是否已触发');
      eq(copy.recurrenceRule, note.recurrenceRule, '重复规则');
      eq(copy.latitude, 0, '纬度 0 也要保留');
      eq(copy.longitude, note.longitude, '经度');
      eq(copy.address, note.address, '地址');
      ok(copy.locked, '锁定状态');
      ok(copy.checklist, '是否清单');
      ok(copy.sameAttachments(note), '附件');
    });

    it('toleratesGsonTypeCoercion', 0, () => {
      // Gson 允许用字符串写数字、用字符串写布尔值
      const json = '{"title":123,"creation":"1700000000000","latitude":"45.5",'
        + '"archived":"true","trashed":"1","locked":0,"checklist":false}';
      const note = noteFromJson(json) as Note;
      eq(note.title, '123', '数字当作标题');
      eq(note.creation, 1700000000000, '数字字符串当作创建时间');
      eq(note.latitude, 45.5, '数字字符串当作纬度');
      ok(note.archived, '字符串 "true"');
      ok(note.trashed, '字符串 "1"');
      ok(!note.locked, '数字 0');
      ok(!note.checklist, 'false');
    });

    it('fillsDefaultsForMissingFields', 0, () => {
      const note = noteFromJson('{}') as Note;
      eq(note.title, '', '没有标题时为空字符串');
      eq(note.content, '', '没有正文时为空字符串');
      ok(note.creation === null, '没有创建时间');
      ok(note.alarm === null, '没有提醒');
      ok(note.category === null, '没有分类');
      eq(note.attachments.length, 0, '没有附件');
      ok(!note.locked && !note.checklist && !note.archived && !note.trashed, '状态都是否');
    });

    it('rejectsMalformedJson', 0, () => {
      ok(noteFromJson('') === null, '空字符串');
      ok(noteFromJson('not json') === null, '不是 JSON');
      ok(noteFromJson('{"title":"x"') === null, '括号没闭合');
      ok(noteFromJson('[]') === null, '不是对象');
      ok(noteFromJson('{"title":"x"} extra') === null, '多余的内容');
    });

    it('ignoresUnknownFields', 0, () => {
      const note = noteFromJson('{"title":"t","pinned":true,"something":{"a":[1,2,3]}}') as Note;
      eq(note.title, 't', '已知字段照常读取');
    });

    it('parsesLegacyCategoryColors', 0, () => {
      // spec `note-backup-migration`“旧版颜色格式”
      eq(parseCategoryColor('#FF5722'), 0xffff5722 | 0, '#RRGGBB 补上不透明');
      eq(parseCategoryColor('#80FF5722'), 0x80ff5722 | 0, '#AARRGGBB 原样');
      eq(parseCategoryColor('-16777216'), -16777216, '带符号的十进制');
      eq(parseCategoryColor('16777216'), 16777216, '不带符号的十进制');
      ok(parseCategoryColor(null) === null, '没有颜色');
      ok(parseCategoryColor('red') === null, '认不出来');
    });

    it('parsesJsonValues', 0, () => {
      const value = parseJson('{"n":1,"b":[true,null,"x"],"c":{"d":-2.5}}');
      ok(value !== null, '解析成功');
      eq(value?.kind, JsonKind.Object, '对象');
      eq(value?.get('n')?.numberValue, 1, '数字');
      eq(value?.get('b')?.items.length, 3, '数组');
      eq(value?.get('b')?.items[2].stringValue, 'x', '数组里的字符串');
      eq(value?.get('c')?.get('d')?.numberValue, -2.5, '嵌套对象');
      eq(parseJson('"\\u4e2d\\n"')?.stringValue, '中\n', '字符串转义');
      eq(parseJson('true')?.booleanValue, true, '布尔值');
      eq(parseJson('null')?.kind, JsonKind.Null, '空值');
      ok(parseJson('{"a":1,}') === null, '多余的逗号');
      ok(parseJson('{"a"}') === null, '缺少值');
    });

    it('escapesStringsLikeGson', 0, () => {
      eq(jsonString('a"b\\c'), '"a\\"b\\\\c"', '引号与反斜杠');
      eq(jsonString('a\nb\tc'), '"a\\nb\\tc"', '换行与制表符');
      eq(jsonString('\u0001'), '"\\u0001"', '控制字符');
      eq(jsonString('中文😀'), '"中文😀"', '中文与 emoji 原样写出');
      eq(jsonDouble(1), '1.0', '整数形式的小数');
      eq(jsonDouble(1.5), '1.5', '小数');
    });
  });
}
