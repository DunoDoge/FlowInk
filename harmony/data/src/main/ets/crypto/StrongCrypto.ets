import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { base64Of, bytesOfBase64, ContentEnvelope } from '../store/ContentEnvelope';

/**
 * 锁定笔记的强加密，按设计 D5：
 *
 * - 数据密钥（DEK）随机生成，用于加密正文：AES-256-GCM，初始向量 12 字节，校验值 16 字节
 * - 口令经 PBKDF2 派生出口令密钥（KEK），再用它把 DEK 封装后存进首选项
 * - 改口令只需重新封装 DEK，正文不用重新加密，从结构上避免了安卓版“改密码导致二次加密”的问题
 *
 * 与设计的差异：封装后的 DEK 暂存在首选项里，还没有放进系统的关键资产存储；
 * 接入关键资产存储安排在锁定功能批次（任务组 8），届时一起在设备上验证。
 * 本文件依赖系统能力，只能在设备上验证。
 */

const KEY_LENGTH: number = 32;
const IV_LENGTH: number = 12;
const TAG_LENGTH: number = 16;
const SALT_LENGTH: number = 16;
const PBKDF2_ITERATIONS: number = 100000;
const PREFERENCES_NAME: string = 'flowink_settings';
const PREF_WRAPPED_DATA_KEY: string = 'locked_data_key';
const PREF_DATA_KEY_SALT: string = 'locked_data_key_salt';
const PREF_DATA_KEY_IV: string = 'locked_data_key_iv';

/** 解锁后的数据密钥与封装参数。 */
class DataKey {
  key: Uint8Array = new Uint8Array(0);
  salt: Uint8Array = new Uint8Array(0);
}

let dataKey: DataKey | null = null;
let preferencesStore: preferences.Preferences | null = null;

function requireStore(): preferences.Preferences {
  if (preferencesStore === null) {
    throw new Error('加密模块尚未初始化');
  }
  return preferencesStore;
}

/** 生成随机字节。 */
export async function randomBytes(length: number): Promise<Uint8Array> {
  const blob = await cryptoFramework.createRandom().generateRandom(length);
  return new Uint8Array(blob.data);
}

/** 口令派生密钥。 */
async function deriveKey(password: string, salt: Uint8Array): Promise<Uint8Array> {
  const kdf = cryptoFramework.createKdf('PBKDF2|SHA256');
  const spec: cryptoFramework.PBKDF2Spec = {
    algName: 'PBKDF2',
    password: password,
    salt: salt,
    iterations: PBKDF2_ITERATIONS,
    keySize: KEY_LENGTH,
  };
  const secret = await kdf.generateSecret(spec);
  return new Uint8Array(secret.data);
}

/** AES-256-GCM 加密；返回的密文末尾 16 字节是校验值。 */
async function encryptBytes(keyBytes: Uint8Array, plain: Uint8Array): Promise<ContentEnvelope> {
  const key = await cryptoFramework.createSymKeyGenerator('AES256').convertKey({ data: keyBytes });
  const iv = await randomBytes(IV_LENGTH);
  const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
  const params: cryptoFramework.GcmParamsSpec = {
    algName: 'GcmParamsSpec',
    iv: { data: iv },
    aad: { data: new Uint8Array(0) },
    authTag: { data: new Uint8Array(TAG_LENGTH) },
  };
  await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
  const encrypted = await cipher.doFinal({ data: plain });
  const envelope = new ContentEnvelope();
  envelope.iv = Array.from(iv);
  envelope.cipher = Array.from(new Uint8Array(encrypted.data));
  return envelope;
}

/** AES-256-GCM 解密；密钥不对或内容被改过时返回 null。 */
async function decryptBytes(keyBytes: Uint8Array, envelope: ContentEnvelope): Promise<Uint8Array | null> {
  if (envelope.cipher.length <= TAG_LENGTH) {
    return null;
  }
  const key = await cryptoFramework.createSymKeyGenerator('AES256').convertKey({ data: keyBytes });
  const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
  const body = envelope.cipher.slice(0, envelope.cipher.length - TAG_LENGTH);
  const tag = envelope.cipher.slice(envelope.cipher.length - TAG_LENGTH);
  const params: cryptoFramework.GcmParamsSpec = {
    algName: 'GcmParamsSpec',
    iv: { data: new Uint8Array(envelope.iv) },
    aad: { data: new Uint8Array(0) },
    authTag: { data: new Uint8Array(tag) },
  };
  try {
    await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
    const decrypted = await cipher.doFinal({ data: new Uint8Array(body) });
    return new Uint8Array(decrypted.data);
  } catch (error) {
    return null;
  }
}

