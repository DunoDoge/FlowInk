/** 领域层的对外出口。只导出纯逻辑，不依赖任何系统能力。 */

export { NOTE_ID_LENGTH, isLegacyNoteId } from './src/main/ets/note/NoteId';
export {
  Attachment,
  MIME_TYPE_AUDIO,
  MIME_TYPE_AUDIO_EXT,
  MIME_TYPE_CONTACT_EXT,
  MIME_TYPE_FILES,
  MIME_TYPE_IMAGE,
  MIME_TYPE_IMAGE_EXT,
  MIME_TYPE_SKETCH,
  MIME_TYPE_SKETCH_EXT,
  MIME_TYPE_VIDEO,
  MIME_TYPE_VIDEO_EXT,
  containsAttachment,
  getAddedAttachments,
} from './src/main/ets/note/Attachment';
export {
  Category,
  CategoryNameProblem,
  categoryNameProblem,
  sameCategory,
} from './src/main/ets/note/Category';
export { Note } from './src/main/ets/note/Note';
export { Tag } from './src/main/ets/note/Tag';
export {
  CHECKED_SYM,
  ChecklistItem,
  ChecklistTextOptions,
  SAVED_CHECKLIST_OPTIONS,
  UNCHECKED_SYM,
  countCheckedItems,
  countUncheckedItems,
  countOccurrences,
  parseChecklist,
  serializeChecklist,
} from './src/main/ets/note/ChecklistCodec';
export { MERGED_NOTES_SEPARATOR, appendNoteContent, haveSameId, mergeNotes } from './src/main/ets/note/NoteMerge';
export {
  CheckedItemBehavior,
  behaviorOf,
  checkItem,
  insertItem,
  moveCheckedToBottom,
  moveItem,
  toggleItem,
  uncheckItem,
} from './src/main/ets/note/ChecklistOrder';
export {
  LinkKind,
  LinkSpan,
  findLinks,
  isHashtag,
  linkTarget,
  trimTrailingPunctuation,
} from './src/main/ets/note/LinkRules';
export {
  AttachmentKind,
  areCoordinates,
  coordinatesText,
  formatAddress,
  formatFileSize,
  hasThumbnail,
  kindOf,
  mimeTypeOfName,
  replaceAttachment,
} from './src/main/ets/note/Attachments';
export {
  DiscardPlan,
  SaveBaselines,
  SaveDecision,
  SavePlan,
  applyTimestamps,
  isLockedAndUnverified,
  mergePreservingExternalChanges,
  needsLastModificationUpdate,
  noteToPersist,
  planDiscard,
  planSave,
  syncEditorText,
} from './src/main/ets/note/SaveRules';
export {
  NoteInfo,
  Stats,
  checklistCompletionLabel,
  computeStats,
  getNoteInfo,
} from './src/main/ets/note/NoteStats';

export {
  DefaultWordCounter,
  IdeogramsWordCounter,
  WordCounter,
  wordCounterForLocale,
} from './src/main/ets/count/WordCounter';
export {
  TaggingResult,
  mergeTagCatalog,
  planTagging,
  preselectedTagIndexes,
  removeTags,
  retrieveAllTags,
  retrieveTags,
  tagLabel,
} from './src/main/ets/tag/Tags';

export {
  ATTACHMENT_NAME_FORMAT,
  BACKUP_NAME_FORMAT,
  DAY_MILLIS,
  MINUTE_MILLIS,
  combineDateTime,
  formatDate,
  formatShortTime,
  isFuture,
  isFutureAlarm,
  isSameDay,
  nextMinute,
  parseAlarm,
  parseDate,
  presetReminder,
  presetReminderFromAlarm,
} from './src/main/ets/time/DateRules';
export { localeMessages, relativeTime } from './src/main/ets/time/RelativeTime';
export {
  RecurrenceRule,
  WeekDay,
  nextOccurrence,
  nextReminderOf,
  parseRecurrenceRule,
  presetRecurrenceRule,
} from './src/main/ets/time/Recurrence';

export {
  ContentSecurityError,
  base64Decode,
  base64Encode,
  decrypt,
  encrypt,
  isEncrypted,
  md5Bytes,
  md5Hex,
  utf8Decode,
  utf8Encode,
  validatePath,
} from './src/main/ets/backup/AndroidCrypto';
export { JsonKind, JsonValue, jsonDouble, jsonString, parseJson } from './src/main/ets/backup/Json';
export { noteFromJson, noteToJson, parseCategoryColor } from './src/main/ets/backup/BackupJson';
