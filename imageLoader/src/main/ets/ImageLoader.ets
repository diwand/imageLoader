import { Request } from './request/Request'
import { ArrayList, taskpool, util } from '@kit.ArkTS'
import { RequestWrapper } from './request/RequestWrapper'
import { image } from '@kit.ImageKit'
import { BusinessError, emitter } from '@kit.BasicServicesKit'
import { RequestState } from './request/RequestState'
import fs from '@ohos.file.fs'
import { BitmapUtil } from './util/BitmapUtil'
import { MemoryLruCache } from './cache/MemoryLruCache'
import http from '@ohos.net.http'
import { FileCache } from './cache/FileCache'
import { FileUtil } from './util/FileUtil'
import { LogUtil } from './util/LogUtil'
import { ValueUtil } from './util/ValueUtil'
import { SupportFormat } from './constants/SupportFormat'
import { IImageLoadKey } from './key/IImageLoadKey'
import { DefaultImageKey } from './key/DefaultImageKey'
import { ImageLoadConfig } from './dto/ImageLoadConfig'
import { BitmapData } from './dto/BitmapData'
import { ImageParam } from './dto/ImageParam'
import {
  DEFAULT_MAX_RUNNING_COUNT,
  MAX_LOCAL_RUNNING_COUNT,
  MAX_NETWORK_RUNNING_COUNT,
  MAX_RUNNING_COUNT,
  MIN_RUNNING_COUNT
} from './constants/ImageLoaderConstants'

enum TaskType {
  LOCAL,
  NETWORK
}

export class ImageLoader {
  private static instance?: ImageLoader
  // 正在执行的TaskList
  private runningList = new ArrayList<MyTask>()
  // 等待中的队列
  private waitingList = new ArrayList<QueuedRequest>()
  // bitmap的缓存
  private memoryCache?: MemoryLruCache
  // key生成
  private imageKey: IImageLoadKey = new DefaultImageKey()
  // 配置文件
  private connectTimeout?: number
  private readTimeout?: number
  private LIFO?: boolean // 先进后出？
  private context?: Context
  private maxRunningCount: number = DEFAULT_MAX_RUNNING_COUNT
  private maxNetworkRunningCount: number = DEFAULT_MAX_RUNNING_COUNT
  private maxLocalRunningCount: number = DEFAULT_MAX_RUNNING_COUNT

  public static getInstance() {
    if (ImageLoader.instance === undefined) {
      ImageLoader.instance = new ImageLoader()
    }
    return ImageLoader.instance
  }

  public getImageKey() {
    return this.imageKey
  }

  /**
   * 初始化图片加载框架
   * @param context
   * @param maxFileSize
   * @param maxCacheSize
   * @param maxCacheCount
   */
  public initImageLoader(config: ImageLoadConfig) {
    this.context = config.context
    this.memoryCache = new MemoryLruCache(config.maxCacheSize, config.maxCacheCount)
    FileCache.getInstance().initCache(config.context, config.maxFileSize, config.cacheFolder)
    this.maxRunningCount =
      this.normalizeRunningCount(config.maxRunningCount, DEFAULT_MAX_RUNNING_COUNT,
        MAX_RUNNING_COUNT)
    this.maxNetworkRunningCount =
      this.normalizeRunningCount(config.maxNetworkRunningCount, this.maxRunningCount,
        MAX_NETWORK_RUNNING_COUNT)
    this.maxLocalRunningCount =
      this.normalizeRunningCount(config.maxLocalRunningCount, this.maxRunningCount,
        MAX_LOCAL_RUNNING_COUNT)
    if (config.imageKey) {
      this.imageKey = config.imageKey
    }
    this.connectTimeout = config.connectTimeout
    this.readTimeout = config.readTimeout
    this.LIFO = config.LIFO
    if (config.debug) {
      LogUtil.setLogLevel(LogUtil.LOG_DEBUG)
    }
    this.deleteImageKnife(config.context)
  }

  /**
   * 获取downloadPath
   * @param url
   * @param uuid
   * @param ext
   * @returns
   */
  public getDownloadPath(url: string, uuid?: string, ext?: string) {
    let imageParam: ImageParam = {
      context: this.context!,
      url: url,
      uniqueID: uuid,
      width: 0,
      height: 0,
      ext: ext
    }

    return this.imageKey.getDownloadPath(imageParam)
  }

