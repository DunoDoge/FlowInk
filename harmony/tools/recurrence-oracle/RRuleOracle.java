import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import java.util.TimeZone;
import net.fortuna.ical4j.model.DateTime;
import net.fortuna.ical4j.model.property.RRule;

/**
 * 输出安卓版 RecurrenceHelper.nextReminderFromRecurrenceRule 的实际结果，作为鸿蒙版的对照片据。
 * 用法：javac -cp ical4j.jar RRuleOracle.java && java -cp "ical4j.jar;." RRuleOracle
 */
public class RRuleOracle {
  static final String[] RULES = {
    "FREQ=DAILY;COUNT=30;WKST=MO",
    "FREQ=DAILY;COUNT=30;INTERVAL=3",
    "FREQ=DAILY;INTERVAL=2",
    "FREQ=DAILY;UNTIL=20240401T000000Z",
    "FREQ=DAILY;UNTIL=20240315",
    "FREQ=WEEKLY;BYDAY=MO,WE,FR",
    "FREQ=WEEKLY;BYDAY=MO;INTERVAL=2",
    "FREQ=WEEKLY;COUNT=5;WKST=SU;BYDAY=SU,SA",
    "FREQ=WEEKLY;WKST=MO;BYDAY=MO,TU,TH",
    "FREQ=WEEKLY",
    "FREQ=WEEKLY;INTERVAL=3",
    "FREQ=MONTHLY",
    "FREQ=MONTHLY;BYDAY=1MO",
    "FREQ=MONTHLY;BYDAY=-1FR",
    "FREQ=MONTHLY;BYDAY=TU,TH",
    "FREQ=MONTHLY;INTERVAL=2",
    "FREQ=MONTHLY;COUNT=3;BYDAY=2WE",
    "FREQ=YEARLY",
    "FREQ=YEARLY;BYDAY=1MO",
    "FREQ=YEARLY;INTERVAL=2",
    "FREQ=HOURLY;INTERVAL=6",
    "FREQ=MINUTELY;INTERVAL=90",
    "FREQ=SECONDLY;INTERVAL=45",
    "FREQ=DAILY;UNTIL=20240301",
    "FREQ=DAILY;COUNT=1",
    "FREQ=DAILY;COUNT=2",
    "FREQ=WEEKLY;BYDAY=FR;COUNT=2",
    "FREQ=WEEKLY;BYDAY=SU,MO;WKST=SU",
    "FREQ=WEEKLY;BYDAY=SU,MO;WKST=MO",
    "FREQ=YEARLY;BYDAY=-1SU",
    "FREQ=MONTHLY;BYDAY=5FR",
    "FREQ=WEEKLY;INTERVAL=2;BYDAY=TU,TH;WKST=SU",
    "FREQ=DAILY;INTERVAL=0",
    "FREQ=HOURLY;COUNT=10",
    "RRULE:FREQ=DAILY;COUNT=2",
  };

  static long seed(int index) {
    java.util.Calendar cal = java.util.Calendar.getInstance();
    cal.clear();
    switch (index) {
      case 0: // 2024-03-08 周五 09:15:30.123
        cal.set(2024, java.util.Calendar.MARCH, 8, 9, 15, 30);
        cal.set(java.util.Calendar.MILLISECOND, 123);
        break;
      case 1: // 2024-01-31 周三 08:00:00.500
        cal.set(2024, java.util.Calendar.JANUARY, 31, 8, 0, 0);
        cal.set(java.util.Calendar.MILLISECOND, 500);
        break;
      case 2: // 2024-12-31 周二 23:59:59.900
        cal.set(2024, java.util.Calendar.DECEMBER, 31, 23, 59, 59);
        cal.set(java.util.Calendar.MILLISECOND, 900);
        break;
      default: // 2024-02-29 周四 10:00:00.250
        cal.set(2024, java.util.Calendar.FEBRUARY, 29, 10, 0, 0);
        cal.set(java.util.Calendar.MILLISECOND, 250);
        break;
    }
    return cal.getTimeInMillis();
  }

  static Long next(long reminder, long currentTime, String rule) {
    try {
      RRule parsed = new RRule();
      parsed.setValue(rule);
      long startTimestamp = reminder + 60 * 1000;
      if (startTimestamp < currentTime) {
        startTimestamp = currentTime;
      }
      Date nextDate = parsed.getRecur()
          .getNextDate(new DateTime(reminder), new DateTime(startTimestamp));
      return nextDate == null ? 0L : nextDate.getTime();
    } catch (Exception e) {
      return 0L;
    }
  }

  public static void main(String[] args) {
    SimpleDateFormat format = new SimpleDateFormat("yyyyMMdd'T'HHmmss.SSS", Locale.ROOT);
    format.setTimeZone(TimeZone.getDefault());
    StringBuilder all = new StringBuilder();
    all.append("# timezone ").append(TimeZone.getDefault().getID()).append('\n');
    for (int seedIndex = 0; seedIndex < 4; seedIndex++) {
      long reminder = seed(seedIndex);
      all.append("# seed ").append(seedIndex).append(' ').append(format.format(new Date(reminder)))
          .append('\n');
      for (int mode = 0; mode < 2; mode++) {
        // mode 0：提醒时间在将来（走 ical4j 的优化路径）；mode 1：提醒时间已过去 3 天
        long currentTime = mode == 0 ? reminder - 30 * 60 * 1000 : reminder + 3L * 24 * 60 * 60 * 1000;
        for (String rule : RULES) {
          Long result = next(reminder, currentTime, rule);
          all.append(seedIndex).append('\t').append(mode).append('\t').append(rule).append('\t')
              .append(result).append('\t').append(format.format(new Date(result))).append('\n');
        }
      }
    }
    try {
      java.nio.file.Files.write(java.nio.file.Paths.get("rrule.tsv"),
          all.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8));
    } catch (Exception e) {
      throw new RuntimeException(e);
    }
  }
}
