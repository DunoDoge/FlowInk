import noteIdTest from './note/NoteId.test';
import noteModelTest from './note/Note.test';
import categoryTest from './note/Category.test';
import checklistCodecTest from './note/ChecklistCodec.test';
import checklistOrderTest from './note/ChecklistOrder.test';
import linkRulesTest from './note/LinkRules.test';
import attachmentsTest from './note/Attachments.test';
import backupSamplesTest from './backup/BackupSamples.test';
import tagsTest from './tag/Tags.test';
import wordCounterTest from './count/WordCounter.test';
import dateRulesTest from './time/DateRules.test';
import relativeTimeTest from './time/RelativeTime.test';
import recurrenceTest from './time/Recurrence.test';
import androidCryptoTest from './backup/AndroidCrypto.test';
import backupJsonTest from './backup/BackupJson.test';
import noteMergeTest from './note/NoteMerge.test';
import saveRulesTest from './note/SaveRules.test';
import noteStatsTest from './note/NoteStats.test';

export default function testsuite() {
  noteIdTest();
  noteModelTest();
  categoryTest();
  checklistCodecTest();
  checklistOrderTest();
  linkRulesTest();
  attachmentsTest();
  backupSamplesTest();
  tagsTest();
  wordCounterTest();
  dateRulesTest();
  relativeTimeTest();
  recurrenceTest();
  androidCryptoTest();
  backupJsonTest();
  noteMergeTest();
  saveRulesTest();
  noteStatsTest();
}