async function openPreferences(context: common.Context): Promise<preferences.Preferences> {
  if (preferencesStore === null) {
    preferencesStore = await preferences.getPreferences(context, PREFERENCES_NAME);
  }
  return requireStore();
}

async function readBase64(store: preferences.Preferences, key: string): Promise<Uint8Array | null> {
  const stored = await store.get(key, '');
  if (typeof stored !== 'string' || stored === '') {
    return null;
  }
  const bytes = bytesOfBase64(stored);
  return bytes === null ? null : new Uint8Array(bytes);
}

/** 是否已经设置过口令（存在封装好的数据密钥）。 */
export async function hasPassword(context: common.Context): Promise<boolean> {
  const store = await openPreferences(context);
  const wrapped = await store.get(PREF_WRAPPED_DATA_KEY, '');
  return typeof wrapped === 'string' && wrapped !== '';
}

/**
 * 用口令解封数据密钥。
 * @returns 口令是否正确
 */
export async function unlockWithPassword(context: common.Context, password: string): Promise<boolean> {
  const store = await openPreferences(context);
  const wrapped = await readBase64(store, PREF_WRAPPED_DATA_KEY);
  const salt = await readBase64(store, PREF_DATA_KEY_SALT);
  const iv = await readBase64(store, PREF_DATA_KEY_IV);
  if (wrapped === null || salt === null || iv === null) {
    return false;
  }
  const kek = await deriveKey(password, salt);
  const envelope = new ContentEnvelope();
  envelope.iv = Array.from(iv);
  envelope.cipher = Array.from(wrapped);
  const dek = await decryptBytes(kek, envelope);
  if (dek === null || dek.length !== KEY_LENGTH) {
    return false;
  }
  const unlocked = new DataKey();
  unlocked.key = dek;
  unlocked.salt = salt;
  dataKey = unlocked;
  return true;
}

/** 首次设置口令：生成数据密钥，用口令封装后存起来。 */
export async function setPassword(context: common.Context, password: string): Promise<void> {
  const store = await openPreferences(context);
  const salt = await randomBytes(SALT_LENGTH);
  const kek = await deriveKey(password, salt);
  const dek = await randomBytes(KEY_LENGTH);
  const envelope = await encryptBytes(kek, dek);
  await store.put(PREF_WRAPPED_DATA_KEY, base64Of(new Uint8Array(envelope.cipher)));
  await store.put(PREF_DATA_KEY_SALT, base64Of(salt));
  await store.put(PREF_DATA_KEY_IV, base64Of(new Uint8Array(envelope.iv)));
  await store.flush();
  const created = new DataKey();
  created.key = dek;
  created.salt = salt;
  dataKey = created;
}

/**
 * 修改口令：先解开数据密钥，再用新口令重新封装。正文不用重新加密。
 * @returns 旧口令是否正确
 */
export async function changePassword(context: common.Context, oldPassword: string,
  newPassword: string): Promise<boolean> {
  if (!(await unlockWithPassword(context, oldPassword))) {
    return false;
  }
  const current = dataKey;
  if (current === null) {
    return false;
  }
  const store = await openPreferences(context);
  const salt = await randomBytes(SALT_LENGTH);
  const kek = await deriveKey(newPassword, salt);
  const envelope = await encryptBytes(kek, current.key);
  await store.put(PREF_WRAPPED_DATA_KEY, base64Of(new Uint8Array(envelope.cipher)));
  await store.put(PREF_DATA_KEY_SALT, base64Of(salt));
  await store.put(PREF_DATA_KEY_IV, base64Of(new Uint8Array(envelope.iv)));
  await store.flush();
  const updated = new DataKey();
  updated.key = current.key;
  updated.salt = salt;
  dataKey = updated;
  return true;
}

