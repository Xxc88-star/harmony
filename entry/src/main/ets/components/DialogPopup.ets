import { Theme } from '../utils/Theme';
import { DialogOptionVM, DialogVM } from '../viewmodel/DialogVM';
import { StoryText } from './StoryText';

/**
 * 自定义对话弹窗组件（说明书 模块 4、模块 8）。
 * - 逐句播放对白 / 旁白，轻触继续；
 * - 选项按条件置灰（条件不足时提示缺少什么）；
 * - 面板带缩放淡入动效（ArkUI 转场动画）。
 */
@Component
export struct DialogPopup {
  @ObjectLink vm: DialogVM;
  onAdvance: () => void = () => {
  };
  onChoose: (optionId: string) => void = () => {
  };

  build() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.OVERLAY)
      .onClick(() => {
        if (!this.vm.showOptions) {
          this.onAdvance();
        }
      })

      Column() {
        Row() {
          Text(this.vm.title)
            .fontSize(11)
            .letterSpacing(2)
            .fontColor(Theme.ACCENT)
          Blank()
          Text(this.vm.showOptions ? '做出选择' : '对话')
            .fontSize(11)
            .fontColor(Theme.TEXT_DIM)
        }
        .width('100%')
        .margin({ bottom: 16 })

        StoryText({ speaker: this.vm.speaker, text: this.vm.text })

        if (this.vm.showOptions) {
          Column() {
            ForEach(this.vm.options, (opt: DialogOptionVM) => {
              this.OptionRow(opt)
            }, (opt: DialogOptionVM) => opt.id)
          }
          .width('100%')
          .margin({ top: 20 })
        } else {
          Row() {
            Text(this.vm.tapHint)
              .fontSize(11)
              .fontColor(Theme.TEXT_DIM)
          }
          .width('100%')
          .justifyContent(FlexAlign.End)
          .margin({ top: 20 })
        }
      }
      .width('88%')
      .padding(20)
      .borderRadius(18)
      .backgroundColor(Theme.BG_SOFT)
      .border({ width: 1, color: Theme.LINE })
      .shadow({ radius: 30, color: Theme.SHADOW, offsetY: 12 })
      .hitTestBehavior(HitTestMode.Default)
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY.animation({ duration: 180, curve: Curve.EaseOut })
      .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 })
        .animation({ duration: 180, curve: Curve.EaseOut })))
  }

  @Builder
  OptionRow(opt: DialogOptionVM) {
    Column() {
      Text(opt.text)
        .fontSize(14)
        .lineHeight(21)
        .fontColor(opt.enabled ? Theme.TEXT : Theme.TEXT_DIM)
        .width('100%')

      if (!opt.enabled && opt.tip.length > 0) {
        Text(opt.tip)
          .fontSize(11)
          .fontColor(Theme.DANGER)
          .margin({ top: 6 })
          .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(14)
    .margin({ bottom: 10 })
    .borderRadius(12)
    .backgroundColor(opt.enabled ? Theme.CARD : Theme.CARD_LOCKED)
    .border({ width: 1, color: opt.enabled ? Theme.LINE : Theme.LINE_SOFT })
    .onClick(() => {
      this.onChoose(opt.id);
    })
  }
}
