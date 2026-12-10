import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Attachment, MIME_TYPE_FILES, MIME_TYPE_IMAGE, MIME_TYPE_VIDEO, Note } from 'domain';
import {
  AppLinkKind,
  ShortcutAction,
  UTD_AUDIO,
  UTD_FILE,
  UTD_IMAGE,
  UTD_TEXT,
  UTD_VIDEO,
  attachmentForSharedFile,
  noteFromSharedText,
  parseAppLink,
  sharePayload,
  shareRecords,
  shortcutOf,
  utdOfMimeType,
} from '../../main/ets/model/ShareRules';

/** 分享与系统入口的规则（任务组 10）。 */
export default function shareRulesTest() {
  describe('ShareRulesTest', () => {
    it('sharesTitleContentAndAttachments', 0, () => {
      const note = new Note();
      note.title = '标题';
      note.content = '正文';
      note.addAttachment(new Attachment(1, 'a.jpg', MIME_TYPE_IMAGE));
      const payload = sharePayload(note, true);
      ok(payload.shareable, '可以分享');
      eq(payload.text, '标题\n\n正文', '标题与正文');
      eq(payload.attachments.join(','), 'a.jpg', '附件');
    });

    it('refusesEmptyAndUnverifiedLockedNotes', 0, () => {
      ok(!sharePayload(new Note(), true).shareable, '空笔记不能分享');
      const locked = new Note();
      locked.title = '标题';
      locked.locked = true;
      ok(!sharePayload(locked, false).shareable, '锁定未验证不能分享');
      ok(sharePayload(locked, true).shareable, '验证后可以分享');
    });

    it('buildsANoteFromSharedText', 0, () => {
      const note = noteFromSharedText('主题', '内容');
      eq(note.title, '主题', '标题来自主题');
      eq(note.content, '内容', '正文来自文字');
      const onlySubject = noteFromSharedText('只有主题', '');
      eq(onlySubject.title, '', '只有主题时不放标题');
      eq(onlySubject.content, '只有主题', '主题放进正文');
    });

    it('classifiesSharedFiles', 0, () => {
      eq(attachmentForSharedFile('a.JPG', 10).mimeType, MIME_TYPE_IMAGE, '图片按扩展名识别');
      eq(attachmentForSharedFile('b.mp4', 20).mimeType, MIME_TYPE_VIDEO, '视频');
      eq(attachmentForSharedFile('c.pdf', 30).mimeType, MIME_TYPE_FILES, '其他按文件');
      eq(attachmentForSharedFile('c.pdf', 30).size, 30, '带上大小');
    });

    it('parsesAppLinks', 0, () => {
      const note = parseAppLink('flowink://note/1700000000000');
      eq(note.kind, AppLinkKind.Note, '打开笔记');
      eq(note.noteId, 1700000000000, '笔记标识');
      const tag = parseAppLink('flowink://tag/%23work');
      eq(tag.kind, AppLinkKind.Tag, '标签筛选');
      eq(tag.tag, '#work', '标签带上 #');
      ok(parseAppLink('flowink://note/abc').kind === AppLinkKind.None, '标识不是数字');
      ok(parseAppLink('https://example.com').kind === AppLinkKind.None, '不是应用链接');
    });

    it('mapsShortcutActions', 0, () => {
      eq(shortcutOf(null, 'newNote'), ShortcutAction.NewNote, '新建笔记');
      eq(shortcutOf('takePhoto', null), ShortcutAction.TakePhoto, '拍照笔记');
      eq(shortcutOf('other', null), ShortcutAction.None, '其他动作');
      eq(shortcutOf(null, null), ShortcutAction.None, '没有动作');
    });

    it('mapsMimeTypesToUniformTypeDescriptors', 0, () => {
      eq(utdOfMimeType(MIME_TYPE_IMAGE), UTD_IMAGE, '图片');
      eq(utdOfMimeType(MIME_TYPE_VIDEO), UTD_VIDEO, '视频');
      eq(utdOfMimeType('audio/amr'), UTD_AUDIO, '音频');
      eq(utdOfMimeType(MIME_TYPE_FILES), UTD_FILE, '通用文件');
    });

    it('buildsOnePlainTextRecordForATextNote', 0, () => {
      // 任务 4.1：文本记录携带标题与明文正文
      const note = new Note();
      note.title = '标题';
      note.content = '明文正文';
      const records = shareRecords(note, true, (path: string) => `file://${path}`);
      eq(records.length, 1, '只有文本记录');
      eq(records[0].utd, UTD_TEXT, '文本 UTD');
      eq(records[0].title, '标题', '标题');
      eq(records[0].content, '明文正文', '明文正文');
      eq(records[0].uri, '', '文本记录没有文件 URI');
    });

    it('carriesEveryAttachmentInTheSameShare', 0, () => {
      // 任务 4.1：多附件时每个附件一条 UTD + 文件 URI
      const note = new Note();
      note.title = '标题';
      note.content = '正文';
      note.addAttachment(new Attachment(1, 'a.jpg', MIME_TYPE_IMAGE));
      note.addAttachment(new Attachment(2, 'b.mp4', MIME_TYPE_VIDEO));
      note.addAttachment(new Attachment(3, 'c.pdf', MIME_TYPE_FILES));
      const records = shareRecords(note, true, (path: string) => `file://docs/${path}`);
      eq(records.length, 4, '一条文本加三个附件');
      eq(records[0].utd, UTD_TEXT, '第一条是文本');
      eq(records[1].utd, UTD_IMAGE, '图片');
      eq(records[1].uri, 'file://docs/a.jpg', '文件 URI');
      eq(records[2].utd, UTD_VIDEO, '视频');
      eq(records[3].utd, UTD_FILE, '文件');
      ok(!records.some((record) => record.content.includes('ENC1')), '附件记录不带正文');
    });

    it('refusesEmptyAndUnverifiedLockedNotes', 0, () => {
      const uriOf = (path: string): string => `file://${path}`;
      eq(shareRecords(new Note(), true, uriOf).length, 0, '空笔记不产生记录');
      const locked = new Note();
      locked.title = '标题';
      locked.content = 'ENC1:abcdef';
      locked.locked = true;
      eq(shareRecords(locked, false, uriOf).length, 0, '锁定未验证不产生记录');
    });

    it('neverSharesCiphertextEvenIfVerified', 0, () => {
      // spec `note-sharing`：分享出来的文本必须是明文，不能包含 ENC1
      const locked = new Note();
      locked.title = '标题';
      locked.content = 'ENC1:abcdef';
      locked.locked = true;
      const records = shareRecords(locked, true, (path: string) => `file://${path}`);
      eq(records.length, 0, '仍是密文时连文本记录都不生成');
      ok(!records.some((record) => record.content.startsWith('ENC1')), '不分享密文');
    });

    it('sharesPlainTextThatStartsWithTheEnvelopeMarker', 0, () => {
      // ENC1: 只对锁定笔记意味着密文；普通笔记的正文不能被吞掉
      const note = new Note();
      note.title = '标题';
      note.content = 'ENC1:这不是密文';
      const records = shareRecords(note, true, (path: string) => `file://${path}`);
      eq(records.length, 1, '仍然生成文本记录');
      eq(records[0].content, 'ENC1:这不是密文', '正文原样分享');
    });
  });
}
