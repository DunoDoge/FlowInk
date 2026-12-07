import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import javax.crypto.Cipher;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.DESKeySpec;

/**
 * 生成鸿蒙版安卓兼容加解密模块的对照数据：不补零的 MD5、DES/ECB/PKCS5 与安卓 Base64.DEFAULT。
 */
public class CryptoOracle {
  static String md5(String text) throws Exception {
    byte[] digest = MessageDigest.getInstance("MD5").digest(text.getBytes(StandardCharsets.UTF_8));
    StringBuilder hex = new StringBuilder();
    for (byte b : digest) {
      hex.append(Integer.toHexString(0xFF & b));
    }
    return hex.toString();
  }

  /** 安卓 Base64.DEFAULT：每 76 个字符换行，行尾 \n，最后一行也有换行。 */
  static String androidBase64(byte[] bytes) {
    String raw = java.util.Base64.getEncoder().encodeToString(bytes);
    StringBuilder result = new StringBuilder();
    for (int i = 0; i < raw.length(); i += 76) {
      result.append(raw, i, Math.min(raw.length(), i + 76)).append('\n');
    }
    return result.toString();
  }

  static byte[] des(byte[] input, String password, int mode) throws Exception {
    byte[] keyBytes = password.getBytes(StandardCharsets.UTF_8);
    if (keyBytes.length < 8) {
      return null;
    }
    DESKeySpec keySpec = new DESKeySpec(keyBytes);
    Cipher cipher = Cipher.getInstance("DES");
    cipher.init(mode, SecretKeyFactory.getInstance("DES").generateSecret(keySpec));
    return cipher.doFinal(input);
  }

  static String escape(String text) {
    StringBuilder result = new StringBuilder();
    for (char c : text.toCharArray()) {
      if (c == '\n') {
        result.append("\\n");
      } else if (c == '\\') {
        result.append("\\\\");
      } else if (c == '\'') {
        result.append("\\'");
      } else if (c < 0x20 || c > 0x7e) {
        result.append(String.format("\\u%04x", (int) c));
      } else {
        result.append(c);
      }
    }
    return result.toString();
  }

  public static void main(String[] args) throws Exception {
    String password = "12345uselessPasswords";
    String[] texts = {
      "Today is a - good - day to test useless things!",
      "今天是个好日子，用来测试加密。",
      "",
      "Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod tempor incididunt "
          + "ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation "
          + "ullamco laboris nisi ut aliquip ex ea commodo consequat.",
      "emoji 😀 与换行\n第二行",
    };
    StringBuilder output = new StringBuilder();
    output.append("password\t").append(escape(password)).append('\n');
    output.append("md5\t").append(md5(password)).append('\n');
    for (String text : texts) {
      byte[] encrypted = des(text.getBytes(StandardCharsets.UTF_8), password, Cipher.ENCRYPT_MODE);
      output.append("case\t").append(escape(text)).append('\t').append(escape(androidBase64(encrypted)))
          .append('\n');
    }
    // 找一个摘要里有前导零字节的输入，验证“不补零”的写法
    for (int i = 0; i < 100000; i++) {
      String candidate = "note" + i;
      byte[] digest = MessageDigest.getInstance("MD5").digest(candidate.getBytes(StandardCharsets.UTF_8));
      boolean leadingZero = false;
      for (byte b : digest) {
        if ((0xFF & b) < 0x10) {
          leadingZero = true;
          break;
        }
      }
      if (leadingZero) {
        output.append("leadingZero\t").append(candidate).append('\t').append(md5(candidate)).append('\t');
        StringBuilder padded = new StringBuilder();
        for (byte b : digest) {
          padded.append(String.format("%02x", 0xFF & b));
        }
        output.append(padded).append('\n');
        break;
      }
    }
    java.nio.file.Files.write(java.nio.file.Paths.get("crypto.tsv"),
        output.toString().getBytes(StandardCharsets.UTF_8));
  }
}
