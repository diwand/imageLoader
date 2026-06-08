import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { router } from '@kit.ArkUI';
import { ImageLoader, Request, RequestState } from '@qinbaobao/image_loader';
import { DemoImageDataSource } from '../common/DemoImageDataSource';
import {
  createDemoWaterfallImages,
  DemoImageItem,
  DEMO_IMAGE_PLACEHOLDER,
  DEMO_WATERFALL_CACHED_COUNT
} from '../common/DemoImageData';

@Entry
@Component
struct ImageLoaderDemoPage {
  private scroller: Scroller = new Scroller()
  @State dataSource: DemoImageDataSource = new DemoImageDataSource(createDemoWaterfallImages())
  @State visibleRange: string = ''

  build() {
    Column() {
      DemoTitleBar({ title: 'imageLoader 瀑布流' })

      WaterFlow({ scroller: this.scroller }) {
        LazyForEach(this.dataSource, (item: DemoImageItem, index: number) => {
          FlowItem() {
            ImageLoaderWaterfallItem({ item: item, index: index })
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
struct ImageLoaderWaterfallItem {
  item: DemoImageItem = DEMO_IMAGE_PLACEHOLDER
  index: number = 0
  @State bitmap: PixelMap | string | Resource | undefined = undefined
  @State status: string = '等待加载'
  private request?: Request
  private componentVersion: number = 0

  aboutToAppear(): void {
    this.loadImage()
  }

  aboutToDisappear(): void {
    this.recycleImage()
  }

  aboutToRecycle(): void {
    this.recycleImage()
  }

  private recycleImage(): void {
    if (this.request) {
      ImageLoader.getInstance().cancel(this.request)
      this.request.state = RequestState.DESTROY
      this.request = undefined
    }
    this.bitmap = undefined
    this.componentVersion++
    this.status = '已回收'
  }

  private loadImage(): void {
    this.componentVersion++
    const version = this.componentVersion
    this.status = '加载中'
    this.request = {
      uniqueID: this.item.id,
      imageFit: ImageFit.Cover,
      url: this.item.url,
      width: 160,
      height: this.item.height,
      context: getContext(this) as common.UIAbilityContext,
      imageVerion: version,
      state: RequestState.NONE,
      onLoad: (requestVersion: number, bitmap?: image.PixelMap | string) => {
        if (requestVersion !== this.componentVersion) {
          return
        }
        if (bitmap) {
          this.bitmap = bitmap
          this.status = '已加载'
        } else {
          this.status = '加载失败'
        }
      }
    }
    ImageLoader.getInstance().addRequest(this.request)
  }

  build() {
    Column() {
      Image(this.bitmap)
        .width('100%')
        .height(this.item.height)
        .objectFit(ImageFit.Cover)
        .backgroundColor('#E5E7EB')

      Row() {
        Text(`${this.index + 1}. ${this.item.title}`)
          .fontSize(13)
          .fontColor('#182431')
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.status)
          .fontSize(11)
          .fontColor('#6B7280')
      }
      .width('100%')
      .padding(10)
    }
    .width('100%')
    .borderRadius(8)
    .clip(true)
    .backgroundColor(Color.White)
  }
}