  /**
   * 获取结果图path
   * @param url
   * @param width
   * @param height
   * @param uuid
   * @param ext
   * @returns
   */
  public getCachePath(url: string, width: number, height: number, uuid?: string, isVideo?: boolean, crop?: boolean,
    ext?: string) {
    let imageParam: ImageParam = {
      context: this.context!,
      url: url,
      uniqueID: uuid,
      width: width,
      height: height,
      isVideo: isVideo,
      crop: crop,
      ext: ext
    }
    return this.imageKey.getCachePath(imageParam)
  }

  /**
   * 清空缓存文件
   */
  public async clearCache(context: Context): Promise<boolean> {
    // 1. 清内存缓存（否则下次加载直接命中内存，磁盘删除形同虚设）
    this.memoryCache?.removeAll()
    // 2. 优先使用 initImageLoader 时存储的 context，保证路径与写入时完全一致
    //    调用方传入的 context 仅作兜底（initImageLoader 未调用时使用）
    const ctx = this.context ?? context
    return FileCache.getInstance().clearCache(ctx)
  }

  /**
   * 获取 imageLoader 磁盘缓存大小
   */
  public async getCacheSize(context: Context): Promise<number> {
    const ctx = this.context ?? context
    return FileCache.getInstance().getCacheSize(ctx)
  }

  // public async clearCache(context: Context) {
  //   let dir = FileCache.getInstance().getCacheFolder(context)
  //   try {
  //     if (fs.accessSync(dir)) {
  //       // 先删除
  //       fs.rmdirSync(dir)
  //       // 再创建空的
  //       fs.mkdirSync(dir, true)
  //     }
  //   } catch (e) {
  //     LogUtil.w('ImageLoader', 'clearCache error' + e)
  //   }
  // }

  public getImageBitmap(width: number, height: number, url: string,
    uniqueKey?: string, isVideo?: boolean, crop?: boolean) {
    return this.getMemoryBitmap({
      context: this.context!,
      width: width,
      height: height,
      url: url,
      uniqueID: uniqueKey,
      isVideo: isVideo,
      crop: crop
    })
  }

  public setImageBitmap(bitmap: string | image.PixelMap, width: number,
    height: number, url: string,
    uniqueKey?: string, isVideo?: boolean, crop?: boolean) {
    let memoryKey = this.imageKey.getBitmapMemoryKey({
      context: this.context!,
      width: width,
      height: height,
      url: url,
      uniqueID: uniqueKey,
      isVideo: isVideo,
      crop: crop
    })

    const bitmapData: BitmapData = {
      bitmap: bitmap
    }
    this.memoryCache?.put(memoryKey, bitmapData)
  }

  /**
   * 直接获取缓存
   * @param request
   * @returns
   */
  public getMemoryBitmap(param: ImageParam): image.PixelMap | string | undefined {
    let memoryKey = this.imageKey.getBitmapMemoryKey(param)
    const cache = this.memoryCache?.get(memoryKey)
    return cache?.bitmap
  }

  public cancel(request: Request) {
    try {
      this.runningList.forEach((i: MyTask) => {
        if (i.request === request) {
          LogUtil.d('ImageLoader', 'cancelRunningTask', i.taskName)
          taskpool.cancel(i.task)
          emitter.emit('requestTaskCancel_' + i.taskName)
          this.runningList.remove(i)
        }
      })
    } catch (error) {
    }
    try {
      this.waitingList.forEach((item: QueuedRequest) => {
        if (item.request === request) {
          LogUtil.d('ImageLoader', 'cancelWaitingTask', request.uniqueID || '')
          this.waitingList.remove(item)
        }
      })
    } catch (error) {
    }
  }

  // 停止下载任务、移除等待队列
  public cancelAll() {

  }

  public preload(request: Request) {
    this.addRequest(request)
  }

