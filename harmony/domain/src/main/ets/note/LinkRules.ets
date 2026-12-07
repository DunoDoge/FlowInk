/**
 * 正文里的链接识别（任务 6.6）。安卓版用 TextView 的自动链接（网址、邮箱、电话）加上自己的标签点击；
 * 这里把识别规则写成纯函数，界面上按识别结果分段渲染，点按时弹出“打开”与“复制”。
 *
 * 与安卓版的差别：电话的判定是近似实现（连续数字，允许空格、括号、点与横线，至少 6 位数字），
 * 不追求与系统的 Linkify 完全一致；网址只认 http/https/ftp 与 www. 开头的写法。
 */

export enum LinkKind {
  Url = 0,
  Email = 1,
  Phone = 2,
  Hashtag = 3,
}

/** 识别出的一段链接。 */
export class LinkSpan {
  kind: LinkKind = LinkKind.Url;
  /** 原文里的链接文字。 */
  text: string = '';
  start: number = 0;
  end: number = 0;

  constructor(kind: LinkKind = LinkKind.Url, text: string = '', start: number = 0, end: number = 0) {
    this.kind = kind;
    this.text = text;
    this.start = start;
    this.end = end;
  }
}

/** 网址、邮箱、电话、标签的匹配规则。标签放在最后，避免把邮箱里的 # 当成标签。 */
const URL_PATTERN = /(?:https?:\/\/|ftp:\/\/|www\.)[^\s<>"'，。；、]+/gi;
const EMAIL_PATTERN = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/g;
const PHONE_PATTERN = /\+?\d[\d\s().-]{4,}\d/g;
const HASHTAG_PATTERN = /#[\p{L}\p{M}\p{N}_]+/gu;

function pushMatches(text: string, pattern: RegExp, kind: LinkKind, spans: LinkSpan[]): void {
  // 每次都从头匹配，避免全局正则的 lastIndex 在多次调用间残留
  const regex = new RegExp(pattern.source, pattern.flags);
  let match = regex.exec(text);
  while (match !== null) {
    const matched = match[0];
    spans.push(new LinkSpan(kind, trimTrailingPunctuation(matched), match.index,
      match.index + trimTrailingPunctuation(matched).length));
    match = regex.exec(text);
  }
}

/** 去掉链接末尾被句子带上的标点。 */
export function trimTrailingPunctuation(text: string): string {
  let result = text;
  while (result.length > 0) {
    const last = result.charAt(result.length - 1);
    if (last === '.' || last === ',' || last === ';' || last === ':' || last === '!' || last === '?'
      || last === ')' || last === ']' || last === '。' || last === '，' || last === '；' || last === '：') {
      result = result.substring(0, result.length - 1);
    } else {
      break;
    }
  }
  return result;
}

function digitsIn(text: string): number {
  let count = 0;
  for (let i = 0; i < text.length; i++) {
    const code = text.charCodeAt(i);
    if (code >= 0x30 && code <= 0x39) {
      count++;
    }
  }
  return count;
}

/**
 * 找出文本里的全部链接，按出现位置排序，重叠的只保留先出现的那一段。
 * 电话要求至少 6 位数字，避免把年份、清单序号之类当成电话。
 */
export function findLinks(text: string): LinkSpan[] {
  const candidates: LinkSpan[] = [];
  pushMatches(text, URL_PATTERN, LinkKind.Url, candidates);
  pushMatches(text, EMAIL_PATTERN, LinkKind.Email, candidates);
  pushMatches(text, PHONE_PATTERN, LinkKind.Phone, candidates);
  pushMatches(text, HASHTAG_PATTERN, LinkKind.Hashtag, candidates);
  candidates.sort((left, right) => left.start - right.start);
  const result: LinkSpan[] = [];
  let lastEnd = -1;
  for (const span of candidates) {
    if (span.text === '' || span.start < lastEnd) {
      continue;
    }
    if (span.kind === LinkKind.Phone && digitsIn(span.text) < 6) {
      continue;
    }
    result.push(span);
    lastEnd = span.end;
  }
  return result;
}

/**
 * 点击链接时要打开的目标。网址原样打开；邮箱与电话加上协议；标签交给应用内的筛选。
 */
export function linkTarget(span: LinkSpan): string {
  switch (span.kind) {
    case LinkKind.Email:
      return `mailto:${span.text}`;
    case LinkKind.Phone:
      return `tel:${span.text.replace(/[^\d+]/g, '')}`;
    case LinkKind.Hashtag:
      return span.text;
    default:
      return span.text.startsWith('www.') ? `http://${span.text}` : span.text;
  }
}

/** 是否是可以在应用内处理的标签链接。 */
export function isHashtag(span: LinkSpan): boolean {
  return span.kind === LinkKind.Hashtag;
}
