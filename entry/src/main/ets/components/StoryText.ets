import { Theme } from '../utils/Theme';

/**
 * 剧情文本组件（说明书 模块 8）：
 * 统一对白与旁白的排版——旁白弱化、斜体缩进，对白保留说话人标签。
 */
@Component
export struct StoryText {
  @Prop speaker: string;
  @Prop text: string;

  build() {
    Column() {
      if (this.isNarration()) {
        Text(this.text)
          .fontSize(14)
          .lineHeight(23)
          .fontColor(Theme.TEXT_SUB)
          .fontStyle(FontStyle.Italic)
          .width('100%')
      } else {
        Row() {
          Text(this.speaker)
            .fontSize(12)
            .fontColor(Theme.ACCENT)
            .fontWeight(FontWeight.Medium)
        }
        .width('100%')
        .margin({ bottom: 8 })

        Text(this.text)
          .fontSize(15)
          .lineHeight(25)
          .fontColor(Theme.TEXT)
          .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private isNarration(): boolean {
    return this.speaker === '旁白' || this.speaker.length === 0;
  }
}
