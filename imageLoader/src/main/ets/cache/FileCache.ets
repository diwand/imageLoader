import { ArkTSUtils, collections } from '@kit.ArkTS';
import fs from '@ohos.file.fs';
import { FileData } from '../dto/FileData';
import { image } from '@kit.ImageKit';
import { BitmapUtil } from '../util/BitmapUtil';
import { FileUtil } from '../util/FileUtil';
import { LogUtil } from '../util/LogUtil';
import {
  DEFAULT_FILE_CACHE_SIZE,
  MAX_FILE_CACHE_SIZE,
  MIN_FILE_CACHE_SIZE
} from '../constants/ImageLoaderConstants';

'use shared'

@Sendable
class CacheFileStat {
  file: string
  atime: number
  size: number

  constructor(file: string, atime: number, size: number) {
    this.file = file
    this.atime = atime
    this.size = size
  }
}

@Sendable
export class FileCache {
  public static readonly TMP_FOLDER: string = 'imageloader_tmp'
  public static readonly SAFE_CLEAR_PROTECT_MS: number = 10 * 60 * 1000
  // 异步锁名称
  public static readonly LOCK_NAME: string = 'fileCacheLock'
  // 缓存目录
  public static readonly CACHE_FOLDER: string = 'imageloader'
  // 单例
  private static instance?: FileCache
  // 总文件的最大大小
  private maxFileSize: number = DEFAULT_FILE_CACHE_SIZE
  // 缓存，这个支持sendable,用于计算缓存大小以及增删文件
  private cache?: collections.Array<FileData>
  // 当前的总文件大小
  private currentFileSize: number = 0
  // 缓存目录
  private cacheFolder: string = FileCache.CACHE_FOLDER

  public static getInstance() {
    if (!FileCache.instance) {
      FileCache.instance = new FileCache()
    }
    return FileCache.instance
  }

  /**
   * 获取临时下载文件目录
   * @param context
   * @returns
   */
  public static getTmpFolder(context: Context): string {
    return `${context.cacheDir}/${FileCache.TMP_FOLDER}`
  }

  /**
   * 初始化缓存大小
   * @param maxFileSize
   * @param maxFileCount
   */
  public initCache(context: Context, maxFileSize?: number, cacheFolder?: string) {
    if (cacheFolder) {
      this.cacheFolder = cacheFolder
    }
    this.maxFileSize = this.normalizeCacheSize(maxFileSize)

    let lock = this.getLock()
    lock.lockAsync(async () => {
      await this.createCacheFolder(context)
      await this.loadFile(context)
      LogUtil.d('FileCache', 'initCache done')
    })
  }

  /**
   * 获取文件大小
   * @returns
   */
  public async size() {
    // 这里是在子线程操作的,涉及到多线程需要加锁
    let lock = this.getLock()
    return lock.lockAsync(() => {
      return this.currentFileSize
    })
  }

  /**
   * 扫描缓存目录并返回最新缓存大小
   * @param context
   * @returns
   */
  public async getCacheSize(context: Context): Promise<number> {
    let lock = this.getLock()
    return lock.lockAsync(async () => {
      await this.createCacheFolder(context)
      await this.loadFile(context)
      return this.currentFileSize
    })
  }

  /**
   * 保存文件缓存
   * @param key
   * @returns
   */
  public async saveFile(bitmap: image.PixelMap, file: string, fileType?: string): Promise<number> {
    // 这里是在子线程操作的,涉及到多线程需要加锁
    let lock = this.getLock()
    return lock.lockAsync(async () => {
      const len = await BitmapUtil.saveBitmapToFile(bitmap, file, fileType)
      if (len > 0) {
        const fileData = new FileData(file, Date.now(), len)
        this.cache?.push(fileData)
        LogUtil.d('FileCache', `saveFile fileData atime ${new Date(fileData.atime).toLocaleTimeString()}`)
        // 保存成功
        this.currentFileSize += len
        // 从大到小排序(这里的atime是距离1970的时间最近使用时间，值越大说明越新)
        this.cache?.sort((a, b) => {
          return b.atime - a.atime
        })
        // 检查文件大小
        await this.trimToSize()
        return 0
      }
      return -1
    })
  }

  /**
   * 保存进去了，标记一下length
   * @param file
   * @param length
   */
  public async markFileLength(file: string, length: number) {
    // 这里是在子线程操作的,涉及到多线程需要加锁
    let lock = this.getLock()
    return lock.lockAsync(async () => {
      if (length > 0) {
        const fileData = new FileData(file, Date.now(), length)
        this.cache?.push(fileData)
        this.currentFileSize += length
        // 从大到小排序(这里的atime是距离1970的时间最近使用时间，值越大说明越新)
        this.cache?.sort((a, b) => {
          return b.atime - a.atime
        })
        // 检查文件大小
        await this.trimToSize()
        return 0
      }
      return -1
    })
  }

  /**
   * 获取缓存目录
   * @param context
   * @returns
   */
  public getCacheFolder(context: Context) {
    return `${context.cacheDir}/${this.cacheFolder}`
  }

