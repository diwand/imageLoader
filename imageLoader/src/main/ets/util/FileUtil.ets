import fs from '@ohos.file.fs';
import { LogUtil } from './LogUtil';
import { SupportFormat } from '../constants/SupportFormat';

interface FileSignature {
  extension: string
  signatures: Array<Uint8Array>
}

const FILE_SIGNATURES: Array<FileSignature> = [
  { extension: 'jpg', signatures: [new Uint8Array([0xFF, 0xD8])] },
  {
    extension: 'png',
    signatures: [new Uint8Array([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])]
  },
  {
    extension: 'gif',
    signatures: [
      new Uint8Array([0x47, 0x49, 0x46, 0x38, 0x39, 0x61]),
      new Uint8Array([0x47, 0x49, 0x46, 0x38])
    ]
  },
  { extension: 'bmp', signatures: [new Uint8Array([0x42, 0x4D])] },
  {
    extension: 'svg',
    signatures: [
      new Uint8Array([0x3C, 0x3F, 0x78, 0x6D, 0x6C]),
      new Uint8Array([0x3C, 0x73, 0x76, 0x67, 0x20])
    ]
  },
  { extension: 'webp', signatures: [new Uint8Array([0x52, 0x49, 0x46, 0x46])] },
  {
    extension: 'tiff',
    signatures: [
      new Uint8Array([0x49, 0x20, 0x49]),
      new Uint8Array([0x49, 0x49, 0x2A, 0x00]),
      new Uint8Array([0x4D, 0x4D, 0x00, 0x2A]),
      new Uint8Array([0x4D, 0x4D, 0x00, 0x2B])
    ]
  }
]

const IMAGE_TYPE_SET: Set<string> = new Set([
  SupportFormat.jpg,
  SupportFormat.png,
  SupportFormat.webp,
  SupportFormat.bmp,
  SupportFormat.gif,
  SupportFormat.svg,
  SupportFormat.tiff
])

export class FileUtil {
  /**
   * 通过文件头签名识别图片文件类型。
   * @param file 文件内容 buffer。
   * @returns 带点号的文件扩展名，无法识别时默认返回 .jpg。
   */
  public static getFileTypeByBuffer(file: ArrayBuffer): string {
    const fileData = new Uint8Array(file)
    for (const fileSignature of FILE_SIGNATURES) {
      for (let index = 0; index < fileSignature.signatures.length; index++) {
        if (FileUtil.matchesSignature(fileData, fileSignature.signatures[index])) {
          return `.${fileSignature.extension}`
        }
      }
    }
    return '.jpg'
  }

  /**
   * 从文件路径或 URL 中解析文件扩展名。
   * @param filePath 文件路径或 URL。
   * @returns 带点号的文件扩展名，无法解析时默认返回 .jpg。
   */
  public static getFileType(filePath: string): string {
    if (!filePath) {
      return '.jpg'
    }
    const index = filePath.lastIndexOf('.')
    if (index < 0) {
      return '.jpg'
    }
    const ext = filePath.substring(index)
    const split = ext.indexOf('?')
    return split >= 0 ? ext.substring(0, split) : ext
  }

  /**
   * 判断文件内容开头是否匹配指定文件头签名。
   * @param fileData 文件内容字节数组。
   * @param signature 需要匹配的文件头签名。
   * @returns 匹配返回 true，否则返回 false。
   */
  public static matchesSignature(fileData: Uint8Array, signature: Uint8Array): boolean {
    if (fileData.length < signature.length) {
      return false
    }
    for (let index = 0; index < signature.length; index++) {
      if (fileData[index] !== signature[index]) {
        return false
      }
    }
    return true
  }

