import { common } from '@kit.AbilityKit';
import { AppTitleBar } from '../components/CommonComponents';
import {
  allAttachments,
  allNotes,
  categories,
  initializeDatabase,
} from 'data';
import {
  DefaultWordCounter,
  Stats,
  WordCounter,
  computeStats,
  wordCounterForLocale,
} from 'domain';
import { i18n } from '@kit.LocalizationKit';

/**
 * 统计页（任务 6.11）：基于全部笔记（含回收站）计算，规则来自领域层的 `computeStats`（有主机单测）。
 * 字数与字符数按界面语言的规则统计（中文、日文按非空白字符）。
 */
@Entry
@ComponentV2
struct StatsPage {
  @Local stats: Stats = new Stats();
  @Local ready: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(context);
    const notes = await allNotes();
    const attachments = await allAttachments();
    const categoryList = await categories();
    const locale = i18n.System.getSystemLocale().replace('-', '_');
    const counter: WordCounter = wordCounterForLocale(locale);
    this.stats = computeStats(notes, attachments, categoryList.length, Date.now(), counter);
    this.ready = true;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.settings_statistics'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      if (this.ready) {
        List() {
          this.group($r('app.string.stats_total_notes'), [
            $r('app.string.stats_total_notes'), $r('app.string.stats_active_notes'),
            $r('app.string.stats_archived_notes'), $r('app.string.stats_trashed_notes'),
            $r('app.string.stats_reminders'), $r('app.string.stats_future_reminders'),
            $r('app.string.stats_checklists'), $r('app.string.stats_locked_notes'),
            $r('app.string.stats_tags'), $r('app.string.stats_locations'), $r('app.string.stats_categories'),
          ], [
            String(this.stats.notesTotal), String(this.stats.notesActive), String(this.stats.notesArchived),
            String(this.stats.notesTrashed), String(this.stats.reminders), String(this.stats.remindersFuture),
            String(this.stats.checklists), String(this.stats.locked), String(this.stats.tags),
            String(this.stats.locations), String(this.stats.categories),
          ])
          this.group($r('app.string.stats_words'), [
            $r('app.string.stats_words'), $r('app.string.stats_max_words'), $r('app.string.stats_avg_words'),
            $r('app.string.stats_characters'), $r('app.string.stats_max_characters'), $r('app.string.stats_avg_characters'),
          ], [
            String(this.stats.words), String(this.stats.wordsMax), String(this.stats.wordsAvg),
            String(this.stats.chars), String(this.stats.charsMax), String(this.stats.charsAvg),
          ])
          this.group($r('app.string.stats_attachments'), [
            $r('app.string.stats_attachments'), $r('app.string.stats_images'), $r('app.string.stats_videos'),
            $r('app.string.stats_audio_recordings'), $r('app.string.stats_sketches'), $r('app.string.stats_files'),
          ], [
            String(this.stats.attachments), String(this.stats.images), String(this.stats.videos),
            String(this.stats.audioRecordings), String(this.stats.sketches), String(this.stats.files),
          ])
        }
        .layoutWeight(1)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  group(title: Resource, labels: Resource[], values: string[]) {
    ListItemGroup({ header: this.groupHeader(title) }) {
      ForEach(labels, (label: Resource, index: number) => {
        ListItem() {
          Row() {
            Text(label)
              .fontSize(15)
              .layoutWeight(1)
            Text(values[index])
              .fontSize(15)
              .fontColor($r('sys.color.ohos_id_color_secondary'))
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        }
      }, (label: Resource, index: number) => `${index}`)
    }
  }

  @Builder
  groupHeader(title: Resource) {
    Text(title)
      .fontSize(14)
      .fontColor($r('sys.color.ohos_id_color_secondary'))
      .padding({ left: 16, top: 16, bottom: 8 })
  }
}
