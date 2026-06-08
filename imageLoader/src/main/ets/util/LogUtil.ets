import hilog from '@ohos.hilog';

const DOMAIN: number = 0x515050
const FORMAT: string = '%{public}s'
const TAG: string = 'ImageLoader'

export class LogUtil {
  public static readonly LOG_NONE: number = 0
  public static readonly LOG_ERROR: number = 1
  public static readonly LOG_WARN: number = 2
  public static readonly LOG_INFO: number = 3
  public static readonly LOG_DEBUG: number = 4
  public static readonly LOG_ALL: number = 5
  private static logLevel: number = LogUtil.LOG_NONE

  public static setLogLevel(level: number): void {
    LogUtil.logLevel = level
  }

  public static getLogLevel(): number {
    return LogUtil.logLevel
  }

  public static debug(message: string): void {
    if (LogUtil.logLevel >= LogUtil.LOG_DEBUG) {
      hilog.debug(DOMAIN, TAG, FORMAT, message)
    }
  }

  public static info(message: string): void {
    if (LogUtil.logLevel >= LogUtil.LOG_INFO) {
      hilog.info(DOMAIN, TAG, FORMAT, message)
    }
  }

  public static warn(message: string): void {
    if (LogUtil.logLevel >= LogUtil.LOG_WARN) {
      hilog.warn(DOMAIN, TAG, FORMAT, message)
    }
  }

  public static error(message: string): void {
    if (LogUtil.logLevel >= LogUtil.LOG_ERROR) {
      hilog.error(DOMAIN, TAG, FORMAT, message)
    }
  }

  public static d(tag: string, ...info: string[]): void {
    if (LogUtil.logLevel >= LogUtil.LOG_DEBUG) {
      hilog.debug(DOMAIN, tag, FORMAT, info.join(' '))
    }
  }

  public static i(tag: string, ...info: string[]): void {
    if (LogUtil.logLevel >= LogUtil.LOG_INFO) {
      hilog.info(DOMAIN, tag, FORMAT, info.join(' '))
    }
  }

  public static w(tag: string, ...info: string[]): void {
    if (LogUtil.logLevel >= LogUtil.LOG_WARN) {
      hilog.warn(DOMAIN, tag, FORMAT, info.join(' '))
    }
  }

  public static e(tag: string = TAG, ...info: string[]): void {
    if (LogUtil.logLevel >= LogUtil.LOG_ERROR) {
      hilog.error(DOMAIN, tag, FORMAT, info.join(' '))
    }
  }
}
