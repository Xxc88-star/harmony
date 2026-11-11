import { hilog } from '@kit.PerformanceAnalysisKit';

/** 统一日志封装（仅 UI 层与持久化层使用，业务服务保持纯净以便单测） */
export class Logger {
  private static readonly DOMAIN: number = 0x1001;
  private static readonly TAG: string = 'MysteryArchive';

  static info(message: string): void {
    hilog.info(Logger.DOMAIN, Logger.TAG, '%{public}s', message);
  }

  static warn(message: string): void {
    hilog.warn(Logger.DOMAIN, Logger.TAG, '%{public}s', message);
  }

  static error(message: string): void {
    hilog.error(Logger.DOMAIN, Logger.TAG, '%{public}s', message);
  }
}
