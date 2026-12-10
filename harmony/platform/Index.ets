// 平台适配层对外导出。每项系统能力一个文件，内部做版本降级。
export { initializeLogging, isFileLogging, logError, logFilePath, logInfo, setFileLogging } from './src/main/ets/log/FileLogger';
export { MAX_PICKED_IMAGES, fileNameOfUri, pickFiles, pickImages } from './src/main/ets/picker/AttachmentPicker';
export { LocatedPosition, getCurrentLocation, mapWant, requestLocationPermission, reverseGeocode } from './src/main/ets/location/LocationService';
export { CaptureMode, captureMedia } from './src/main/ets/capture/CameraCapture';
export { AudioRecorder, MediaPlayer } from './src/main/ets/media/AudioMedia';
export {
  ReminderButtons,
  ReminderSpec,
  cancelAllReminders,
  cancelReminder,
  isNotificationEnabled,
  publishReminder,
  requestNotificationPermission,
  validReminderCount,
} from './src/main/ets/reminder/ReminderService';
export {
  cancelAllNotifications,
  cancelPinnedNote,
  pinnedNotificationId,
  publishPinnedNote,
} from './src/main/ets/notification/NoteNotification';
export { ShareRecord, fileUriOf, share, shareFile } from './src/main/ets/share/ShareService';
export { isShortcutSupported, setShortcutVisible, shortcutIds } from './src/main/ets/shortcut/ShortcutService';
