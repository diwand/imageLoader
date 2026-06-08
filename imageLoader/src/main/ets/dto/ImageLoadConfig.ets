import { IImageLoadKey } from '../key/IImageLoadKey'

export interface ImageLoadConfig {
  context: Context
  maxFileSize?: number
  maxCacheSize?: number
  maxCacheCount?: number
  /**
   * 图片加载任务总并发数，包含本地缓存读取/解码、网络下载、缓存写入等完整任务。
   * 默认 10。
   */
  maxRunningCount?: number
  /**
   * 需要网络下载的图片加载任务并发数。
   * 不配置时跟随 maxRunningCount，保持历史行为。
   */
  maxNetworkRunningCount?: number
  /**
   * 本地文件、磁盘缓存读取、解码等非网络图片加载任务并发数。
   * 不配置时跟随 maxRunningCount，保持历史行为。
   */
  maxLocalRunningCount?: number
  connectTimeout?: number
  readTimeout?: number
  cacheFolder?: string
  debug?: boolean
  imageKey?: IImageLoadKey
  LIFO?: boolean // 先进后出？
}
