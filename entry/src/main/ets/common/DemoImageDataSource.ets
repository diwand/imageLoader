import { DemoImageItem } from './DemoImageData';

export class DemoImageDataSource implements IDataSource {
  private listeners: DataChangeListener[] = []
  private dataList: DemoImageItem[] = []

  constructor(dataList: DemoImageItem[]) {
    this.dataList = dataList
  }

  public totalCount(): number {
    return this.dataList.length
  }

  public getData(index: number): DemoImageItem {
    return this.dataList[index]
  }

  public registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener)
    }
  }

  public unregisterDataChangeListener(listener: DataChangeListener): void {
    const index = this.listeners.indexOf(listener)
    if (index >= 0) {
      this.listeners.splice(index, 1)
    }
  }
}