  /**
   * 加入下载队列
   * @param request
   */
  public addRequest(request: Request) {
    LogUtil.d('ImageLoader', 'addRequest', JSON.stringify(request))
    let memoryKey = this.imageKey.getBitmapMemoryKey({
      context: request.context,
      width: request.width,
      height: request.height,
      url: request.url,
      uniqueID: request.uniqueID,
      isVideo: request.isVideo,
      crop: request.crop
    })
    LogUtil.d('ImageLoader', 'image loader memory key ' + memoryKey)

    const cache = this.memoryCache?.get(memoryKey)
    if (cache && request.onLoad) {
      LogUtil.d('ImageLoader', 'image loader has memory cache')
      // 存在缓存
      request.state = RequestState.COMPLETE
      request.onLoad(request.imageVerion, cache.bitmap)
      return
    }

    const taskType = this.getTaskType(request)
    if (!this.canStartTask(taskType)) {
      this.waitingList.add({
        request: request,
        taskType: taskType
      })
      LogUtil.d('ImageLoader',
        `image loader task limit, add to waitingList ${this.waitingList.length}, taskType ${taskType}`)
      return
    }

    // 开始异步解码文件的
    let taskName = `ImageLoader@${util.generateRandomUUID()}`
    let requestWrapper: RequestWrapper = {
      imageFit: request.imageFit,
      url: request.url,
      width: request.width,
      height: request.height,
      context: request.context,
      isVideo: request.isVideo,
      crop: request.crop,
      frameUs: request.frameUs ?? 50,
      connectTimeout: this.connectTimeout,
      readTimeout: this.readTimeout,
      uniqueID: request.uniqueID,
      placeholder: request.placeholder,
      taskName: taskName,
      desiredSize: request.desiredSize,
      bigLevelFiles: request.bigLevelFiles
    }

    // 监听消息处理placeholder
    emitter.on(taskName, (data) => {
      if (data?.data?.bitmap) {
        if (request.onLoad) {
          request.onLoad(request.imageVerion, data?.data?.bitmap as image.PixelMap, true)
          LogUtil.d('ImageLoader', `placeholder load done ${request.placeholder}`)
        }
      }
    })

    let task = new taskpool.Task(taskName, runAsync, requestWrapper, this.imageKey)
    let myTask: MyTask = {
      task: task,
      request: request,
      taskName: taskName,
      taskType: taskType
    }
    // 可以是bitmap、也可以是base64
    let bitmap: image.PixelMap | string | undefined
    taskpool.execute(task).then((res => {
      bitmap = res as image.PixelMap
      if (bitmap) {
        request.state = RequestState.COMPLETE
        let oldBmp = this.memoryCache?.get(memoryKey)
        if (oldBmp) {
          // 如果有老的，那么就用老的，新的直接释放掉(解决flutter渲染问题)
          bitmap.release()
          // 直接拿老的
          bitmap = oldBmp.bitmap
        } else {
          this.memoryCache?.put(memoryKey, {
            bitmap: bitmap
          })
        }
      } else {
        request.state = RequestState.ERROR
      }
    })).catch((e: BusinessError) => {
      request.state = RequestState.ERROR
      LogUtil.e('ImageLoader', 'image loader task error', e.message)
    }).finally(() => {
      emitter.off(taskName)
      // 回调ImageView
      if (request.onLoad) {
        request.onLoad(request.imageVerion, bitmap)
      }
      // 移除任务
      this.runningList.remove(myTask)
      // 检查是否还有等待的任务加入进来
      this.drainWaitingList()

      LogUtil.d('ImageLoader', 'image loader task done, waitingList ' + this.waitingList.length + ', runningList ' +
        this.runningList.length)
    })
    request.state = RequestState.LOADING
    this.runningList.add(myTask)
  }

  // 删除老的imageKnife的缓存
  private async deleteImageKnife(context: Context) {
    try {
      let imageKnifeDir = context.cacheDir + "/ImageKnife"
      if (fs.accessSync(imageKnifeDir)) {
        FileUtil.deleteFolder(imageKnifeDir)
      }
    } catch (e) {
    }
  }

  private normalizeRunningCount(value: number | undefined, defaultValue: number, maxValue: number): number {
    const count = value ?? defaultValue
    if (count < MIN_RUNNING_COUNT) {
      return MIN_RUNNING_COUNT
    }
    return Math.min(Math.floor(count), maxValue)
  }

  private getRunningCount(taskType: TaskType): number {
    let count = 0
    this.runningList.forEach((item: MyTask) => {
      if (item.taskType === taskType) {
        count++
      }
    })
    return count
  }

  private canStartTask(taskType: TaskType): boolean {
    if (this.runningList.length >= this.maxRunningCount) {
      return false
    }
    const taskTypeRunningCount = this.getRunningCount(taskType)
    const taskTypeLimit = taskType === TaskType.NETWORK ? this.maxNetworkRunningCount :
      this.maxLocalRunningCount
    return taskTypeRunningCount < taskTypeLimit
  }

