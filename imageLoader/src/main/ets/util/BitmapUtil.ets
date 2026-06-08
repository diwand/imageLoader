import fs from '@ohos.file.fs';
import { media } from '@kit.MediaKit';
import { image } from '@kit.ImageKit';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import dataSharePredicates from '@ohos.data.dataSharePredicates';
import { SupportFormat } from '../constants/SupportFormat';
import { LogUtil } from './LogUtil';
import { ValueUtil } from './ValueUtil';

export class BitmapUtil {
  /**
   * 判断传入对象是否为 PixelMap。
   * @param pixelMap 需要判断的对象。
   * @returns 是 PixelMap 返回 true，否则返回 false。
   */
  public static isPixelMap(pixelMap: PixelMap | Resource | string): boolean {
    try {
      return (typeof (pixelMap as PixelMap).isEditable) === 'boolean'
    } catch (e) {
    }
    return false
  }

  /**
   * 获取图片文件信息。
   * @param path 图片文件路径。
   * @returns 图片信息，读取失败时返回 undefined。
   */
  public static async getPhotoSize(path: string): Promise<image.ImageInfo | undefined> {
    let file: fs.File | undefined
    let imageSource: image.ImageSource | undefined
    try {
      file = await fs.open(path)
      imageSource = image.createImageSource(file.fd)
      return await imageSource.getImageInfo()
    } catch (e) {
      LogUtil.e('BitmapUtil', `getPhotoSize error ${e}`)
    } finally {
      try {
        imageSource?.release()
      } catch (_e) {
      }
      if (file) {
        try {
          fs.close(file)
        } catch (_e) {
        }
      }
    }
    return undefined
  }

  /**
   * 从视频中截取指定时间点的缩略图。
   * @param path 视频文件路径。
   * @param timeUs 截帧时间，单位为微秒。
   * @param frameOption 截帧策略。
   * @param dstWidth 目标宽度。
   * @param dstHeight 目标高度。
   * @returns 视频缩略图 PixelMap，生成失败时返回 undefined。
   */
  public static async getVideoThumbnail(path: string, timeUs: number, frameOption?: media.AVImageQueryOptions,
    dstWidth?: number, dstHeight?: number): Promise<image.PixelMap | undefined> {
    try {
      const file = await fs.open(path, fs.OpenMode.READ_ONLY)
      const imageGenerator = await media.createAVImageGenerator()
      imageGenerator.fdSrc = {
        fd: file.fd
      }

      let size: number[] = [-1, -1]
      // 需要宽高
      if (dstWidth !== undefined && dstHeight !== undefined) {
        const extractor = await media.createAVMetadataExtractor()
        extractor.fdSrc = {
          fd: file.fd,
        }
        const metadata = await extractor.fetchMetadata()
        let w = -1
        if (metadata.videoWidth) {
          w = parseInt(metadata.videoWidth)
        }

        let h = -1
        if (metadata.videoHeight) {
          h = parseInt(metadata.videoHeight)
        }
        let orientation = 0
        if (metadata.videoOrientation) {
          orientation = parseInt(metadata.videoOrientation)
        }

        if (orientation === 90 || orientation === 270) {
          let tmp = w
          w = h
          h = tmp
        }

        size = BitmapUtil.getFitInSize(w, h, dstWidth, dstHeight)
        extractor.release()
      }

      const bitmap = await imageGenerator.fetchFrameByTime(timeUs,
        frameOption === undefined ? media.AVImageQueryOptions.AV_IMAGE_QUERY_CLOSEST_SYNC : frameOption, {
          width: size[0],
          height: size[1]
        })
      imageGenerator.release()
      fs.close(file)
      return bitmap
    } catch (e) {
      LogUtil.e('BitmapUtil', `getVideoThumbnail error ${e}`)
    }
    return undefined
  }


  /**
   * 计算等比缩放后完整显示在目标区域内的尺寸。
   * @param srcW 原图宽度。
   * @param srcH 原图高度。
   * @param dstW 目标区域宽度。
   * @param dstH 目标区域高度。
   * @returns 缩放后的宽高。
   */
  public static getFitInSize(srcW: number, srcH: number, dstW: number, dstH: number): Array<number> {
    let size = new Array<number>(2)
    size[0] = size[1] = 0;

    if (dstW > srcW && dstH > srcH) {
      size[0] = srcW;
      size[1] = srcH;
      return size;
    }

    let scaleX = dstW / srcW;
    let scaleY = dstH / srcH;
    if (scaleX > scaleY) {
      size[0] = srcW * scaleY
      size[1] = dstH;
    } else {
      size[0] = dstW;
      size[1] = srcH * scaleX
    }

    return size;
  }

