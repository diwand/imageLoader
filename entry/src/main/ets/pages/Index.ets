import { common } from '@kit.AbilityKit';
import { router, ShowDialogSuccessResponse } from '@kit.ArkUI';
import { ImageLoader } from '@qinbaobao/image_loader';

@Entry
@Component
struct Index {
  @State clearStatus: string = '未清理'
  @State cacheSizeText: string = '计算中...'
  @State clearing: boolean = false

  aboutToAppear(): void {
    this.refreshCacheSize();
  }

  onPageShow(): void {
    this.refreshCacheSize();
  }

  private openPage(url: string): void {
    try {
      router.pushUrl({ url: url });
    } catch (e) {
      this.clearStatus = `页面跳转失败: ${e}`;
    }
  }

  private formatCacheSize(size: number): string {
    if (size < 1024) {
      return `${size} B`;
    }
    if (size < 1024 * 1024) {
      return `${(size / 1024).toFixed(2)} KB`;
    }
    if (size < 1024 * 1024 * 1024) {
      return `${(size / 1024 / 1024).toFixed(2)} MB`;
    }
    return `${(size / 1024 / 1024 / 1024).toFixed(2)} GB`;
  }

  private async refreshCacheSize(): Promise<void> {
    try {
      const size = await ImageLoader.getInstance().getCacheSize(getContext(this) as common.UIAbilityContext);
      this.cacheSizeText = this.formatCacheSize(size);
    } catch (e) {
      this.cacheSizeText = `获取失败: ${e}`;
    }
  }

  private confirmClearImageCache(): void {
    if (this.clearing) {
      return;
    }
    this.getUIContext().getPromptAction().showDialog({
      title: '确认清理缓存',
      message: `将清除 imageLoader 的内存缓存和磁盘缓存，当前缓存大小 ${this.cacheSizeText}。`,
      buttons: [
        {
          text: '取消',
          color: '#6B7280'
        },
        {
          text: '确认清理',
          color: '#D94838'
        }
      ]
    }).then((data: ShowDialogSuccessResponse) => {
      if (data.index === 1) {
        this.clearImageCache();
      }
    }).catch((_e: Error) => {
    });
  }

  private async clearImageCache(): Promise<void> {
    if (this.clearing) {
      return;
    }
    this.clearing = true;
    this.clearStatus = '清理中...';
    try {
      const success = await ImageLoader
        .getInstance()
        .clearCache(getContext(this) as common.UIAbilityContext);
      this.clearStatus = success ? '图片缓存已清理' : '图片缓存清理失败';
    } catch (e) {
      this.clearStatus = `图片缓存清理异常: ${e}`;
    } finally {
      this.clearing = false;
      await this.refreshCacheSize();
    }
  }

  build() {
    Column() {
      Text('ImageLoader Demo')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor('#182431')
        .width('100%')

      Text('功能导航')
        .fontSize(15)
        .fontColor('#6B7280')
        .margin({ top: 6, bottom: 18 })
        .width('100%')

      Column() {
        Row() {
          Column() {
            Text('使用 imageLoader 的页面')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor('#182431')
            Text('通过 ImageLoader.addRequest 加载网络图片，并写入内存/文件缓存。')
              .fontSize(13)
              .fontColor('#6B7280')
              .margin({ top: 6 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('进入')
            .fontSize(14)
            .fontColor('#0A59F7')
        }
        .width('100%')
      }
      .padding(16)
      .borderRadius(8)
      .backgroundColor(Color.White)
      .onClick(() => {
        this.openPage('pages/ImageLoaderDemoPage');
      })

      Column() {
        Row() {
          Column() {
            Text('普通图片页面')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor('#182431')
            Text('使用系统 Image 组件直接加载同一张网络图片，不经过 imageLoader。')
              .fontSize(13)
              .fontColor('#6B7280')
              .margin({ top: 6 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('进入')
            .fontSize(14)
            .fontColor('#0A59F7')
        }
        .width('100%')
      }
      .padding(16)
      .borderRadius(8)
      .backgroundColor(Color.White)
      .margin({ top: 12 })
      .onClick(() => {
        this.openPage('pages/NativeImageDemoPage');
      })

      Column() {
        Row() {
          Column() {
            Text('清除 imageLoader 缓存')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor('#182431')
            Text(`当前缓存: ${this.cacheSizeText}`)
              .fontSize(13)
              .fontColor('#182431')
              .margin({ top: 6 })
            Text(this.clearStatus)
              .fontSize(13)
              .fontColor('#6B7280')
              .margin({ top: 6 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text(this.clearing ? '处理中' : '清理')
            .fontSize(14)
            .fontColor(this.clearing ? '#9CA3AF' : '#D94838')
        }
        .width('100%')
      }
      .padding(16)
      .borderRadius(8)
      .backgroundColor(Color.White)
      .margin({ top: 12 })
      .onClick(() => {
        this.confirmClearImageCache();
      })
    }
    .width('100%')
    .height('100%')
    .padding(20)
    .backgroundColor('#F5F7FA')
    .alignItems(HorizontalAlign.Start)
  }
}
