export interface ImageParam {
  context: Context
  url: string
  uniqueID?: string
  isVideo?: boolean
  width: number
  height: number
  crop?: boolean
  ext?: string
  bigLevelFiles?: string[]
}