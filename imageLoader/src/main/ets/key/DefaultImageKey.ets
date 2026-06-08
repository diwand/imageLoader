import { FileCache } from '../cache/FileCache';
import { IImageLoadKey } from './IImageLoadKey';
import fs from '@ohos.file.fs';
import { SparkMD5 } from '../vendor/spark-md5';
import { LogUtil } from '../util/LogUtil';
import { ImageParam } from '../dto/ImageParam';

@Sendable
export class DefaultImageKey implements IImageLoadKey {
  /**
   * 获取缓存文件的路径(最终显示的图)
   * @param param
   */
  public getCachePath(param: ImageParam) {
    let cacheDir = FileCache.getInstance().getCacheFolder(param.context)
    if (!fs.accessSync(cacheDir)) {
      fs.mkdirSync(cacheDir, true)
    }

    // 结果图跟UI层显示宽高有关(crop跟不crop也是不一样的)
    let text =
      `url=${param.uniqueID ??
      param.url};isVideo=${param.isVideo ??
        false};width=${param.width};height=${param.height};crop=${param.crop ?? false}`
    return `${cacheDir}/${SparkMD5.hashBinary(text)}`
  }

  /**
   * 本地下载路径(类似档位图\原图)
   * @param param
   * @returns
   */
  public getDownloadPath(param: ImageParam) {
    let cacheDir = FileCache.getInstance().getCacheFolder(param.context)
    if (!fs.accessSync(cacheDir)) {
      fs.mkdirSync(cacheDir, true)
    }

    let downloadPath = `${cacheDir}/${SparkMD5.hashBinary(param.uniqueID ?? param.url)}`
    if (param.bigLevelFiles === undefined || param.bigLevelFiles.length === 0) {
      // 没有bigLevelFiles 直接返回不需要判断是否存在
      return downloadPath
    }

    if (fs.accessSync(downloadPath)) {
      // 存在的话直接返回
      return downloadPath
    }
    if (param.bigLevelFiles) {
      // 找大的档位图
      for (let bigLevelFile of param.bigLevelFiles) {
        if (fs.accessSync(bigLevelFile)) {
          LogUtil.d('ImageKey', `${param.url} find bigLevelFile ${bigLevelFile}`)
          return bigLevelFile
        }
      }
    }
    return downloadPath
  }

  /**
   * 生成内存缓存key
   * @param param
   * @returns
   */
  public getBitmapMemoryKey(param: ImageParam): string {
    let text =
      `url=${param.uniqueID ??
      param.url};isVideo=${param.isVideo ??
        false};width=${param.width};height=${param.height};crop=${param.crop ?? false}`
    return SparkMD5.hashBinary(text)
  }

  /**
   * 生成string的md5
   * @param data
   * @returns
   */
  public static generateMd5(data: string): string {
    return SparkMD5.hashBinary(data)

  }
}
