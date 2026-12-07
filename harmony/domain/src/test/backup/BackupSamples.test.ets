import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { noteFromJson, parseCategoryColor } from '../../main/ets/backup/BackupJson';
import { decrypt, isEncrypted } from '../../main/ets/backup/AndroidCrypto';
import { BACKUP_SAMPLES, SAMPLE_PASSWORD } from './BackupSamples';

/**
 * 固定样本集（任务 12.1）：安卓版导出的备份 JSON 都能按字段兼容的规则读出来。
 * 样本内容见 docs/backup-samples.md。
 */
export default function backupSamplesTest() {
  describe('BackupSamplesTest', () => {
    it('readsEverySample', 0, () => {
      eq(BACKUP_SAMPLES.length, 9, '九个样本');
      for (const sample of BACKUP_SAMPLES) {
        const note = noteFromJson(sample.json);
        ok(note !== null, `样本可以解析：${sample.name}`);
        ok(note !== null && note.creation !== null, `样本有标识：${sample.name}`);
      }
    });

    it('readsChecklistsAndStates', 0, () => {
      const checklist = noteFromJson(BACKUP_SAMPLES[1].json);
      ok(checklist?.checklist === true, '清单标记');
      eq(checklist?.content, '[ ] 牛奶\n[x] 面包\n[ ] 鸡蛋', '清单正文保持原样');
      ok(noteFromJson(BACKUP_SAMPLES[2].json)?.archived === true, '归档状态');
      ok(noteFromJson(BACKUP_SAMPLES[3].json)?.trashed === true, '回收站状态');
    });

    it('readsReminderLocationAndAllFiveAttachmentKinds', 0, () => {
      const note = noteFromJson(BACKUP_SAMPLES[4].json);
      eq(note?.alarm, '1700000900000', '提醒时间是字符串');
      eq(note?.recurrenceRule, 'FREQ=WEEKLY;WKST=MO;BYDAY=MO,TH', '重复规则');
      eq(note?.latitude, 45.4642, '纬度');
      eq(note?.address, 'Piazza del Duomo', '地址');
      eq(note?.attachments.length, 5, '五个附件');
      eq(note?.attachments[0].uriPath, '20240115_103045_123.jpeg', '完整 URI 只保留文件名');
      eq(note?.attachments[1].mimeType, 'audio/amr', '录音的 mime_type');
      eq(note?.attachments[3].mimeType, 'image/png', '涂鸦');
      eq(note?.attachments[4].mimeType, 'file/*', '文件');
    });

    it('decryptsTheLockedSampleWithTheAndroidRules', 0, () => {
      // 锁定样本的正文是安卓 DES 密文，用样本密码能解出原文
      const note = noteFromJson(BACKUP_SAMPLES[5].json);
      ok(note?.locked === true, '标记为锁定');
      const plain = decrypt(note?.content ?? '', SAMPLE_PASSWORD);
      eq(plain, 'Today is a - good - day to test useless things!', '按安卓规则解密');
      ok(isEncrypted(note?.content ?? '', SAMPLE_PASSWORD), '密文可以被识别');
    });

    it('distinguishesDoubleEncryptedContent', 0, () => {
      // 二次加密的样本：第一次解密后仍然像密文，需要再解一次（导入时的处理）
      const note = noteFromJson(BACKUP_SAMPLES[6].json);
      ok(note?.locked === true, '标记为锁定');
      const once = decrypt(note?.content ?? '', SAMPLE_PASSWORD);
      ok(once !== (note?.content ?? ''), '第一次解密改变了内容');
      ok(isEncrypted(once, SAMPLE_PASSWORD), '第一次解密后仍是密文');
      eq(isEncrypted(note?.content ?? '', SAMPLE_PASSWORD), true, '原内容也是密文');
      const twice = decrypt(once, SAMPLE_PASSWORD);
      eq(twice, 'Today is a - good - day to test useless things!', '再解一次得到明文');
    });

    it('readsLegacyCategoryColors', 0, () => {
      const note = noteFromJson(BACKUP_SAMPLES[8].json);
      eq(note?.category?.color, '#FF5722', '颜色原样保留');
      eq(parseCategoryColor('#FF5722'), 0xffff5722 | 0, '转换成 ARGB');
    });
  });
}
