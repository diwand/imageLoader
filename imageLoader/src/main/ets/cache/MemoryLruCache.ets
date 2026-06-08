import util from '@ohos.util';
import { BitmapData } from '../dto/BitmapData';
import {
  DEFAULT_MEMORY_CACHE_COUNT,
  DEFAULT_MEMORY_CACHE_SIZE,
  MAX_MEMORY_CACHE_COUNT,
  MAX_MEMORY_CACHE_SIZE,
  MIN_MEMORY_CACHE_COUNT,
  MIN_MEMORY_CACHE_SIZE
} from '../constants/ImageLoaderConstants';

export class MemoryLruCache {
  private maxMemorySize = DEFAULT_MEMORY_CACHE_SIZE
  private maxMemoryCount = DEFAULT_MEMORY_CACHE_COUNT
  private currentMemory: number = 0
  private lruCache: util.LRUCache<string, BitmapData>

  constructor(maxMemorySize?: number, maxMemoryCount?: number) {
    this.maxMemorySize = this.normalizeCacheSize(maxMemorySize)
    this.maxMemoryCount = this.normalizeCacheCount(maxMemoryCount)
    this.lruCache = new util.LRUCache(this.maxMemoryCount)
  }

  // 添加缓存键值对
  public put(key: string, value: BitmapData): void {
    if (key == null || value == null) {
      return
    }

    // 如果size满了的话，需要按照LRU的方式删除第一个
    if (this.lruCache.length >= this.maxMemoryCount && !this.lruCache.contains(key)) {
      this.remove(this.lruCache.keys()[0])
    } else if (this.lruCache.contains(key)) {
      this.remove(key)
    }
    this.lruCache.put(key, value)
    this.addMemorySize(value)
    this.trimToSize();
  }

  public get(key: string): BitmapData | undefined {
    return this.lruCache.get(key)
  }

  // 移除键为key的缓存
  remove(key: string): BitmapData | undefined {
    if (key == null) {
      return undefined
    }

    let remove: BitmapData | undefined = this.lruCache.remove(key)
    if (remove !== undefined) {
      this.removeMemorySize(remove)
    }
    return remove
  }

  public removeAll(): void {
    this.lruCache.clear()
    this.currentMemory = 0;
  }

  public size(): number {
    return this.lruCache.length
  }

  private normalizeCacheSize(value?: number): number {
    const size = value ?? DEFAULT_MEMORY_CACHE_SIZE
    if (size < MIN_MEMORY_CACHE_SIZE) {
      return DEFAULT_MEMORY_CACHE_SIZE
    }
    return Math.min(Math.floor(size), MAX_MEMORY_CACHE_SIZE)
  }

  private normalizeCacheCount(value?: number): number {
    const count = value ?? DEFAULT_MEMORY_CACHE_COUNT
    if (count < MIN_MEMORY_CACHE_COUNT) {
      return DEFAULT_MEMORY_CACHE_COUNT
    }
    return Math.min(Math.floor(count), MAX_MEMORY_CACHE_COUNT)
  }

  // 移除较少使用的缓存数据
  trimToSize(): void {
    while (true) {
      if (this.currentMemory <= this.maxMemorySize || this.lruCache.isEmpty()) {
        break
      }
      let delkey = this.lruCache.keys()[0]
      let data: BitmapData | undefined = this.lruCache.get(delkey)
      if (data != undefined) {
        this.removeMemorySize(data)
      }
      this.lruCache.remove(delkey)
    }
  }

  private removeMemorySize(value: BitmapData): void {
    if (value.bitmap != undefined) {
      if (typeof value.bitmap === 'string') {
        this.currentMemory -= value.bitmap.length
      } else {
        const num = value.bitmap.getPixelBytesNumber() ?? 0
        this.currentMemory -= num
        value.bitmap.release()
      }
    }
  }

  private addMemorySize(value: BitmapData): void {
    if (value.bitmap != undefined) {
      if (typeof value.bitmap === 'string') {
        this.currentMemory += value.bitmap.length
      } else {
        this.currentMemory += value.bitmap.getPixelBytesNumber() ?? 0;
      }
    }
  }
}
