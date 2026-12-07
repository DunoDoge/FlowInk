import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Attachment, MIME_TYPE_FILES, MIME_TYPE_IMAGE, MIME_TYPE_VIDEO, Note } from 'domain';
import {
  AppLinkKind,
  ShortcutAction,
  attachmentForSharedFile,
  noteFromSharedText,
  parseAppLink,
  sharePayload,
  shortcutOf,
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
  });
}
