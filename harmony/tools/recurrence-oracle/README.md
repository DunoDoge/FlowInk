# 重复规则对照数据

生成 `domain/src/test/time/RecurrenceOracle.ets`，用来验证 `domain/src/main/ets/time/Recurrence.ets` 与安卓版使用的 ical4j 3.0.11 计算结果一致。

需要 JDK 与 ical4j、commons-lang3、slf4j-api 三个 jar。它们只在重新生成时需要。

```bash
javac -cp "ical4j-3.0.11.jar;commons-lang3-3.9.jar;slf4j-api-1.7.25.jar" -d . RRuleOracle.java
java -cp "ical4j-3.0.11.jar;commons-lang3-3.9.jar;slf4j-api-1.7.25.jar;." RRuleOracle   # 生成 rrule.tsv
```

覆盖 4 个种子时间（普通日、月末、年末、闰日）× 两种“现在”（提醒在将来、提醒已过去 3 天）× 35 条规则（每天、每周、每月、每年、按小时、按分钟、按秒，含 INTERVAL、COUNT、UNTIL、WKST、BYDAY 与带序号的 BYDAY）。

```bash
node tools/recurrence-oracle/build-fixture.mjs rrule.tsv
```

种子时间与结果都用本地时间表示，测试也比较本地时间，所以与运行机器的时区无关。时区取的是生成机器的时区；含夏令时的时区在切换日附近的结果与这里不同。
