/**
 * 安卓版导出的备份样本（任务 12.1）。字段名与取值范围照真实数据写，
 * 覆盖：普通笔记、清单、归档、回收站、提醒与重复规则、五类附件、锁定笔记、
 * 二次加密的锁定笔记、缺失附件、旧版颜色。样本只用于测试，不随应用发布。
 */
export class BackupSample {
  /** 样本名，与文件名一致（13 位标识.json）。 */
  name: string = '';
  /** JSON 内容。 */
  json: string = '';
  /** 说明。 */
  description: string = '';

  constructor(name: string = '', json: string = '', description: string = '') {
    this.name = name;
    this.json = json;
    this.description = description;
  }
}

/** 安卓版 SecurityTest 的密码；锁定样本用它加密。 */
export const SAMPLE_PASSWORD: string = '12345uselessPasswords';

const ORDINARY = '{'
  + '"title":"普通笔记","content":"第一行\n第二行",'
  + '"creation":1700000000001,"lastModification":1700000000100,'
  + '"archived":false,"trashed":false,'
  + '"baseCategory":{"id":1700000000100,"name":"工作","description":"","color":"-16777216","count":0},'
  + '"locked":false,"checklist":false,"attachmentsList":[]}';

const CHECKLIST = '{'
  + '"title":"购物清单","content":"[ ] 牛奶\n[x] 面包\n[ ] 鸡蛋",'
  + '"creation":1700000000002,"lastModification":1700000000200,'
  + '"checklist":true,"locked":false,"attachmentsList":[]}';

const ARCHIVED = '{"title":"归档的笔记","content":"","creation":1700000000003,'
  + '"lastModification":1700000000300,"archived":true,"trashed":false,'
  + '"locked":false,"checklist":false,"attachmentsList":[]}';

const TRASHED = '{"title":"回收站里的笔记","content":"","creation":1700000000004,'
  + '"lastModification":1700000000400,"archived":false,"trashed":true,'
  + '"locked":false,"checklist":false,"attachmentsList":[]}';

const REMINDER = '{'
  + '"title":"带提醒的笔记","content":"记得开会",'
  + '"creation":1700000000005,"lastModification":1700000000500,'
  + '"alarm":"1700000900000","reminderFired":false,'
  + '"recurrenceRule":"FREQ=WEEKLY;WKST=MO;BYDAY=MO,TH",'
  + '"latitude":45.4642,"longitude":9.19,"address":"Piazza del Duomo",'
  + '"baseCategory":{"id":1700000000100,"name":"工作","description":"","color":"-16777216","count":0},'
  + '"locked":false,"checklist":false,'
  + '"attachmentsList":['
  + '{"id":1700000001001,"uriPath":"file:///storage/emulated/0/Android/data/it.feio.android.omninotes.foss/files/20240115_103045_123.jpeg","name":"photo.jpg","size":12345,"length":0,"mime_type":"image/jpeg"},'
  + '{"id":1700000001002,"uriPath":"20240115_103046_456.amr","size":0,"length":65000,"mime_type":"audio/amr"},'
  + '{"id":1700000001003,"uriPath":"20240115_103047_789.mp4","size":54321,"length":12000,"mime_type":"video/mp4"},'
  + '{"id":1700000001004,"uriPath":"20240115_103048_012.png","size":2048,"length":0,"mime_type":"image/png"},'
  + '{"id":1700000001005,"uriPath":"20240115_103049_345.pdf","size":999,"length":0,"mime_type":"file/*"}'
  + ']}';

/** 锁定样本：正文是安卓 DES 加密后的 Base64（密码见 SAMPLE_PASSWORD）。 */
const LOCKED = '{'
  + '"title":"锁定笔记","content":"WKgeYOQsWwHmOLMd4irZX5cKYcf22bfRK0YxoqRWYqUSg2rhP7c4yfNnR+FiahxI\n",'
  + '"creation":1700000000006,"lastModification":1700000000600,'
  + '"locked":true,"checklist":false,"attachmentsList":[]}';

/** 二次加密样本：对上面的密文再加密一次。 */
const DOUBLE_ENCRYPTED = '{'
  + '"title":"二次加密的笔记","content":"at9m+LUWetSZ6mZhinj5SZlQQ6PyAWWuPVv2xcQ2YMGpj+9SonHSWRHIB8AX20Oc8loUs7vFzbtr\nMHqnDo0ao6xxjc++2AVG\n",'
  + '"creation":1700000000007,"lastModification":1700000000700,'
  + '"locked":true,"checklist":false,"attachmentsList":[]}';

const MISSING_ATTACHMENT = '{'
  + '"title":"缺附件的笔记","content":"","creation":1700000000008,'
  + '"lastModification":1700000000800,"locked":false,"checklist":false,'
  + '"attachmentsList":[{"id":1700000001006,"uriPath":"20240115_103050_678.jpeg","size":1024,"length":0,"mime_type":"image/jpeg"}]}';

const LEGACY_COLOR = '{'
  + '"title":"旧版颜色的笔记","content":"","creation":1700000000009,'
  + '"lastModification":1700000000900,"locked":false,"checklist":false,'
  + '"baseCategory":{"id":1700000000200,"name":"旧分类","description":"","color":"#FF5722","count":0},'
  + '"attachmentsList":[]}';

export const BACKUP_SAMPLES: BackupSample[] = [
  new BackupSample('1700000000001.json', ORDINARY, '普通笔记，带分类'),
  new BackupSample('1700000000002.json', CHECKLIST, '清单笔记'),
  new BackupSample('1700000000003.json', ARCHIVED, '归档笔记'),
  new BackupSample('1700000000004.json', TRASHED, '回收站笔记'),
  new BackupSample('1700000000005.json', REMINDER, '带提醒、重复规则、位置与五类附件'),
  new BackupSample('1700000000006.json', LOCKED, '锁定笔记，正文为安卓 DES 密文'),
  new BackupSample('1700000000007.json', DOUBLE_ENCRYPTED, '二次加密的锁定笔记'),
  new BackupSample('1700000000008.json', MISSING_ATTACHMENT, '引用了一个备份里没有的附件'),
  new BackupSample('1700000000009.json', LEGACY_COLOR, '旧版 #RRGGBB 颜色'),
];
