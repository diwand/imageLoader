import { common } from '@kit.AbilityKit'

export interface RequestWrapper {
  imageFit?: ImageFit
  isVideo?: boolean
  frameUs?: number
  crop?: boolean
  width: number // vp
  height: number // vp
  url: string
  context: common.UIAbilityContext
  connectTimeout?: number
  readTimeout?: number
  // 唯一ID,有这个优先用这个当做key生成
  uniqueID?: string
  placeholder?: string
  // iamgeloader内部通知用
  taskName?: string
  // 结果图的size
  desiredSize?: Size
  // 大的档位图本地缓存路径
  bigLevelFiles?: string[]
}