  private getTaskType(request: Request): TaskType {
    try {
      const imageParam: ImageParam = {
        context: request.context,
        url: request.url,
        uniqueID: request.uniqueID,
        width: request.width,
        height: request.height,
        isVideo: request.isVideo,
        crop: request.crop,
        bigLevelFiles: request.bigLevelFiles
      }
      const cachePath = this.imageKey.getCachePath(imageParam)
      if (fs.accessSync(cachePath)) {
        return TaskType.LOCAL
      }
      if (request.isVideo) {
        imageParam.ext = '.png'
      }
      const downloadPath = this.imageKey.getDownloadPath(imageParam)
      if (fs.accessSync(downloadPath)) {
        return TaskType.LOCAL
      }
      if (request.url.startsWith('http://') || request.url.startsWith('https://')) {
        return TaskType.NETWORK
      }
    } catch (_e) {
    }
    return TaskType.LOCAL
  }

  private getNextRunnableWaitingIndex(): number {
    if (this.LIFO) {
      for (let index = this.waitingList.length - 1; index >= 0; index--) {
        const item = this.waitingList[index]
        if (this.canStartTask(item.taskType)) {
          return index
        }
      }
      return -1
    }
    for (let index = 0; index < this.waitingList.length; index++) {
      const item = this.waitingList[index]
      if (this.canStartTask(item.taskType)) {
        return index
      }
    }
    return -1
  }

  private drainWaitingList(): void {
    while (this.waitingList.length > 0 && this.runningList.length < this.maxRunningCount) {
      const index = this.getNextRunnableWaitingIndex()
      if (index < 0) {
        break
      }
      LogUtil.d('ImageLoader', 'image loader task done, pull one waiting task')
      const nextRequest = this.waitingList.removeByIndex(index)
      this.addRequest(nextRequest.request)
    }
  }
}