  /**
   * 将本地文件复制到目标路径。
   * @param localPath 源文件路径。
   * @param dstPath 目标文件路径。
   * @param blkSize 可选的单次读写 buffer 大小，未传时根据文件大小自动选择。
   * @returns 复制成功返回源文件大小，失败返回 -1。
   */
  public static copyFile(localPath: string, dstPath: string, blkSize?: number): number {
    try {
      const file = fs.openSync(localPath, fs.OpenMode.READ_ONLY)
      const stat = fs.statSync(file.fd)
      if (stat.size <= 0) {
        fs.closeSync(file)
        return -1
      }
      let bufSize = blkSize ?? 128 * 1024
      if (blkSize === undefined) {
        if (stat.size > 2 * 1024 * 1024 * 1024) {
          bufSize = 25 * 1024 * 1024
        } else if (stat.size > 1024 * 1024 * 1024) {
          bufSize = 12 * 1024 * 1024
        } else if (stat.size > 512 * 1024 * 1024) {
          bufSize = 6 * 1024 * 1024
        } else if (stat.size >= 5 * 1024 * 1024) {
          bufSize = 1024 * 1024
        }
      }
      const outFile = fs.openSync(dstPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE)
      fs.truncateSync(outFile.fd)
      while (true) {
        const buffer = new ArrayBuffer(bufSize)
        const num = fs.readSync(file.fd, buffer)
        if (num <= 0) {
          break
        }
        fs.writeSync(outFile.fd, buffer, { length: num })
      }
      fs.closeSync(outFile)
      fs.closeSync(file)
      return stat.size
    } catch (e) {
      LogUtil.e('FileUtil', `copyFile error ${JSON.stringify(e)}`)
    }
    return -1
  }

  /**
   * 将 rawfile 资源保存到目标路径。
   * @param context 应用上下文。
   * @param rawfile rawfile 资源路径。
   * @param dstPath 目标文件路径。
   * @returns 保存成功返回写入字节数，失败返回 -1。
   */
  public static saveRawFile(context: Context, rawfile: string, dstPath: string): number {
    try {
      const content = context.resourceManager.getRawFileContentSync(rawfile)
      const buffer = content.buffer
      const outFile = fs.openSync(dstPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE)
      fs.truncateSync(outFile.fd)
      fs.writeSync(outFile.fd, buffer)
      fs.closeSync(outFile)
      return buffer.byteLength
    } catch (e) {
      LogUtil.e('FileUtil', `saveRawFile error ${JSON.stringify(e)}`)
    }
    return -1
  }

  /**
   * 判断文件或目录是否存在。
   * @param path 文件或目录路径。
   * @returns 存在返回 true，否则返回 false。
   */
  public static isExists(path?: string): boolean {
    if (!path) {
      return false
    }
    try {
      return fs.accessSync(path)
    } catch (_e) {
      return false
    }
  }

  /**
   * 删除指定文件或目录，目录会递归删除。
   * @param folder 文件或目录路径。
   */
  public static deleteFolder(folder?: string): void {
    if (!folder) {
      return
    }
    try {
      if (!fs.accessSync(folder)) {
        return
      }
      const stat = fs.statSync(folder)
      if (stat.isDirectory()) {
        FileUtil.deleteDirContents(folder)
        fs.rmdirSync(folder)
      } else {
        fs.unlinkSync(folder)
      }
    } catch (e) {
      LogUtil.w('FileUtil', `deleteFolder error ${JSON.stringify(e)}`)
    }
  }

  /**
   * 递归删除目录下的所有文件和子目录，不删除目录本身。
   * @param dirPath 目录路径。
   */
  public static deleteDirContents(dirPath: string): void {
    let files: Array<string>
    try {
      files = fs.listFileSync(dirPath)
    } catch (e) {
      LogUtil.e('FileUtil', `deleteDirContents listFile error ${JSON.stringify(e)}`)
      return
    }
    for (const fileName of files) {
      const fullPath = `${dirPath}/${fileName}`
      try {
        const stat = fs.statSync(fullPath)
        if (stat.isDirectory()) {
          FileUtil.deleteDirContents(fullPath)
          fs.rmdirSync(fullPath)
        } else {
          fs.unlinkSync(fullPath)
        }
      } catch (e) {
        LogUtil.e('FileUtil', `deleteDirContents error ${JSON.stringify(e)}`)
      }
    }
  }

  /**
   * 判断扩展名是否属于支持的图片类型。
   * @param value 文件扩展名，支持带点号或不带点号。
   * @returns 属于支持的图片类型返回 true，否则返回 false。
   */
  public static isImageByType(value: string): boolean {
    const imageType = value.startsWith('.') ? value.substring(1) : value
    return IMAGE_TYPE_SET.has(imageType.toLowerCase())
  }
}
