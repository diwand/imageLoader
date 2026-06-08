export interface DemoImageItem {
  id: string
  title: string
  url: string
  height: number
}

interface DemoImageSeed {
  title: string
  url: string
  height: number
}

const DEMO_IMAGE_COUNT = 1000
export const DEMO_WATERFALL_CACHED_COUNT = 30

export const DEMO_IMAGE_PLACEHOLDER: DemoImageItem = {
  id: 'demo-placeholder',
  title: '',
  url: '',
  height: 200
}

const DEMO_IMAGE_SEEDS: DemoImageSeed[] = [
  {
    title: '羽扇豆花海',
    url: 'https://cn.bing.com/th?id=OHR.LupineBloom_ZH-CN7639721663_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 210
  },
  {
    title: '风之宫殿',
    url: 'https://cn.bing.com/th?id=OHR.HawaMahal2026_ZH-CN7233246545_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 260
  },
  {
    title: '多洛米蒂',
    url: 'https://cn.bing.com/th?id=OHR.DolomitesPark_ZH-CN7134423478_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 180
  },
  {
    title: '海龟',
    url: 'https://cn.bing.com/th?id=OHR.ThreeTurtlesButterflies_ZH-CN7043849571_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 240
  },
  {
    title: '环礁泻湖',
    url: 'https://cn.bing.com/th?id=OHR.KauehiAtollLagoon_ZH-CN9552036080_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 220
  },
  {
    title: '四川茶山',
    url: 'https://cn.bing.com/th?id=OHR.SichuanTea_ZH-CN6703437873_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 280
  },
  {
    title: '蜜蜂',
    url: 'https://cn.bing.com/th?id=OHR.BumbleBee_ZH-CN6429376340_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 190
  },
  {
    title: '西班牙灯塔',
    url: 'https://cn.bing.com/th?id=OHR.SpainLighthouse_ZH-CN6024263415_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 250
  },
  {
    title: '博物馆大厅',
    url: 'https://cn.bing.com/th?id=OHR.MuseumLondon_ZH-CN5602977820_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 205
  },
  {
    title: '山谷日落',
    url: 'https://cn.bing.com/th?id=OHR.ShenandoahSunset_ZH-CN4399136794_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 270
  },
  {
    title: '史密斯岩',
    url: 'https://cn.bing.com/th?id=OHR.SmithRockPark_ZH-CN4210144402_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 230
  },
  {
    title: '鲸群',
    url: 'https://cn.bing.com/th?id=OHR.EndangeredWhales_ZH-CN4053106967_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 200
  },
  {
    title: '皮蒂利亚诺',
    url: 'https://cn.bing.com/th?id=OHR.Pitigliano_ZH-CN1509921892_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 245
  },
  {
    title: '银河山丘',
    url: 'https://cn.bing.com/th?id=OHR.AlabamaHills_ZH-CN1387018045_1920x1080.jpg&rf=LaDigue_1920x1080.jpg&pid=hp',
    height: 285
  }
]

function appendUrlParam(url: string, key: string, value: string): string {
  return `${url}${url.includes('?') ? '&' : '?'}${key}=${value}`
}

export function createDemoWaterfallImages(timestamp: number = Date.now()): DemoImageItem[] {
  const images: DemoImageItem[] = []

  for (let index = 0; index < DEMO_IMAGE_COUNT; index++) {
    const seed = DEMO_IMAGE_SEEDS[index % DEMO_IMAGE_SEEDS.length]
    const round = Math.floor(index / DEMO_IMAGE_SEEDS.length)
    const stableId = `demo-landscape-${index + 1}`
    const indexedUrl = appendUrlParam(seed.url, 'demoIndex', `${index + 1}`)
    images.push({
      id: stableId,
      title: `${seed.title} ${index + 1}`,
      url: appendUrlParam(indexedUrl, 'demoTs', `${timestamp}`),
      height: seed.height + ((round % 5) - 2) * 12
    })
  }

  return images
}

export const DEMO_WATERFALL_IMAGES: DemoImageItem[] = createDemoWaterfallImages()
