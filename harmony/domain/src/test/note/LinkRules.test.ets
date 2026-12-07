import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import {
  LinkKind,
  LinkSpan,
  findLinks,
  isHashtag,
  linkTarget,
  trimTrailingPunctuation,
} from '../../main/ets/note/LinkRules';

/** 正文里的链接识别（任务 6.6）。 */
export default function linkRulesTest() {
  describe('LinkRulesTest', () => {
    it('findsWebUrls', 0, () => {
      const spans = findLinks('访问 https://example.com/a?b=1 看看');
      eq(spans.length, 1, '一段网址');
      eq(spans[0].kind, LinkKind.Url, '网址');
      eq(spans[0].text, 'https://example.com/a?b=1', '原文');
      eq(spans[0].start, 3, '起始位置');
      eq(linkTarget(spans[0]), 'https://example.com/a?b=1', '原样打开');
    });

    it('addsSchemeToBareWww', 0, () => {
      const spans = findLinks('去 www.example.com 看看吧');
      eq(spans[0].text, 'www.example.com', '识别 www.');
      eq(linkTarget(spans[0]), 'http://www.example.com', '补上 http://');
    });

    it('trimsTrailingPunctuation', 0, () => {
      eq(trimTrailingPunctuation('example.com.'), 'example.com', '句号');
      eq(trimTrailingPunctuation('a.com，'), 'a.com', '中文逗号');
      eq(trimTrailingPunctuation('(a.com)'), '(a.com', '右括号');
      const spans = findLinks('见 https://example.com。');
      eq(spans[0].text, 'https://example.com', '网址不带句号');
    });

    it('findsEmails', 0, () => {
      const spans = findLinks('写信给 someone@example.com 吧');
      eq(spans.length, 1, '一段邮箱');
      eq(spans[0].kind, LinkKind.Email, '邮箱');
      eq(linkTarget(spans[0]), 'mailto:someone@example.com', '加上 mailto:');
    });

    it('findsPhoneNumbers', 0, () => {
      const spans = findLinks('电话 +39 02 1234567');
      eq(spans.length, 1, '一段电话');
      eq(spans[0].kind, LinkKind.Phone, '电话');
      eq(linkTarget(spans[0]), 'tel:+39021234567', '去掉空格');
    });

    it('ignoresShortNumbers', 0, () => {
      eq(findLinks('2024 年 3 月').length, 0, '年份与序号不算电话');
    });

    it('findsHashtags', 0, () => {
      const spans = findLinks('买牛奶 #shopping #购物');
      eq(spans.length, 2, '两个标签');
      eq(spans[0].text, '#shopping', '英文标签');
      eq(spans[1].text, '#购物', '中文标签');
      ok(isHashtag(spans[0]), '标签链接交给应用内处理');
      eq(linkTarget(spans[0]), '#shopping', '标签原样返回');
    });

    it('sortsByPositionAndDropsOverlaps', 0, () => {
      // 邮箱里含 #？不会，但电话与网址可能重叠，先出现的优先
      const spans = findLinks('a@b.com 然后 https://x.com 然后 #tag');
      eqList(spans.map((span: LinkSpan) => String(span.kind)), ['1', '0', '3'], '按出现顺序：邮箱、网址、标签');
      for (let i = 1; i < spans.length; i++) {
        ok(spans[i].start >= spans[i - 1].end, '链接之间不重叠');
      }
    });

    it('ignoresPlainText', 0, () => {
      eq(findLinks('今天天气不错').length, 0, '没有链接');
      eq(findLinks('').length, 0, '空文本');
    });

    it('handlesTagInsidePhoneLikeText', 0, () => {
      // 电话要求至少 6 位数字，短数字加标签时不误判
      const spans = findLinks('第 3 项 #todo');
      eq(spans.length, 1, '只有标签');
      eq(spans[0].kind, LinkKind.Hashtag, '标签');
    });
  });
}
