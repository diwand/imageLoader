@Sendable
export class FileData {
  // 文件路径
  file: string = ''
  // 上次访问该文件的时间，表示距1970年1月1日0时0分0，对应Stat的atime
  atime: number = 0
  // 文件大小
  size: number = 0

  constructor(file: string, atime: number, size: number) {
    this.file = file
    this.atime = atime
    this.size = size
  }
}