import { router } from '@kit.ArkUI';
import { DemoImageDataSource } from '../common/DemoImageDataSource';
import {
  createDemoWaterfallImages,
  DemoImageItem,
  DEMO_IMAGE_PLACEHOLDER,
  DEMO_WATERFALL_CACHED_COUNT
} from '../common/DemoImageData';

@Entry
@Component
struct NativeImageDemoPage {
  private scroller: Scroller = new Scroller()
  @State dataSource: DemoImageDataSource = new DemoImageDataSource(createDemoWaterfallImages())
  @State visibleRange: string = ''

  build() {
    Column() {
      DemoTitleBar({ title: '普通 Image 瀑布流' })

      WaterFlow({ scroller: this.scroller }) {
        LazyForEach(this.dataSource, (item: DemoImageItem, index: number) => {
          FlowItem() {
            NativeWaterfallItem({ item: item, index: index })
          }
        }, (item: DemoImageItem) => item.id)
      }
      .columnsTemplate('1fr 1fr')
      .columnsGap(12)
      .rowsGap(12)
      .cachedCount(DEMO_WATERFALL_CACHED_COUNT)
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .onScrollIndex((first: number, last: number) => {
        this.visibleRange = `${first + 1}-${last + 1}/${this.dataSource.totalCount()}`
      })

      Text(`可见项 ${this.visibleRange}`)
        .fontSize(12)
        .fontColor('#6B7280')
        .width('100%')
        .padding({ top: 8, bottom: 2 })
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor('#F5F7FA')
  }
}

@Component
struct DemoTitleBar {
  title: string = ''

  build() {
    Row() {
      Text('返回')
        .fontSize(15)
        .fontColor('#0A59F7')
        .onClick(() => {
          try {
            router.back();
          } catch (_e) {
          }
        })
      Text(this.title)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#182431')
        .margin({ left: 18 })
    }
    .width('100%')
    .height(44)
    .alignItems(VerticalAlign.Center)
  }
}

@Component
struct NativeWaterfallItem {
  item: DemoImageItem = DEMO_IMAGE_PLACEHOLDER
  index: number = 0

  build() {
    Column() {
      Image(this.item.url)
        .width('100%')
        .height(this.item.height)
        .objectFit(ImageFit.Cover)
        .backgroundColor('#E5E7EB')

      Text(`${this.index + 1}. ${this.item.title}`)
        .fontSize(13)
        .fontColor('#182431')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .padding(10)
    }
    .width('100%')
    .borderRadius(8)
    .clip(true)
    .backgroundColor(Color.White)
  }
}
