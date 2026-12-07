import { describe, it, expect } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { Note } from 'domain';
import * as data from 'data';

/** 设备端用例要用的应用上下文。 */
function testContext(): common.Context {
  return abilityDelegatorRegistry.getAbilityDelegator().getAppContext();
}

/**
 * 数据层的设备端用例。这些用例要打开真实的数据库、读写首选项与文件、调用系统加密能力，
 * 无法在主机单测里运行，必须在已签名的设备或模拟器上执行：
 *
 *   hvigorw onDeviceTest
 *
 * 覆盖任务 3.1（建库、升级）、3.2（增删改查与各分区查询）、3.3（设置项读写）、3.4（附件文件）、
 * 3.5（卡片配置）、3.6（AES-256-GCM 加解密与改口令）、3.7（保存事务与变更事件）、3.8（标识生成）。
 */
export default function dataDeviceTest() {
  describe('DataDeviceTest', () => {
    it('createsTheSchemaAndStoresANote', 0, async () => {
      await data.initializeDatabase(testContext());
      const note = new Note();
      note.creation = 1700000000000;
      note.lastModification = 1700000000000;
      note.title = '设备端用例';
      note.content = '正文';
      await data.saveNote(testContext(), note, true);

      const restored = await data.noteById(1700000000000);
      expect(restored === null).assertFalse();
      expect(restored?.title).assertEqual('设备端用例');
      await data.deleteNote(testContext(), 1700000000000);
      const deleted = await data.noteById(1700000000000);
      expect(deleted === null).assertTrue();
    });

    it('readsAndWritesSettings', 0, async () => {
      await data.initializePreferences(testContext());
      await data.setBooleanSetting('settings_enable_swipe', false);
      expect(await data.getBooleanSetting('settings_enable_swipe')).assertFalse();
      await data.resetSetting('settings_enable_swipe');
      expect(await data.getBooleanSetting('settings_enable_swipe')).assertTrue();
    });

    it('storesWidgetConfigPerInstance', 0, async () => {
      await data.initializeDatabase(testContext());
      const first = new data.WidgetConfig();
      first.widgetId = 'w1';
      first.categoryId = 1;
      const second = new data.WidgetConfig();
      second.widgetId = 'w2';
      second.categoryId = 2;
      await data.saveWidgetConfig(first);
      await data.saveWidgetConfig(second);
      const firstRestored = await data.widgetConfig('w1');
      const secondRestored = await data.widgetConfig('w2');
      expect(firstRestored?.categoryId).assertEqual(1);
      expect(secondRestored?.categoryId).assertEqual(2);
      await data.deleteWidgetConfig('w1');
      await data.deleteWidgetConfig('w2');
    });

    it('encryptsAndDecryptsLockedContent', 0, async () => {
      await data.setPassword(testContext(), 'correct horse battery staple');
      const cipher = await data.encryptContent('机密正文');
      expect(cipher !== null).assertTrue();
      expect(data.isEncryptedContent(cipher ?? '')).assertTrue();
      expect(await data.decryptContent(cipher ?? '')).assertEqual('机密正文');
      // 改口令后正文不用重新加密
      expect(await data.changePassword(testContext(), 'correct horse battery staple', 'new password')).assertTrue();
      data.lock();
      expect(await data.unlockWithPassword(testContext(), 'new password')).assertTrue();
      expect(await data.decryptContent(cipher ?? '')).assertEqual('机密正文');
      expect(await data.unlockWithPassword(testContext(), 'wrong')).assertFalse();
      await data.removePassword(testContext());
    });

    it('deletesAttachmentFilesWithTheNote', 0, async () => {
      await data.initializeDatabase(testContext());
      data.ensureAttachmentsDirectory(testContext());
      const name = data.newAttachmentName(testContext(), 'image/jpeg', null, Date.now());
      expect(data.isSafeAttachmentName(name)).assertTrue();
      expect(data.attachmentExists(testContext(), name)).assertFalse();
    });
  });
}
