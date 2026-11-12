import { Theme } from '../utils/Theme';
import { ClueVM } from '../viewmodel/ClueVM';

/**
 * 线索卡片组件（说明书 模块 3、模块 8）。
 * 通过 @ObjectLink 绑定 @Observed 的 ClueVM：展开 / 收起、收集状态变化独立刷新。
 * 未收集的线索置灰锁定，收集后高亮并可查看详情。
 */
@Component
export struct ClueCard {
  @ObjectLink vm: ClueVM;

  build() {
    Column() {
      Row() {
        Text(this.vm.label)
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.vm.collected ? Theme.TEXT_ON_LIGHT : Theme.TEXT_DIM)
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .borderRadius(14)
          .backgroundColor(this.vm.collected ? Theme.ACCENT : Theme.BADGE_SOFT)

        Column() {
          Row() {
            Text(this.vm.collected ? this.vm.name : '未解锁线索')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.vm.collected ? Theme.TEXT : Theme.TEXT_DIM)
              .layoutWeight(1)

            if (this.vm.isKey) {
              Text('关键')
                .fontSize(10)
                .fontColor(this.vm.collected ? Theme.ACCENT : Theme.TEXT_DIM)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(4)
                .border({ width: 1, color: this.vm.collected ? Theme.ACCENT : Theme.LINE_SOFT })
            }
          }
          .width('100%')

          Text(this.vm.collected ? (this.vm.sceneName + ' · ' + this.vm.source) : (this.vm.sceneName + ' · 尚未获得'))
            .fontSize(11)
            .fontColor(Theme.TEXT_SUB)
            .margin({ top: 5 })
            .width('100%')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })
        .margin({ right: 8 })

        Text(this.vm.collected ? (this.vm.expanded ? '收起' : '详情') : '锁定')
          .fontSize(11)
          .fontColor(this.vm.collected ? Theme.ACCENT : Theme.TEXT_DIM)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.vm.collected && this.vm.expanded) {
        Divider()
          .color(Theme.LINE)
          .margin({ top: 14, bottom: 12 })

        Text(this.vm.description)
          .fontSize(13)
          .lineHeight(22)
          .fontColor(Theme.TEXT_SUB)
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(14)
    .backgroundColor(this.vm.collected ? Theme.CARD : Theme.CARD_LOCKED)
    .border({ width: 1, color: this.vm.collected ? Theme.LINE : Theme.LINE_SOFT })
    .margin({ bottom: 12 })
    .onClick(() => {
      if (this.vm.collected) {
        this.vm.toggle();
      }
    })
  }
}