@Concurrent
async function runAsync(request: RequestWrapper,
  imageKey: IImageLoadKey): Promise<string | image.PixelMap | undefined> {
  LogUtil.setLogLevel(LogUtil.LOG_DEBUG)
  let desiredWidth = vp2px(request.width)
  let desiredHeight = vp2px(request.height)
  if (request.desiredSize) {
    desiredWidth = request.desiredSize.width
    desiredHeight = request.desiredSize.height
  }
  let bitmap: image.PixelMap | string | undefined
  if (request.placeholder && fs.accessSync(request.placeholder)) {
    // 优先处理placeHolder
    // 下面是直接解码图片文件
    let file = fs.openSync(request.placeholder, fs.OpenMode.READ_ONLY)
    const source = image.createImageSource(file.fd)
    let rotate = 0
    let flip = 0
    try {
      let orientation = await source.getImageProperty(image.PropertyKey.ORIENTATION)
      if (orientation) {
        if (orientation.toLowerCase() === 'right-top') {
          rotate = 90
        } else if (orientation.toLowerCase() === 'left-bottom') {
          rotate = 270
        } else if (orientation.toLowerCase() === 'bottom-right') {
          rotate = 180
        } else if (orientation.toLowerCase() === 'top-right') {
          flip = 1 // 水平flip
        } else if (orientation.toLowerCase() === 'bottom-left') {
          flip = 2 // 垂直flip
        } else if (orientation.toLowerCase() === 'left-top') {
          rotate = 270
          flip = 1 // 水平flip
        } else if (orientation.toLowerCase() === 'right-bottom') {
          rotate = 90
          flip = 1 // 水平flip
        }
      }
    } catch (e) {
      LogUtil.e('ImageLoader', 'getImageProperty error ' + e)
    }
    let decodingOptions: image.DecodingOptions = {
      editable: true,
    }
    bitmap = await source.createPixelMap(decodingOptions)
    if (ValueUtil.number(rotate) !== 0) {
      bitmap.rotateSync(rotate)
    }
    if (ValueUtil.number(flip) !== 0) {
      bitmap.flipSync(flip === 1, flip === 2)
    }
    // 发送消息
    emitter.emit(request.taskName!, {
      data: {
        bitmap: bitmap
      }
    })
    source.release()
    bitmap = undefined
  }
  let imageParam: ImageParam = {
    isVideo: request.isVideo,
    context: request.context,
    crop: request.crop,
    bigLevelFiles: request.bigLevelFiles,
    url: request.url,
    uniqueID: request.uniqueID,
    width: request.width,
    height: request.height
  }

  let cachePath = imageKey.getCachePath(imageParam)
  if (fs.accessSync(cachePath)) {
    try { // 如果缓存文件存在，直接解码图片就好,结果图
      let cf = fs.openSync(cachePath, fs.OpenMode.READ_ONLY)
      let stat = fs.statSync(cf.fd)
      let buffer = new ArrayBuffer(stat.size)
      fs.readSync(cf.fd, buffer)
      let fileType = FileUtil.getFileTypeByBuffer(buffer)
      let isGif = fileType === SupportFormat.gif
        || fileType === '.gif'
      let isWebp = fileType === SupportFormat.webp
        || fileType === '.webp'
      if (isGif || isWebp) {
        // 动图的情况
        let base64Type = isWebp ? 'webp' : 'gif'
        let base64Help = new util.Base64Helper()
        bitmap = "data:image/" + base64Type + ";base64," + base64Help.encodeToStringSync(new Uint8Array(buffer))
      } else {
        let imageSource: image.ImageSource = image.createImageSource(cachePath)
        let decodingOptions: image.DecodingOptions = {
          editable: true,
        }
        bitmap = await imageSource.createPixelMap(decodingOptions)
        imageSource.release()
      }
      return bitmap
    } catch (e) {
      // 保护异常文件
      if (typeof e === 'string') {
        if (e === 'Create PixelMap error') {
          // 直接删除异常文件
          fs.unlinkSync(cachePath)
        }
        LogUtil.e('ImageLoader', `cachePath createPixelMap 错误 ${e}`)
      }
    }
  }

  // 没有cachePath结果图，走档位图、原图逻辑
  if (request.isVideo) {
    // 如果是视频的话thumbnail默认是png结尾
    imageParam.ext = ".png"
  }

  let downloadPath = imageKey.getDownloadPath(imageParam)
  if (!fs.accessSync(downloadPath)) {
    // 档位图不存在先下载或者copy
    if (request.url.startsWith('http://') || request.url.startsWith('https://')) {
      // 网络下载
      // 下载
      // 临时下载路径
      const tmpDir = FileCache.getTmpFolder(request.context)
      if (!fs.accessSync(tmpDir)) {
        fs.mkdirSync(tmpDir, true)
      }
      let tmpPath = `${tmpDir}/${util.generateRandomUUID()}`
      let file = fs.openSync(tmpPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE)
      // 重置为空
      fs.truncateSync(file.fd)
      let httpRequest = http.createHttp();
      let arrayBuffersLen = 0
      httpRequest.on("dataReceive", (data: ArrayBuffer) => {
        fs.writeSync(file.fd, data, { offset: arrayBuffersLen })
        arrayBuffersLen += data.byteLength
      })
      emitter.once('requestTaskCancel_' + request.taskName, () => {
        httpRequest.off("dataReceive")
        httpRequest.destroy()
      })
      try {
        let rc = await httpRequest.requestInStream(request.url, {
          method: http.RequestMethod.GET,
          expectDataType: http.HttpDataType.ARRAY_BUFFER,
          connectTimeout: request.connectTimeout ?? 60000,
          readTimeout: request.readTimeout ?? 60000,
        });
        // 下载成功
        fs.closeSync(file)
        if (rc == 200 || rc == 204 || rc == 206) {
          // rename到downloadPath
          if (!FileUtil.isExists(downloadPath)) {
            fs.renameSync(tmpPath, downloadPath)
            // 标记一下文件缓存
            FileCache.getInstance().markFileLength(downloadPath, arrayBuffersLen)
          } else {
            try {
              fs.unlinkSync(tmpPath)
            } catch (_e) {
            }
          }
        } else {
          LogUtil.w('ImageLoader', 'requestInStream error rc = ' + rc)
          // 下载失败删除临时文件
          fs.unlinkSync(tmpPath)
        }
      } catch (e) {
        fs.unlinkSync(tmpPath)
        LogUtil.e('ImageLoader', 'requestInStream error' + e.message)
      }
      httpRequest.off("dataReceive")
      httpRequest.destroy()
      emitter.off('requestTaskCancel_' + request.taskName)
    } else if (request.url.startsWith('images/')) {
      // 本地rawfile资源
      let len = FileUtil.saveRawFile(request.context, request.url, downloadPath)
      if (len > 0) {
        // 标记一下文件缓存
        await FileCache.getInstance().markFileLength(downloadPath, len)
      }
    } else {
      if (request.isVideo) {
        let bitmap =
          await BitmapUtil.loadVideoThumbnail(request.context, request.url, request.frameUs ?? 50)
        if (bitmap) {
          // 保存文件
          await FileCache.getInstance().saveFile(bitmap, downloadPath, SupportFormat.png)
          await bitmap.release()
        }
      } else {
        // 本地文件copy,这里只针对本地非resources的图片
        let len = FileUtil.copyFile(request.url, downloadPath)
        if (len > 0) {
          // 标记一下文件缓存
          await FileCache.getInstance().markFileLength(downloadPath, len)
        }
      }
    }
  }

  // 原图解码成结果图
  if (fs.accessSync(downloadPath)) {
    // 下面是直接解码图片文件
    let file = fs.openSync(downloadPath, fs.OpenMode.READ_ONLY)
    let stat = fs.statSync(file.fd)
    if (stat.size > 0) {
      let buffer = new ArrayBuffer(stat.size)
      fs.readSync(file.fd, buffer)
      let fileType = FileUtil.getFileTypeByBuffer(buffer)
      let imageSource: image.ImageSource = image.createImageSource(buffer)
      const info = await imageSource.getImageInfo()
      let size: number[] | undefined
      if (info) {
        size = [info.size.width, info.size.height]
      }
      let isGif = fileType === SupportFormat.gif
        || fileType === '.gif'
      let isWebp = fileType === SupportFormat.webp
        || fileType === '.webp'

      if (isGif || isWebp) {
        // 动图的情况
        let base64Type = isWebp ? 'webp' : 'gif'
        let base64Help = new util.Base64Helper()
        bitmap = "data:image/" + base64Type + ";base64," + base64Help.encodeToStringSync(new Uint8Array(buffer))
      } else {
        let rotate = 0
        let flip = 0
        try {
          let orientation = await imageSource.getImageProperty(image.PropertyKey.ORIENTATION)
          if (orientation) {
            if (orientation.toLowerCase() === 'right-top') {
              rotate = 90
            } else if (orientation.toLowerCase() === 'left-bottom') {
              rotate = 270
            } else if (orientation.toLowerCase() === 'bottom-right') {
              rotate = 180
            } else if (orientation.toLowerCase() === 'top-right') {
              flip = 1 // 水平flip
            } else if (orientation.toLowerCase() === 'bottom-left') {
              flip = 2 // 垂直flip
            } else if (orientation.toLowerCase() === 'left-top') {
              rotate = 270
              flip = 1 // 水平flip
            } else if (orientation.toLowerCase() === 'right-bottom') {
              rotate = 90
              flip = 1 // 水平flip
            }
          }
        } catch (e) {
          LogUtil.e('ImageLoader', 'getImageProperty error ' + e)
        }

        if (request.crop) {
          // 需要裁剪的case
          let decodingOptions: image.DecodingOptions = {
            editable: true,
          }
          bitmap = await imageSource.createPixelMap(decodingOptions)
          if (request.imageFit === ImageFit.Cover) {
            BitmapUtil.loadFitOutBitmap(bitmap, desiredWidth, desiredHeight, rotate, flip)
          } else {
            BitmapUtil.loadFitInBitmap(bitmap, desiredWidth, desiredHeight, rotate, flip)
          }
          imageSource.release()
          // 保存缓存文件
          if (bitmap) {
            await FileCache.getInstance().saveFile(bitmap, cachePath, fileType)
          }
        } else {
          if (size && size[0] > 0 && size[1] > 0) {
            size = BitmapUtil.getFitOutSize(size[0], size[1], desiredWidth, desiredHeight)
            LogUtil.d('ImageLoader', `${request.uniqueID}, fitOut size ${size[0]}, ${size[1]}`)
            if (size[0] === 0 || size[1] === 0) {
              size = undefined
            }
          }
          bitmap = await BitmapUtil.getScaleBitmapWithSource(imageSource, size ? {
            width: size[0], height: size[1]
          } : undefined)
          if (ValueUtil.number(rotate) !== 0) {
            bitmap.rotateSync(rotate)
          }
          if (ValueUtil.number(flip) !== 0) {
            bitmap.flipSync(flip === 1, flip === 2)
          }
          imageSource.release()
          // 保存缓存文件
          if (bitmap) {
            await FileCache.getInstance().saveFile(bitmap, cachePath, fileType)
          }
        }
      }
    }
  }

  return bitmap
}

// 任务封装一层
interface MyTask {
  task: taskpool.Task
  request: Request
  taskName: string
  taskType: TaskType
}

interface QueuedRequest {
  request: Request
  taskType: TaskType
}
