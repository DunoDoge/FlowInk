/**
 * 安卓兼容加解密的对照数据：Java 的 DES/ECB/PKCS5Padding、MessageDigest 与安卓 Base64.DEFAULT
 * 的实际输出。由 tools/crypto-oracle/ 生成，请勿手改。
 */

/** 安卓 SecurityTest 里用的密码。 */
export const CRYPTO_PASSWORD: string = "12345uselessPasswords";

/** 该密码的 MD5 文本形式，与安卓版一样不补前导零。 */
export const CRYPTO_PASSWORD_MD5: string = "6a496d932873f82cca5d2189a48f54";

/** 一个明文及其对应的密文（安卓 Base64.DEFAULT 写法）。 */
export class CryptoCase {
  text: string = '';
  cipher: string = '';
}

export const CRYPTO_CASES: CryptoCase[] = [
  { text: "Today is a - good - day to test useless things!", cipher: "WKgeYOQsWwHmOLMd4irZX5cKYcf22bfRK0YxoqRWYqUSg2rhP7c4yfNnR+FiahxI\n" },
  { text: "今天是个好日子，用来测试加密。", cipher: "UX6IwCioQ9p0SIjbbzU3+d4T6f4/VjMGTeaW8QIiU+SRu1o9HSJ0jtrmMm81l2Gs\n" },
  { text: "", cipher: "gISnTOYQ05s=\n" },
  { text: "Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.", cipher: "z29zRU6alyoz1Jen5LBB5omNjG7Z9+AyKmp6ALMZnkAtNdbH4JPL55W0ykug73+Z5rExr7lMIIEv\npeaep16PGleWzFTV9Tl7xKN+ekMvOkMH68mkxhnnHHcDWNvF+G0nTuysdzTUU6C1kE+XroMWCaMD\nbOHocXk+h0bNrjIII49Bq6WkspTuu96luTHaQKBJZyvk+9VliowN+xHbKW/+yaED/hYGdHc03caj\n5BGsO5Q1ha/gqYCDq1UPXjVw2XL89RmRi1N4ECv0oHz0+6NdAhDuC4eJ8Xoxni5RzoXgsXzCEyFV\nmHPWtICEp0zmENOb\n" },
  { text: "emoji 😀 与换行\n第二行", cipher: "m1G3ZE1TglMjj4AN/21FVSPoj3CZnmafWgG0cpMh26s=\n" },
];

/** 摘要里有前导零字节的输入：不补零的写法比补零的写法少一个字符。 */
export const MD5_LEADING_ZERO_TEXT: string = "note0";
export const MD5_LEADING_ZERO_UNPADDED: string = "65b29a77142a5c237d7b21c05b72157";
export const MD5_LEADING_ZERO_PADDED: string = "65b29a77142a5c237d7b21c005b72157";
