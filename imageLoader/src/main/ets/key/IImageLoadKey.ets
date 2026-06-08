import { ImageParam } from '../dto/ImageParam'

export interface IImageLoadKey {
  /**
   * 结果图
   * @param request
   * @returns
   */
  getCachePath: (param: ImageParam) => string
  /**
   * 档位图、原图
   * @param request
   * @returns
   */
  getDownloadPath: (param: ImageParam) => string
  /**
   * 内存缓存key
   * @param request
   * @returns
   */
  getBitmapMemoryKey: (param: ImageParam) => string
}
