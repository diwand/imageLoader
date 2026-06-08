/**
 * note :内存缓存单元测试
 */
import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { MemoryLruCache } from '../../../main/ets/cache/MemoryLruCache';
import { image } from '@kit.ImageKit';
import { BitmapData } from '../../../main/ets/dto/BitmapData';

export default function MemoryLruCacheTest() {
  describe('MemoryLruCacheTest', () => {
    // Defines a test suite. Two parameters are supported: test suite name and test suite function.
    beforeAll(() => {
      // Presets an action, which is performed only once before all test cases of the test suite start.
      // This API supports only one parameter: preset action function.
    });
    beforeEach(() => {
      // Presets an action, which is performed before each unit test case starts.
      // The number of execution times is the same as the number of test cases defined by **it**.
      // This API supports only one parameter: preset action function.
    });
    afterEach(() => {
      // Presets a clear action, which is performed after each unit test case ends.
      // The number of execution times is the same as the number of test cases defined by **it**.
      // This API supports only one parameter: clear action function.
    });
    afterAll(() => {
      // Presets a clear action, which is performed after all test cases of the test suite end.
      // This API supports only one parameter: clear action function.
    });

    // 测试基础put,get以及size功能
    it('assertBasicFunction', 0, async () => {
      let memoryCache: MemoryLruCache = new MemoryLruCache(3 * 1024 * 1024, 3);

      let data: BitmapData = await getBitmapData()
      memoryCache.put("aaa", data)
      memoryCache.put("bbb", data)
      memoryCache.put("ccc", data)
      expect(memoryCache.size()).assertEqual(3)
      expect(memoryCache.get("aaa")).assertEqual(data)
      expect(memoryCache.get("bbb")).assertEqual(data)
      expect(memoryCache.get("ccc")).assertEqual(data)
      expect(memoryCache.size()).assertEqual(3)

      memoryCache.remove("ccc")
      memoryCache.remove("ddd")
      expect(memoryCache.size()).assertEqual(2)

      memoryCache.removeAll()
      expect(memoryCache.size()).assertEqual(0)
    });


    // 测试内存缓存size的lru功能
    it('assertSizeLruFuction', 0, async () => {
      let memoryCache: MemoryLruCache = new MemoryLruCache(3 * 1024 * 1024, 3);

      let data: BitmapData = await getBitmapData()
      memoryCache.put("aaa", data)
      memoryCache.put("bbb", data)
      memoryCache.put("ccc", data)
      memoryCache.put("ddd", data)

      expect(memoryCache.get("aaa")).assertUndefined()
      expect(memoryCache.get("bbb")).assertEqual(data)
      memoryCache.put("eee", data)
      expect(memoryCache.get("ccc")).assertUndefined()
      expect(memoryCache.get("bbb")).assertEqual(data)
      expect(memoryCache.get("ddd")).assertEqual(data)
      expect(memoryCache.get("eee")).assertEqual(data)
    });

    // 测试内存缓存memorySize的lru功能
    it('assertMemorySizeLruFuction', 0, async () => {
      let memoryCache: MemoryLruCache = new MemoryLruCache(2 * 1024 * 1024, 3);

      const color: ArrayBuffer = new ArrayBuffer(512 * 512 * 4);
      let opts: image.InitializationOptions = {
        editable: true, pixelFormat: 3, size: {
          height: 512, width: 512
        }
      }
      let pixelmap: PixelMap = await image.createPixelMap(color, opts)
      let data: BitmapData = {
        bitmap: pixelmap,
      }

      memoryCache.put("aaa", data)
      memoryCache.put("bbb", data)
      memoryCache.get("aaa")
      memoryCache.put("ccc", data)
      expect(memoryCache.size()).assertEqual(2)
      expect(memoryCache.get("bbb")).assertUndefined()
      expect(memoryCache.get("aaa")).assertEqual(data)
      expect(memoryCache.get("ccc")).assertEqual(data)
    });

  });
}

async function getBitmapData(): Promise<BitmapData> {
  const color: ArrayBuffer = new ArrayBuffer(96); // 96为需要创建的像素buffer大小，取值为：height * width *4
  let opts: image.InitializationOptions = {
    editable: true, pixelFormat: 3, size: {
      height: 4, width: 6
    }
  }
  let pixelmap: PixelMap = await image.createPixelMap(color, opts)

  let data: BitmapData = {
    bitmap: pixelmap,
  }
  return data
}
