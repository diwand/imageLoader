'use shared'

// 图片加载任务并发数的最小值，外部配置小于该值时会被修正。
export const MIN_RUNNING_COUNT: number = 1
// 图片加载任务总并发数默认值，包含缓存读取、解码、网络下载和缓存写入。
export const DEFAULT_MAX_RUNNING_COUNT: number = 10
// 图片加载任务总并发数硬上限，防止过高配置造成 taskpool、CPU、内存和 IO 压力过大。
export const MAX_RUNNING_COUNT: number = 16
// 网络下载类图片任务并发数硬上限，避免图片请求抢占 App 正常接口请求资源。
export const MAX_NETWORK_RUNNING_COUNT: number = 12
// 本地缓存读取、文件读取、图片解码等非网络任务并发数硬上限。
export const MAX_LOCAL_RUNNING_COUNT: number = 6

// 内存缓存大小最小有效值，单位 byte；外部配置小于该值时使用默认值。
export const MIN_MEMORY_CACHE_SIZE: number = 1024 * 1024
// 内存缓存大小默认值，单位 byte；当前为 256MB。
export const DEFAULT_MEMORY_CACHE_SIZE: number = 256 * 1024 * 1024
// 内存缓存大小硬上限，单位 byte；限制 PixelMap/base64 缓存造成的内存峰值。
export const MAX_MEMORY_CACHE_SIZE: number = 512 * 1024 * 1024

// 内存缓存数量最小有效值，外部配置小于该值时使用默认值。
export const MIN_MEMORY_CACHE_COUNT: number = 1
// 内存缓存数量默认值，表示最多保留 500 个内存缓存条目。
export const DEFAULT_MEMORY_CACHE_COUNT: number = 500
// 内存缓存数量硬上限，防止使用方配置过高导致内存缓存过多。
export const MAX_MEMORY_CACHE_COUNT: number = 500

// 磁盘缓存大小最小有效值，单位 byte；外部配置小于该值时使用默认值。
export const MIN_FILE_CACHE_SIZE: number = 1024 * 1024
// 磁盘缓存大小默认值，单位 byte；当前为 1GB。
export const DEFAULT_FILE_CACHE_SIZE: number = 1024 * 1024 * 1024
// 磁盘缓存大小硬上限，单位 byte；限制图片缓存占用 App cacheDir 空间。
export const MAX_FILE_CACHE_SIZE: number = 1024 * 1024 * 1024