  /**
   * 清理缓存目录，并对临时目录做安全清理
   * @param context
   */
  public async clearCache(context: Context): Promise<boolean> {
    const dir: string = this.getCacheFolder(context)
    const tmpDir: string = FileCache.getTmpFolder(context)
    LogUtil.d('FileCache', 'clearCache dir: ' + dir)
    const lock = this.getLock()
    return lock.lockAsync(async () => {
      try {
        const exists = await fs.access(dir)
        if (exists) {
          // 使用 FileUtil.deleteDirContents 递归删除目录内所有文件及子目录
          FileUtil.deleteDirContents(dir)
          // 磁盘清除成功后重置内存索引，保持磁盘与内存状态一致
          this.cache = new collections.Array<FileData>()
          this.currentFileSize = 0
          LogUtil.d('FileCache', 'clearCache success: ' + dir)
        }
        const now = Date.now()
        const tmpExists = await fs.access(tmpDir)
        if (tmpExists) {
          const tmpFiles = await fs.listFile(tmpDir)
          for (const fileName of tmpFiles) {
            const fullPath = `${tmpDir}/${fileName}`
            try {
              const stat = await fs.stat(fullPath)
              const atimeMs = this.normalizeFsTimeToMs(stat.atime ?? 0)
              const mtimeMs = this.normalizeFsTimeToMs(stat.mtime ?? 0)
              const lastTouchMs = Math.max(atimeMs, mtimeMs)
              if (this.canSafeDelete(lastTouchMs, now)) {
                await fs.unlink(fullPath)
              }
            } catch (_e) {
            }
          }
          LogUtil.d('FileCache', 'clearCache safe delete tmp files done: ' + tmpDir)
        }
        return true
      } catch (e) {
        LogUtil.w('FileCache', 'clearCache error: ' + e)
        return false
      }
    })
  }

  private normalizeCacheSize(value?: number): number {
    const size = value ?? DEFAULT_FILE_CACHE_SIZE
    if (size < MIN_FILE_CACHE_SIZE) {
      // 小于最小值时不使用最小值，重置为默认值
      return DEFAULT_FILE_CACHE_SIZE
    }
    return Math.min(Math.floor(size), MAX_FILE_CACHE_SIZE)
  }

  /**
   * 创建缓存文件夹
   * @param context
   */
  private async createCacheFolder(context: Context) {
    let cacheDir = this.getCacheFolder(context)
    const exists = await fs.access(cacheDir)
    if (!exists) {
      await fs.mkdir(cacheDir, true)
    }
  }

  /**
   * 读取文件列表信息
   * @param context
   */
  private async loadFile(context: Context) {
    let cacheDir = this.getCacheFolder(context)
    const filenames = await fs.listFile(cacheDir)
    let tmpCache: collections.Array<FileData> = new collections.Array<FileData>()
    this.currentFileSize = 0
    if (filenames && filenames.length > 0) {
      const fileStats: Array<CacheFileStat | undefined> = await Promise.all(
        filenames.map(async (filename) => {
          try {
            const file = `${cacheDir}/${filename}`
            const stat = await fs.stat(file)
            const atime = stat?.atime ?? 0
            const size = stat?.size ?? 0
            return new CacheFileStat(file, atime, size)
          } catch (_e) {
            return undefined
          }
        })
      )
      for (const item of fileStats) {
        if (!item) {
          continue
        }
        if (item.size > 0) {
          const fileData = new FileData(item.file, item.atime, item.size)
          tmpCache.push(fileData)
          this.currentFileSize += item.size
        } else {
          // 异常的直接删除
          try {
            await fs.unlink(item.file)
          } catch (_e) {
          }
        }
      }
      // 从大到小排序(这里的atime是距离1970的时间最近使用时间，值越大说明越新)
      tmpCache.sort((a, b) => {
        return b.atime - a.atime
      })
    }
    // 赋值当前缓存
    this.cache = collections.Array.from(tmpCache)
    // 检查缓存文件的大小
    await this.trimToSize()
  }

  // 移除较少使用的缓存数据
  private async trimToSize(): Promise<void> {
    while (true) {
      if (this.currentFileSize <= this.maxFileSize || (this.cache?.length ?? 0) <= 0) {
        break
      }
      // 从后面取，atime越小，使用时间越老
      let fileData: FileData | undefined = this.cache?.pop()
      if (fileData) {
        LogUtil.d('FileCache', `trimToSize fileData atime ${new Date(fileData.atime).toLocaleTimeString()}`)
        // 删除
        try {
          this.currentFileSize -= fileData.size
          await fs.unlink(fileData.file)
        } catch (e) {
        }
      }
    }
    LogUtil.d('FileCache', 'currentFileSize ' + this.currentFileSize)
  }

  /**
   * 获取异步锁
   * @returns
   */
  private getLock() {
    // 异步锁
    return ArkTSUtils.locks.AsyncLock.request(FileCache.LOCK_NAME)
  }

  private normalizeFsTimeToMs(ts: number): number {
    if (ts <= 0) {
      return 0
    }
    // fs.stat 时间戳在不同平台可能是秒/毫秒/纳秒，这里统一转换到毫秒
    if (ts > 1_000_000_000_000_000) { // ns
      return Math.floor(ts / 1_000_000)
    }
    if (ts > 1_000_000_000_000) { // ms
      return Math.floor(ts)
    }
    // s
    return Math.floor(ts * 1000)
  }

  private canSafeDelete(lastTouchMs: number, now: number): boolean {
    if (lastTouchMs <= 0) {
      return false
    }
    return now - lastTouchMs >= FileCache.SAFE_CLEAR_PROTECT_MS
  }
}