  /**
   * 计算等比缩放后覆盖目标区域的尺寸。
   * @param srcW 原图宽度。
   * @param srcH 原图高度。
   * @param dstW 目标区域宽度。
   * @param dstH 目标区域高度。
   * @returns 缩放后的宽高。
   */
  public static getFitOutSize(srcW: number, srcH: number, dstW: number, dstH: number): Array<number> {
    let size = new Array<number>(2)
    size[0] = size[1] = 0

    let scaleX = dstW / srcW
    let scaleY = dstH / srcH
    if (scaleX > scaleY) {
      size[0] = dstW
      size[1] = srcH * scaleX
    } else {
      size[0] = srcW * scaleY
      size[1] = dstH
    }

    return size;
  }

  /**
   * 将 PixelMap 等比缩放到完整显示在目标区域内。
   * @param bitmap 需要处理的 PixelMap。
   * @param w 目标区域宽度。
   * @param h 目标区域高度。
   * @param rotate 可选旋转角度。
   * @param flip 可选翻转方向，1 表示水平翻转，2 表示垂直翻转。
   */
  public static loadFitInBitmap(bitmap: PixelMap, w: number, h: number, rotate?: number, flip?: number) {
    const date = Date.now()
    const info = bitmap.getImageInfoSync()
    const bH = info.size.height
    const bW = info.size.width
    LogUtil.d('BitmapUtil', `loadFitInBitmap ${date} ${w} * ${h}`)
    if (bH <= h && bW <= w) {
      return
    }
    let size = BitmapUtil.getFitInSize(bW, bH, w, h)
    w = Math.round(size[0])
    h = Math.round(size[1])
    const hScale = parseFloat((h / bH).toFixed(2))
    const wScale = parseFloat((w / bW).toFixed(2))
    const scale = Math.min(hScale, wScale)
    bitmap.scaleSync(scale, scale, image.AntiAliasingLevel.MEDIUM)
    if (ValueUtil.number(rotate) !== 0) {
      bitmap.rotateSync(rotate)
    }
    if (ValueUtil.number(flip) !== 0) {
      bitmap.flipSync(flip === 1, flip === 2)
    }
    LogUtil.d('BitmapUtil', `loadFitInBitmap ${date} ${w} * ${h}`)
  }

  /**
   * 将 PixelMap 等比缩放并裁剪到覆盖目标区域。
   * @param bitmap 需要处理的 PixelMap。
   * @param dw 目标区域宽度。
   * @param dh 目标区域高度。
   * @param rotate 可选旋转角度。
   * @param flip 可选翻转方向，1 表示水平翻转，2 表示垂直翻转。
   */
  public static loadFitOutBitmap(bitmap: PixelMap, dw: number, dh: number, rotate?: number, flip?: number) {
    const date = Date.now()
    LogUtil.debug(`BitmapUtil loadFitOutBitmap ${date} ${dw} * ${dh}`)
    const info = bitmap.getImageInfoSync()
    const bH = info.size.height
    const bW = info.size.width
    // 计算缩放比例（强制覆盖目标尺寸）
    const scaleX = dw / bW;
    const scaleY = dh / bH;
    const scale = Math.max(scaleX, scaleY);
    bitmap.scaleSync(scale, scale, image.AntiAliasingLevel.MEDIUM);
    // 计算缩放后实际尺寸及裁剪起点
    const scaledWidth = Math.round(bW * scale);
    const scaledHeight = Math.round(bH * scale);
    const x = Math.max(0, Math.round((scaledWidth - dw) / 2));
    const y = Math.max(0, Math.round((scaledHeight - dh) / 2));
    const cropWidth = Math.min(dw, scaledWidth);
    const cropHeight = Math.min(dh, scaledHeight);
    bitmap.cropSync({ x: x, y: y, size: { width: cropWidth, height: cropHeight } });
    if (ValueUtil.number(rotate) !== 0) {
      bitmap.rotateSync(rotate)
    }
    if (ValueUtil.number(flip) !== 0) {
      bitmap.flipSync(flip === 1, flip === 2)
    }
    LogUtil.d('BitmapUtil', `loadFitOutBitmap scale = ${scale} x=${x}, y=${y}`)
  }