/** 忘记口令：本设备已解锁时移除封装的数据密钥，之后用明文保存。 */
export async function removePassword(context: common.Context): Promise<void> {
  const store = await openPreferences(context);
  await store.delete(PREF_WRAPPED_DATA_KEY);
  await store.delete(PREF_DATA_KEY_SALT);
  await store.delete(PREF_DATA_KEY_IV);
  await store.flush();
  dataKey = null;
}

/** 是否已解锁（内存里有数据密钥）。 */
export function isUnlocked(): boolean {
  return dataKey !== null;
}

/** 锁上：丢掉内存里的数据密钥。 */
export function lock(): void {
  dataKey = null;
}

/**
 * 加密一段正文，返回带 `ENC1:` 前缀的存储形式；还没解锁时返回 null。
 */
export async function encryptContent(plain: string): Promise<string | null> {
  const current = dataKey;
  if (current === null) {
    return null;
  }
  const envelope = await encryptBytes(current.key, new Uint8Array(utf8ToBytes(plain)));
  const stored = new ContentEnvelope();
  stored.iv = envelope.iv;
  stored.cipher = envelope.cipher;
  return `ENC1:${base64Of(new Uint8Array(stored.iv.concat(stored.cipher)))}`;
}

/** 解密一段正文；不是鸿蒙版加密的内容或还没解锁时返回 null。 */
export async function decryptContent(content: string): Promise<string | null> {
  const current = dataKey;
  if (current === null || !content.startsWith('ENC1:')) {
    return null;
  }
  const bytes = bytesOfBase64(content.substring('ENC1:'.length));
  if (bytes === null || bytes.length < IV_LENGTH + TAG_LENGTH) {
    return null;
  }
  const envelope = new ContentEnvelope();
  envelope.iv = bytes.slice(0, IV_LENGTH);
  envelope.cipher = bytes.slice(IV_LENGTH);
  const plain = await decryptBytes(current.key, envelope);
  return plain === null ? null : utf8FromBytes(plain);
}

/** UTF-8 编码。 */
function utf8ToBytes(text: string): number[] {
  const bytes: number[] = [];
  for (let i = 0; i < text.length; i++) {
    let code = text.charCodeAt(i);
    if (code >= 0xd800 && code <= 0xdbff && i + 1 < text.length) {
      const low = text.charCodeAt(i + 1);
      if (low >= 0xdc00 && low <= 0xdfff) {
        code = 0x10000 + ((code - 0xd800) << 10) + (low - 0xdc00);
        i++;
      }
    }
    if (code < 0x80) {
      bytes.push(code);
    } else if (code < 0x800) {
      bytes.push(0xc0 | (code >> 6), 0x80 | (code & 0x3f));
    } else if (code < 0x10000) {
      bytes.push(0xe0 | (code >> 12), 0x80 | ((code >> 6) & 0x3f), 0x80 | (code & 0x3f));
    } else {
      bytes.push(0xf0 | (code >> 18), 0x80 | ((code >> 12) & 0x3f), 0x80 | ((code >> 6) & 0x3f),
        0x80 | (code & 0x3f));
    }
  }
  return bytes;
}

/** UTF-8 解码，不合法的字节换成替代字符。 */
function utf8FromBytes(bytes: Uint8Array): string {
  let result = '';
  let i = 0;
  while (i < bytes.length) {
    const first = bytes[i];
    let code = 0;
    let extra = 0;
    if (first < 0x80) {
      code = first;
    } else if (first >= 0xc2 && first <= 0xdf) {
      code = first & 0x1f;
      extra = 1;
    } else if (first >= 0xe0 && first <= 0xef) {
      code = first & 0x0f;
      extra = 2;
    } else if (first >= 0xf0 && first <= 0xf4) {
      code = first & 0x07;
      extra = 3;
    } else {
      result += '\ufffd';
      i++;
      continue;
    }
    if (i + extra >= bytes.length) {
      result += '\ufffd';
      break;
    }
    for (let k = 1; k <= extra; k++) {
      code = (code << 6) | (bytes[i + k] & 0x3f);
    }
    result += String.fromCodePoint(code);
    i += extra + 1;
  }
  return result;
}
