// 数据层对外导出：建表与查询的纯逻辑、数据库与文件封装、设置、加密与数据变更事件。
export {
  ATTACHMENTS_TABLE,
  CATEGORIES_TABLE,
  CREATE_STATEMENTS,
  DATABASE_NAME,
  DATABASE_VERSION,
  NOTES_TABLE,
  TABLES,
  TableSpec,
  UPGRADE_STEPS,
  UpgradeStep,
  WIDGET_CONFIG_TABLE,
  collectUpgradeStatements,
  columnsOf,
  isAdditiveOnly,
  upgradeStatements,
} from './src/main/ets/store/Schema';
export {
  Section,
  SortColumn,
  SqlQuery,
  allAttachmentsQuery,
  attachmentsQuery,
  categoriesQuery,
  escapeLike,
  listNotesQuery,
  noteByIdQuery,
  notesWithLocationQuery,
  scheduledRemindersQuery,
  searchQuery,
  tagQuery,
  uncompletedChecklistQuery,
} from './src/main/ets/store/Queries';
export { AttachmentRow, CategoryRow, NoteRow } from './src/main/ets/store/Rows';
export { IdGenerator } from './src/main/ets/store/IdGenerator';
export { attachmentFileName, extensionForMime, isSafeAttachmentName } from './src/main/ets/store/AttachmentNaming';
export { WidgetConfig } from './src/main/ets/store/WidgetConfig';
export {
  ContentEnvelope,
  ENVELOPE_PREFIX,
  base64Of,
  bytesOfBase64,
  decodeEnvelope,
  encodeEnvelope,
  isEncryptedContent,
} from './src/main/ets/store/ContentEnvelope';
export {
  SaveOutcome,
  allAttachments,
  allNotes,
  attachmentsOf,
  categories,
  closeDatabase,
  countNotes,
  deleteCategory,
  deleteNote as deleteNoteRow,
  deleteWidgetConfig,
  initializeDatabase,
  listNotes,
  noteById,
  notesByTag,
  notesWithLocation,
  notesWithReminders,
  notesWithUncompletedChecklist,
  saveCategory,
  saveWidgetConfig,
  searchNotes,
  widgetConfig,
} from './src/main/ets/store/NoteStore';
export {
  SETTINGS,
  SettingKind,
  SettingSpec,
  defaultOf,
  filterArchivedInCategoriesKey,
  kindOf,
  parseBooleanSetting,
  parseNumberSetting,
} from './src/main/ets/prefs/Settings';
export {
  getBooleanSetting,
  getNumberSetting,
  getSetting,
  initializePreferences,
  resetSetting,
  setBooleanSetting,
  setNumberSetting,
  setSetting,
} from './src/main/ets/prefs/Preferences';
export {
  attachmentExists,
  attachmentPath,
  attachmentSize,
  attachmentsDirectory,
  copyIntoAttachments,
  deleteAttachmentFile,
  deleteAttachmentFiles,
  ensureAttachmentsDirectory,
  existingAttachmentNames,
  newAttachmentName,
  refreshAttachmentSizes,
} from './src/main/ets/file/AttachmentStorage';
export {
  changePassword,
  decryptContent,
  encryptContent,
  hasPassword,
  isUnlocked,
  lock,
  randomBytes,
  removePassword,
  setPassword,
  unlockWithPassword,
} from './src/main/ets/crypto/StrongCrypto';
export {
  DataChange,
  DataChangeKind,
  notifyDataChanged,
  offDataChanged,
  onDataChanged,
} from './src/main/ets/event/DataChange';
export { deleteNote, saveNote } from './src/main/ets/NoteService';