  /**
   * 加载视频封面，媒体库文件优先使用系统缩略图。
   * @param context 应用上下文。
   * @param path 视频文件路径。
   * @param frameUs 截帧时间，单位为微秒，未传时使用默认时间。
   * @returns 视频封面 PixelMap，加载失败时返回 undefined。
   */
  public static async loadVideoThumbnail(context: Context, path: string,
    frameUs?: number): Promise<image.PixelMap | undefined> {
    let bitmap: image.PixelMap | undefined
    if (path.toLowerCase().startsWith('file')) {
      try { // 媒体库的，优先取thumbnail
        let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
        let predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
        predicates.equalTo('uri', path)
        let fetchOption: photoAccessHelper.FetchOptions = {
          fetchColumns: [photoAccessHelper.PhotoKeys.WIDTH, photoAccessHelper.PhotoKeys.HEIGHT,
            photoAccessHelper.PhotoKeys.ORIENTATION],
          predicates: predicates
        }
        const fetchResult: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> =
          await phAccessHelper.getAssets(fetchOption)
        const asset: photoAccessHelper.PhotoAsset = await fetchResult.getFirstObject()
        let w = 1600
        try {
          w = asset.get(photoAccessHelper.PhotoKeys.WIDTH) as number
        } catch (e) {
        }
        let h = 1600
        try {
          h = asset.get(photoAccessHelper.PhotoKeys.HEIGHT) as number
        } catch (e) {
        }
        let orientation = 0
        try {
          orientation = asset.get(photoAccessHelper.PhotoKeys.ORIENTATION) as number
        } catch (e) {
        }

        if (orientation === 90 || orientation === 270) {
          let tmp = w
          w = h
          h = tmp
        }

        bitmap = await asset.getThumbnail({ width: w, height: h })
        fetchResult.close()
      } catch (e) {
      }
    }

    if (bitmap === undefined) {
      const file = fs.openSync(path, fs.OpenMode.READ_ONLY)
      let avImageGenerator: media.AVImageGenerator = await media.createAVImageGenerator()
      avImageGenerator.fdSrc = {
        fd: file.fd
      }
      let timeUs = frameUs ?? 50
      let queryOption = media.AVImageQueryOptions.AV_IMAGE_QUERY_CLOSEST_SYNC
      // 这里拿原图，为了保证比例是对的，不然还要再读取媒体信息计算比例
      let param: media.PixelMapParams = {
        width: -1,
        height: -1
      }
      bitmap = await avImageGenerator.fetchFrameByTime(timeUs, queryOption, param)
      avImageGenerator.release()
      fs.close(file)
    }

    return bitmap
  }

  /**
   * 将 PixelMap 编码并保存到文件。
   * @param bitmap 需要保存的 PixelMap。
   * @param outPath 输出文件路径。
   * @param fileType 输出文件类型，支持 png 时按 png 保存，其余默认保存为 jpeg。
   * @returns 保存成功返回写入字节数，失败返回 0。
   */
  public static async saveBitmapToFile(bitmap: image.PixelMap, outPath: string,
    fileType?: string): Promise<number> {
    try {
      let format = 'image/jpeg'
      let quality = 80
      if (fileType === SupportFormat.png || fileType === '.png') {
        format = 'image/png'
        quality = 100
      }

      const packOpts: image.PackingOption = { format: format, quality: quality }
      const imagePackerApi = image.createImagePacker()
      const resBuffer = await imagePackerApi.packing(bitmap, packOpts)
      let byteLength = resBuffer.byteLength
      const file = fs.openSync(outPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE)
      // 重置为空
      fs.truncateSync(file.fd)
      fs.writeSync(file.fd, resBuffer)
      fs.closeSync(file)
      imagePackerApi.release()
      LogUtil.d('BitmapUtil', `saveBitmapToFile ok ${outPath}`)
      return byteLength
    } catch (e) {
      LogUtil.d('BitmapUtil', `saveBitmapToFile error ${e.message}`)
    }
    return 0
  }

  /**
   * 检查缩略图文件是否可以正常解码。
   * @param thumbPath 缩略图文件路径。
   * @returns 可以正常解码返回 true，否则返回 false。
   */
  public static async checkThumbnailBitmap(thumbPath: string) {
    // 检查一下这个文件是否存在异常
    try {
      const file = fs.openSync(thumbPath)
      let imageSource: image.ImageSource = image.createImageSource(file.fd);
      let decodingOptions: image.DecodingOptions = {
        editable: true,
        desiredSize: { width: 4, height: 4 },
      }
      await imageSource.createPixelMap(decodingOptions)
      imageSource.release()
      fs.close(file)
      return true
    } catch (e) {
      if (typeof e === 'string') {
        if (e === 'Create PixelMap error') {
          // 直接删除异常文件
          fs.unlinkSync(thumbPath)
        }
        LogUtil.e('BitmapUtil', `isOkFile createPixelMap 错误 ${e}`)
      }
    }
    return false
  }

  /**
   * 从 ImageSource 创建 PixelMap，并按目标尺寸做等比覆盖缩放。
   * @param imageSource 图片数据源。
   * @param desiredSize 目标尺寸，未传时直接解码原图。
   * @returns 解码后的 PixelMap。
   */
  public static async getScaleBitmapWithSource(imageSource: image.ImageSource, desiredSize?: Size) {
    let decodingOptions: image.DecodingOptions = {
      editable: true,
    }
    let bitmap = await imageSource.createPixelMap(decodingOptions)
    if (bitmap && desiredSize) {
      let info = bitmap.getImageInfoSync()
      let w = ValueUtil.number(info?.size?.width)
      let h = ValueUtil.number(info?.size?.height)
      if (w > 0 && h > 0) {
        const hScale = desiredSize.height / h
        const wScale = desiredSize.width / w
        const scale = Math.max(hScale, wScale)
        bitmap.scaleSync(scale, scale, image.AntiAliasingLevel.MEDIUM)
      }
    }
    return bitmap
  }
}
