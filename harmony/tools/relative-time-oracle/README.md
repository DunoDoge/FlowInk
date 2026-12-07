# 相对时间对照数据

生成 `domain/src/test/time/RelativeTimeOracle.ets`，用来验证 `domain/src/main/ets/time/RelativeTime.ets` 与 prettytime 3.2.7.Final 的输出逐条一致。

需要 JDK 与 prettytime 的 jar（`prettytime-3.2.7.Final.jar`）。两者都只在重新生成时需要。固定参照时间 `1700000000000`，34 种语言 × 33 个时间差。

```bash
javac -cp prettytime-3.2.7.Final.jar -d . Oracle.java
java -cp "prettytime-3.2.7.Final.jar;." Oracle      # 生成 oracle.tsv（UTF-8）
```

```bash
node tools/relative-time-oracle/build-fixture.mjs oracle.tsv
```
