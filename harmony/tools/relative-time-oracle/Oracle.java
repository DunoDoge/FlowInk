import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.Date;
import java.util.Locale;
import org.ocpsoft.prettytime.PrettyTime;

public class Oracle {
  static final String[] TAGS = {"ar", "bg", "ca", "cs", "da", "de", "en", "es", "et", "fa", "fi",
      "fr", "hi", "hr", "hu", "in", "it", "ja", "ko", "nl", "no", "pl", "pt", "ro", "ru", "sl",
      "sv", "tk_TM", "tr", "ua", "vi", "zh", "zh_HK", "zh_TW"};
  static final long[] DELTAS = {0L, 1000L, -1000L, 60000L, -60000L, 300000L, -300000L, 300001L,
      -300001L, 600000L, -600000L, 3600000L, -3600000L, 86400000L, -86400000L, 86400001L,
      -86400001L, 90000000L, -90000000L, 604800000L, -604800000L, 2629743830L, -2629743830L,
      31556925960L, -31556925960L, 315569259747L, -315569259747L, 3155692597470L,
      -3155692597470L, 31556926000000L, -31556926000000L, 315569260000000L, -315569260000000L};

  static Locale locale(String tag) {
    int underscore = tag.indexOf('_');
    if (underscore > 0) {
      return new Locale(tag.substring(0, underscore), tag.substring(underscore + 1));
    }
    return new Locale(tag);
  }

  public static void main(String[] args) throws Exception {
    long now = 1700000000000L;
    StringBuilder all = new StringBuilder();
    for (String tag : TAGS) {
      PrettyTime prettyTime = new PrettyTime(new Date(now), locale(tag));
      all.append(tag);
      for (long delta : DELTAS) {
        all.append('\t').append(prettyTime.format(new Date(now + delta)));
      }
      all.append('\n');
    }
    Files.write(Paths.get("oracle.tsv"), all.toString().getBytes(StandardCharsets.UTF_8));
  }
}
