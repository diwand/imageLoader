/**
 * note :文件缓存单元测试
 */
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from '@ohos/hypium';
import common from '@ohos.app.ability.common';
import fs from '@ohos.file.fs';
import { image } from '@kit.ImageKit';
import { BitmapUtil } from '../../../main/ets/util/BitmapUtil';

export default function FileCacheTest() {
  describe('FileCacheTest', () => {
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
    // 测试基础功能
    it('assertBasicFileCache', 0, async () => {
      // const context = getContext() as common.UIAbilityContext
      // const fileCache = FileCache.getInstance()
      // await fileCache.initCache(context, 2 * 1024 * 1024) // 2M
      // const bitmap = await getBitmap()
      // const cacheDir = fileCache.getCacheFolder(context)
      // let len = await fileCache.saveFile(bitmap, cacheDir + '/aaa')
      // await sleep(1000)
      // len = await fileCache.saveFile(bitmap, cacheDir + '/bbb')
      // await sleep(1000)
      // len = await fileCache.saveFile(bitmap, cacheDir + '/ccc')
      // let size = await fileCache.size()
      // expect(size).assertEqual(3 * len)
      // // use aaa
      // let file = fs.openSync(cacheDir + '/aaa')
      // await sleep(1000)
      // fs.closeSync(file)
      // // save ddd
      // len = await fileCache.saveFile(bitmap, cacheDir + '/ddd')
      // await sleep(1000)
      // size = await fileCache.size()
      // expect(size).assertEqual(3 * len)

    });

    it('test', 0, async () => {
      const context = getContext() as common.UIAbilityContext
      const dir = `${context.cacheDir}/testCache`
      if (!fs.accessSync(dir)) {
        fs.mkdirSync(dir)
      }
      const file = `${dir}/aaa.jpg`
      const bitmap = await getBitmap()
      let len = await BitmapUtil.saveBitmapToFile(bitmap, file)
      expect(len > 0).assertTrue()
    });

  });
}

// 1M的图
async function getBitmap(): Promise<PixelMap> {
  const color: ArrayBuffer = new ArrayBuffer(512 * 512 * 4); // 创建的像素buffer大小，取值为：height * width *4
  let opts: image.InitializationOptions = {
    editable: true, pixelFormat: 3, size: {
      height: 512, width: 512
    }
  }
  let pixelmap: PixelMap = await image.createPixelMap(color, opts)
  return pixelmap
}


function sleep(ms: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, ms));
}
