/**
 * 一个够用的 JSON 读写器。用来读写安卓版备份的笔记文件，需要按 Gson 的习惯宽容地读
 * （数字与字符串互相容忍），并且不依赖任何系统能力，可以在主机单测里运行。
 */

/** 节点的种类。 */
export enum JsonKind {
  Null = 0,
  Boolean = 1,
  Number = 2,
  String = 3,
  Array = 4,
  Object = 5,
}

export class JsonValue {
  kind: JsonKind = JsonKind.Null;
  booleanValue: boolean = false;
  numberValue: number = 0;
  stringValue: string = '';
  items: JsonValue[] = [];
  fields: Map<string, JsonValue> = new Map<string, JsonValue>();

  /** 取对象的一个字段；不存在或者不是对象时返回 null。 */
  get(key: string): JsonValue | null {
    if (this.kind !== JsonKind.Object) {
      return null;
    }
    const value = this.fields.get(key);
    return value === undefined ? null : value;
  }
}

class JsonParser {
  private text: string = '';
  private position: number = 0;

  constructor(text: string) {
    this.text = text;
  }

  parse(): JsonValue | null {
    const value = this.parseValue();
    if (value === null) {
      return null;
    }
    this.skipWhitespace();
    return this.position === this.text.length ? value : null;
  }

  private skipWhitespace(): void {
    while (this.position < this.text.length) {
      const char = this.text.charAt(this.position);
      if (char === ' ' || char === '\t' || char === '\n' || char === '\r') {
        this.position++;
      } else {
        break;
      }
    }
  }

  private parseValue(): JsonValue | null {
    this.skipWhitespace();
    if (this.position >= this.text.length) {
      return null;
    }
    const char = this.text.charAt(this.position);
    if (char === '{') {
      return this.parseObject();
    }
    if (char === '[') {
      return this.parseArray();
    }
    if (char === '"') {
      const text = this.parseString();
      if (text === null) {
        return null;
      }
      const value = new JsonValue();
      value.kind = JsonKind.String;
      value.stringValue = text;
      return value;
    }
    if (this.text.startsWith('true', this.position)) {
      this.position += 4;
      const value = new JsonValue();
      value.kind = JsonKind.Boolean;
      value.booleanValue = true;
      return value;
    }
    if (this.text.startsWith('false', this.position)) {
      this.position += 5;
      const value = new JsonValue();
      value.kind = JsonKind.Boolean;
      value.booleanValue = false;
      return value;
    }
    if (this.text.startsWith('null', this.position)) {
      this.position += 4;
      return new JsonValue();
    }
    return this.parseNumber();
  }

  private parseObject(): JsonValue | null {
    const value = new JsonValue();
    value.kind = JsonKind.Object;
    this.position++;
    this.skipWhitespace();
    if (this.position < this.text.length && this.text.charAt(this.position) === '}') {
      this.position++;
      return value;
    }
    while (this.position < this.text.length) {
      this.skipWhitespace();
      if (this.text.charAt(this.position) !== '"') {
        return null;
      }
      const key = this.parseString();
      if (key === null) {
        return null;
      }
      this.skipWhitespace();
      if (this.text.charAt(this.position) !== ':') {
        return null;
      }
      this.position++;
      const item = this.parseValue();
      if (item === null) {
        return null;
      }
      value.fields.set(key, item);
      this.skipWhitespace();
      const separator = this.text.charAt(this.position);
      this.position++;
      if (separator === '}') {
        return value;
      }
      if (separator !== ',') {
        return null;
      }
    }
    return null;
  }

  private parseArray(): JsonValue | null {
    const value = new JsonValue();
    value.kind = JsonKind.Array;
    this.position++;
    this.skipWhitespace();
    if (this.position < this.text.length && this.text.charAt(this.position) === ']') {
      this.position++;
      return value;
    }
    while (this.position < this.text.length) {
      const item = this.parseValue();
      if (item === null) {
        return null;
      }
      value.items.push(item);
      this.skipWhitespace();
      const separator = this.text.charAt(this.position);
      this.position++;
      if (separator === ']') {
        return value;
      }
      if (separator !== ',') {
        return null;
      }
    }
    return null;
  }

