# 加解密对照数据

生成 `domain/src/test/backup/AndroidCryptoOracle.ets` 与 `domain/src/main/ets/backup/DesTables.ets`，用来验证与安卓版兼容的加解密。

需要 JDK（DevEco Studio 自带的即可）与 bcprov 的源码包（`org/bouncycastle/crypto/engines/DESEngine.java`，用来取 FIPS 46-3 的置换表）。两者都只在重新生成时需要，日常构建与持续集成不需要。

```bash
# 1. 用 JDK 的 DES、MessageDigest 与安卓风格的 Base64 生成固定样本
javac -encoding UTF-8 -d . CryptoOracle.java
java -cp . CryptoOracle            # 在当前目录生成 crypto.tsv

# 2. 把 crypto.tsv 转成 ArkTS 夹具（脚本里的字段解析见 build-crypto-fixture.mjs）
node tools/crypto-oracle/build-fixture.mjs crypto.tsv

# 3. 重新生成 DES 的置换表（可选，常量已入库）
node tools/crypto-oracle/build-tables.mjs <DESEngine.java 的路径>
```

`CryptoOracle` 覆盖：安卓 `SecurityTest` 用到的密码与文本、中文、emoji、换行、空字符串、长文本，以及一个摘要带前导零字节的输入（用来验证“不补零”的 MD5 写法）。
