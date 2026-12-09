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
  NoteSection,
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
  clearAllData,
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
  SETTING_LANGUAGE, SETTING_SORTING_COLUMN, SETTING_CHECKED_ITEMS_BEHAVIOR, SETTING_INSTANT_SEARCH,
  SETTING_ENABLE_SWIPE, SETTING_SWIPE_TO_TRASH, SETTING_AUTO_LOCATION, SETTING_MAX_VIDEO_SIZE,
  SETTING_COLORS_APP, SETTING_FAB_EXPANSION_BEHAVIOR, SETTING_ATTACHMENTS_ON_BOTTOM, SETTING_PRETTIFIED_DATES,
  SETTING_DYNAMIC_MENU, SETTING_SHOW_CATEGORY_COUNT, SETTING_SHOW_UNCATEGORIZED, SETTING_FILTER_PAST_REMINDERS,
  SETTING_NAVDRAWER_ON_EXIT,
  SETTING_NOTIFICATION_VIBRATION, SETTING_NOTIFICATION_RINGTONE, SETTING_NOTIFICATION_SNOOZE_DELAY, SETTING_NOTIFICATION_SERVICE_LISTENER,
  SETTING_PASSWORD, SETTING_PASSWORD_ACCESS, SETTING_PASSWORD_QUESTION, SETTING_PASSWORD_ANSWER,
  SETTING_ENABLE_FILE_LOGGING, SETTING_ACRA_ENABLE, SETTING_BACKUP_FOLDER_URI, SETTING_TOUR_COMPLETE, SETTING_LAST_UPDATE_CHECK, SETTING_KEEP_CHECKED, SETTING_KEEP_CHECKMARKS, SETTING_REMINDER_REGISTRY, SETTING_CARD_REGISTRY,
} from './src/main/ets/prefs/Settings';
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
