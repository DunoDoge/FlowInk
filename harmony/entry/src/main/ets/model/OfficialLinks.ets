import { manualLocaleForLanguage } from './LocaleCatalog';

/**
 * 关于页与帮助里的正式外部地址。
 *
 * Issues 在仓库里尚未开启，保持空字符串，关于页就不会展示无效链接。
 * 手册已部署到 GitHub Pages 的项目路径；该 HTTPS 基地址在线上验证后填入。
 * 若以后地址失效，入口仍会明确提示“暂不可用”而不会回退旧链接。
 */
export const FLOWINK_SOURCE_URL: string = 'https://github.com/DunoDoge/FlowInk';
export const FLOWINK_ISSUES_URL: string = '';
export const FLOWINK_UPSTREAM_URL: string = 'https://github.com/federicoiosue/Omni-Notes';
export const OFFICIAL_MANUAL_BASE_URL: string = 'https://dunodoge.github.io/FlowInk/manual';

export class OfficialLink {
  labelResource: string = '';
  url: string = '';

  constructor(labelResource: string, url: string) {
    this.labelResource = labelResource;
    this.url = url;
  }
}

/** 当前对外可点的关于页项目链接；空地址不会进入列表。 */
export function officialProjectLinks(): OfficialLink[] {
  const links: OfficialLink[] = [];
  if (FLOWINK_SOURCE_URL !== '') {
    links.push(new OfficialLink('flowink_about_source', FLOWINK_SOURCE_URL));
  }
  if (FLOWINK_ISSUES_URL !== '') {
    links.push(new OfficialLink('flowink_about_feedback', FLOWINK_ISSUES_URL));
  }
  return links;
}

function usableHttpsBase(baseUrl: string): string {
  const trimmed = baseUrl.trim().replace(/\/+$/, '');
  return trimmed.startsWith('https://') ? trimmed : '';
}

/**
 * 按界面语言取手册地址；未启用、未提供译本或基地址不是 HTTPS 时返回空字符串。
 * 基地址不写进多语言资源，路径只由语言目录决定。
 */
export function manualUrlForLanguage(languageTag: string, baseUrl: string = OFFICIAL_MANUAL_BASE_URL): string {
  const base = usableHttpsBase(baseUrl);
  if (base === '') {
    return '';
  }
  return `${base}/${manualLocaleForLanguage(languageTag)}/`;
}
