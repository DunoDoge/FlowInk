import { common, bundleManager } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';

/** 安卓 about.html 里的开源库清单（名称与链接原样保留）。 */
class Library {
  name: string = '';
  url: string = '';

  constructor(name: string, url: string) {
    this.name = name;
    this.url = url;
  }
}

const LIBRARIES: Library[] = [
  new Library('Acra', 'https://github.com/ACRA/acra'),
  new Library('AppIntro', 'https://github.com/PaoloRotolo/AppIntro'),
  new Library('ChangelogLib', 'https://github.com/gabrielemariotti/changeloglib'),
  new Library('CheckListView', 'https://github.com/federicoiosue/CheckListView'),
  new Library('Crouton', 'https://github.com/keyboardsurfer/Crouton'),
  new Library('EventBus', 'https://github.com/greenrobot/EventBus'),
  new Library('FloatingActionButton', 'https://github.com/futuresimple/android-floating-action-button'),
  new Library('Glide', 'https://github.com/bumptech/glide'),
  new Library('HoloColorPicker', 'https://github.com/LarsWerkman/HoloColorPicker'),
  new Library('Material Dialog', 'https://github.com/afollestad/material-dialogs'),
  new Library('PixlUI', 'https://github.com/neopixl/PixlUI'),
  new Library('SimpleGallery', 'https://github.com/federicoiosue/SimpleGallery'),
  new Library('smart-location-lib', 'https://github.com/mrmans0n/smart-location-lib'),
];

/**
 * 关于页（任务 4.8、13.4）：与安卓 about.html 的内容范围一致——logo、版权、上游与许可、
 * 更新日志、社区、翻译列表、开源库列表。版本号取自应用包信息。
 */
@Entry
@ComponentV2
struct AboutPage {
  @Local versionName: string = '';

  aboutToAppear(): void {
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    this.versionName = `${info.versionName} (${info.versionCode})`;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.title_activity_about'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      Scroll() {
        Column() {
          Image($r('app.media.tour_logo'))
            .width(200)
            .height(200)
            .objectFit(ImageFit.Contain)
            .margin({ top: 24 })

          Row() {
            Text($r('app.string.app_name'))
              .fontSize(18)
              .fontColor($r('app.color.text_color'))
              .layoutWeight(1)
            Text(this.versionName)
              .fontSize(16)
              .fontColor($r('app.color.text_color_lighter'))
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 16 })

          Text($r('app.string.flowink_copyright'))
            .fontSize(12)
            .fontColor($r('app.color.text_color_lighter'))
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ bottom: 16 })

          this.section($r('app.string.about_upstream'))
          Text('GNU General Public License v3.0 or later')
            .fontSize(14)
            .fontColor($r('app.color.text_color_lighter'))
            .width('100%')
            .margin({ top: 4 })
          this.link('https://github.com/federicoiosue/Omni-Notes',
            'https://github.com/federicoiosue/Omni-Notes')
          Text($r('app.string.about_changelog_link'))
            .fontSize(14)
            .fontColor($r('app.color.about_link'))
            .width('100%')
            .margin({ top: 8 })
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: 'pages/ChangelogPage' });
            })

          this.section($r('app.string.about_community'))
          Text($r('app.string.about_community_text'))
            .fontSize(14)
            .fontColor($r('app.color.text_color'))
            .width('100%')
          this.link('Telegram', 'https://t.me/+VwL2-SGNdTs4ZWY0')

          this.section($r('app.string.about_translations'))
          Text($r('app.string.about_translations_list'))
            .fontSize(14)
            .fontColor($r('app.color.text_color'))
            .width('100%')
          Text($r('app.string.about_translation_project'))
            .fontSize(14)
            .fontColor($r('app.color.text_color'))
            .width('100%')
            .margin({ top: 8 })
          this.link('Crowdin', 'https://crowdin.com/project/omni-notes')

          this.section($r('app.string.about_libraries'))
          ForEach(LIBRARIES, (library: Library) => {
            Text(library.name)
              .fontSize(14)
              .fontColor($r('app.color.about_link'))
              .width('100%')
              .margin({ top: 6 })
              .onClick(() => {
                this.openUrl(library.url);
              })
          }, (library: Library) => library.url)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 32 })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.materialGrey100'))
  }

  @Builder
  section(title: Resource) {
    Text(title)
      .fontSize(15)
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.text_color'))
      .width('100%')
      .margin({ top: 20, bottom: 4 })
  }

  @Builder
  link(label: string, url: string) {
    Text(label)
      .fontSize(14)
      .fontColor($r('app.color.about_link'))
      .width('100%')
      .margin({ top: 4 })
      .onClick(() => {
        this.openUrl(url);
      })
  }

  private async openUrl(url: string): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      await context.startAbility({ action: 'ohos.want.action.viewData', uri: url });
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }
}