  private parseString(): string | null {
    this.position++;
    let result = '';
    while (this.position < this.text.length) {
      const char = this.text.charAt(this.position);
      this.position++;
      if (char === '"') {
        return result;
      }
      if (char === '\\') {
        if (this.position >= this.text.length) {
          return null;
        }
        const escape = this.text.charAt(this.position);
        this.position++;
        switch (escape) {
          case '"':
            result += '"';
            break;
          case '\\':
            result += '\\';
            break;
          case '/':
            result += '/';
            break;
          case 'b':
            result += '\b';
            break;
          case 'f':
            result += '\f';
            break;
          case 'n':
            result += '\n';
            break;
          case 'r':
            result += '\r';
            break;
          case 't':
            result += '\t';
            break;
          case 'u': {
            if (this.position + 4 > this.text.length) {
              return null;
            }
            const hex = this.text.substring(this.position, this.position + 4);
            if (!/^[0-9a-fA-F]{4}$/.test(hex)) {
              return null;
            }
            result += String.fromCharCode(parseInt(hex, 16));
            this.position += 4;
            break;
          }
          default:
            return null;
        }
      } else {
        result += char;
      }
    }
    return null;
  }

  private parseNumber(): JsonValue | null {
    const start = this.position;
    if (this.text.charAt(this.position) === '-') {
      this.position++;
    }
    while (this.position < this.text.length && /[0-9]/.test(this.text.charAt(this.position))) {
      this.position++;
    }
    if (this.position < this.text.length && this.text.charAt(this.position) === '.') {
      this.position++;
      while (this.position < this.text.length && /[0-9]/.test(this.text.charAt(this.position))) {
        this.position++;
      }
    }
    if (this.position < this.text.length) {
      const char = this.text.charAt(this.position);
      if (char === 'e' || char === 'E') {
        this.position++;
        if (this.position < this.text.length) {
          const sign = this.text.charAt(this.position);
          if (sign === '+' || sign === '-') {
            this.position++;
          }
        }
        while (this.position < this.text.length && /[0-9]/.test(this.text.charAt(this.position))) {
          this.position++;
        }
      }
    }
    const literal = this.text.substring(start, this.position);
    if (!/^-?\d+(\.\d+)?([eE][+-]?\d+)?$/.test(literal)) {
      return null;
    }
    const value = new JsonValue();
    value.kind = JsonKind.Number;
    value.numberValue = Number(literal);
    return value;
  }
}

/** 解析一段 JSON。语法不对时返回 null。 */
export function parseJson(text: string): JsonValue | null {
  return new JsonParser(text).parse();
}

/** 按 Gson 的习惯转义字符串：引号、反斜杠与控制字符。 */
export function jsonString(text: string): string {
  let result = '"';
  for (let i = 0; i < text.length; i++) {
    const char = text.charAt(i);
    const code = text.charCodeAt(i);
    switch (char) {
      case '"':
        result += '\\"';
        break;
      case '\\':
        result += '\\\\';
        break;
      case '\n':
        result += '\\n';
        break;
      case '\r':
        result += '\\r';
        break;
      case '\t':
        result += '\\t';
        break;
      case '\b':
        result += '\\b';
        break;
      case '\f':
        result += '\\f';
        break;
      default:
        if (code < 0x20 || char === '\u2028' || char === '\u2029') {
          let hex = code.toString(16);
          while (hex.length < 4) {
            hex = `0${hex}`;
          }
          result += `\\u${hex}`;
        } else {
          result += char;
        }
        break;
    }
  }
  return `${result}"`;
}

/** 按 Gson 的写法格式化小数：整数值也带上 “.0”。 */
export function jsonDouble(value: number): string {
  if (Number.isInteger(value)) {
    return `${value}.0`;
  }
  return String(value);
}
