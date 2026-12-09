/**
 * 桌面卡片共用的工具条与笔记行（任务 13.4 的 WD-1/WD-2）：
 * 工具条对应对安卓 widget_layout_toolbar.xml（colorPrimary 底、列表/新建/拍照三个白色图标），
 * 笔记行对应 note_layout_widget.xml（分类色条、标题、正文两行、日期、右侧缩略图）。
 */

@Component
export struct WidgetToolbar {
  build() {
    Row() {
      Row() {
        Image($r('app.media.ic_file_document_white_48dp'))
          .width(32)
          .height(32)
      }
      .layoutWeight(1)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        postCardAction(this, {
          action: 'router',
          abilityName: 'EntryAbility',
          params: { cardAction: 'list' },
        });
      })
      Row() {
        Image($r('app.media.ic_add_circle_white_48dp'))
          .width(32)
          .height(32)
      }
      .layoutWeight(1)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        postCardAction(this, {
          action: 'router',
          abilityName: 'EntryAbility',
          params: { cardAction: 'new' },
        });
      })
      Row() {
        Image($r('app.media.ic_camera_alt_white_48dp'))
          .width(32)
          .height(32)
      }
      .layoutWeight(1)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        postCardAction(this, {
          action: 'router',
          abilityName: 'EntryAbility',
          params: { cardAction: 'photo' },
        });
      })
    }
    .width('100%')
    .height(56)
    .backgroundColor('#FF3F51B5')
  }
}

@Component
export struct WidgetNoteRow {
  @Prop title: string = '';
  @Prop content: string = '';
  @Prop date: string = '';
  @Prop color: string = '';
  @Prop image: string = '';
  @Prop noteId: string = '';

  build() {
    Row() {
      Column()
        .width(10)
        .height('100%')
        .backgroundColor(this.color === '' ? '#00000000' : this.color)

      Column() {
        Text(this.title)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#CC000000')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Text(this.content)
          .fontSize(12)
          .fontColor('#CC000000')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ top: 2 })
        Blank()
        if (this.date !== '') {
          Text(this.date)
            .fontSize(10)
            .fontColor('#AA000000')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }
      }
      .layoutWeight(1)
      .height('100%')
      .padding({ left: 6, right: 16, top: 4, bottom: 12 })
      .alignItems(HorizontalAlign.Start)

      if (this.image !== '') {
        Image(`memory://${this.image}`)
          .width(80)
          .height('100%')
          .objectFit(ImageFit.Cover)
      }
    }
    .width('100%')
    .height(80)
    .backgroundColor('#FFFFFFFF')
    .border({ width: { bottom: 2 }, color: { bottom: '#FFCCCCCC' } })
    .onClick(() => {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: { cardAction: 'note', noteId: this.noteId },
      });
    })
  }
}
