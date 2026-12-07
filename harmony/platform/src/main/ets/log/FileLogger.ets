import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';

/**
 * 文件日志（任务 4.10）。隐私设置里的开关默认关闭；打开后把运行日志追加到文件。
 * 安卓版写到备份目录下的日志文件夹；鸿蒙版在备份功能（任务组 12）落地前先写到应用沙箱的
 * `logs` 目录，届时改为备份目录即可。
 *
 * 这个模块需要文件系统，只能在设备上验证。
 */

const LOG_DIRECTORY: string = 'logs';
const LOG_FILE: string = 'flowink.log';
const MAX_SIZE: number = 1024 * 1024;

let enabled: boolean = false;
let directory: string = '';

/** 打开或关闭文件日志。 */
export function setFileLogging(flag: boolean): void {
  enabled = flag;
}

/** 是否开启了文件日志。 */
export function isFileLogging(): boolean {
  return enabled;
}

/** 初始化日志目录。 */
export function initializeLogging(context: common.Context): void {
  directory = `${context.filesDir}/${LOG_DIRECTORY}`;
  if (!fileIo.accessSync(directory)) {
    fileIo.mkdirSync(directory);
  }
}

/** 日志文件的完整路径。 */
export function logFilePath(): string {
  return `${directory}/${LOG_FILE}`;
}

function write(text: string): void {
  if (!enabled || directory === '') {
    return;
  }
  try {
    const path = logFilePath();
    if (fileIo.accessSync(path) && fileIo.statSync(path).size > MAX_SIZE) {
      // 超过上限时重新开始，避免日志无限增长
      fileIo.unlinkSync(path);
    }
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY
      | fileIo.OpenMode.APPEND);
    try {
      fileIo.writeSync(file.fd, text);
    } finally {
      fileIo.closeSync(file);
    }
  } catch (error) {
    // 写日志失败不能影响主流程
    enabled = false;
  }
}

function stamp(): string {
  const now = new Date();
  return now.toISOString();
}

/** 记一条普通信息。 */
export function logInfo(tag: string, message: string): void {
  write(`${stamp()} I/${tag}: ${message}\n`);
}

/** 记一条错误。 */
export function logError(tag: string, message: string): void {
  write(`${stamp()} E/${tag}: ${message}\n`);
}
