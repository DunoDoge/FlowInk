import { common } from '@kit.AbilityKit';
import { CenteredDialog } from '../components/CenteredDialog';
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
 * 行序与安卓 StatsActivity 一致（任务 13.4）：23 行、无分组标题、标签右对齐加粗、数值紧随其后。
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

  private labels(): Resource[] {
    return [
      $r('app.string.stats_total_notes'), $r('app.string.stats_active_notes'),
      $r('app.string.stats_archived_notes'), $r('app.string.stats_trashed_notes'),
      $r('app.string.stats_reminders'), $r('app.string.stats_future_reminders'),
      $r('app.string.stats_checklists'), $r('app.string.stats_locked_notes'),
      $r('app.string.stats_categories'), $r('app.string.stats_tags'),
      $r('app.string.stats_attachments'), $r('app.string.stats_images'),
      $r('app.string.stats_videos'), $r('app.string.stats_audio_recordings'),
      $r('app.string.stats_sketches'), $r('app.string.stats_files'),
      $r('app.string.stats_locations'), $r('app.string.stats_words'),
      $r('app.string.stats_max_words'), $r('app.string.stats_avg_words'),
      $r('app.string.stats_characters'), $r('app.string.stats_max_characters'),
      $r('app.string.stats_avg_characters'),
    ];
  }

  private values(): string[] {
    return [
      String(this.stats.notesTotal), String(this.stats.notesActive),
      String(this.stats.notesArchived), String(this.stats.notesTrashed),
      String(this.stats.reminders), String(this.stats.remindersFuture),
      String(this.stats.checklists), String(this.stats.locked),
      String(this.stats.categories), String(this.stats.tags),
      String(this.stats.attachments), String(this.stats.images),
      String(this.stats.videos), String(this.stats.audioRecordings),
      String(this.stats.sketches), String(this.stats.files),
      String(this.stats.locations), String(this.stats.words),
      String(this.stats.wordsMax), String(this.stats.wordsAvg),
      String(this.stats.chars), String(this.stats.charsMax),
      String(this.stats.charsAvg),
    ];
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.materialGrey100'))

      if (this.ready) {
        CenteredDialog({
          cardWidth: '85%',
          cardHeight: '80%',
          onDismiss: () => {
            this.getUIContext().getRouter().back();
          },
        }) {
          Scroll() {
            Column() {
              ForEach(this.labels(), (label: Resource, index: number) => {
                Row() {
                  Text(label)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_color'))
                    .layoutWeight(1)
                    .textAlign(TextAlign.End)
                    .padding({ right: 7 })
                  Text(this.values()[index])
                    .fontSize(14)
                    .fontColor($r('app.color.text_color'))
                    .layoutWeight(1)
                    .textAlign(TextAlign.Start)
                }
                .width('100%')
                .height(20)
              }, (label: Resource, index: number) => `${index}`)
            }
            .width('100%')
            .padding({ left: 32, right: 32, top: 16, bottom: 16 })
          }
          .width('100%')
          .height('100%')
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
        }
      }
    }
    .width('100%')
    .height('100%')
  }
}
