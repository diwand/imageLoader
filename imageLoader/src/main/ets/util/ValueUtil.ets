export class ValueUtil {
  public static number(value?: number, def: number = 0): number {
    if (typeof value === 'number' && !isNaN(value)) {
      return value
    }
    return def
  }
}
