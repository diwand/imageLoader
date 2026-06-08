import { RequestState } from './RequestState'
import { image } from '@kit.ImageKit'
import { common } from '@kit.AbilityKit'

export interface Request {
  imageFit: ImageFit
  width: number // vp
  height: number // vp
  url: string
  context: common.UIAbilityContext
  placeholder?: string
  // 状态
  state: RequestState
  // 处理组件复用的case，用version来判断是否需要展示出来
  imageVerion: number
  // 唯一ID,有这个优先用这个当做key生成
  uniqueID?: string
  crop?: boolean // 是否图片需要裁剪成width、height,这里相对于档位图
  isVideo?: boolean // 是否本地视频
  frameUs?: number // 本地视频frameTime
  // 下载回调，version相等才展示，不然回调无效，动图是base64
  onLoad?: (version: number, bitmap?: image.PixelMap | string, placeholder?: boolean) => void
  // 结果图的size
  desiredSize?: Size
  // 大的档位图本地缓存路径
  bigLevelFiles?: string[]
}