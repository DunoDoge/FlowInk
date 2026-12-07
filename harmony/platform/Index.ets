// 平台适配层对外导出。每项系统能力一个文件，内部做版本降级。
export { initializeLogging, isFileLogging, logError, logFilePath, logInfo, setFileLogging } from './src/main/ets/log/FileLogger';
