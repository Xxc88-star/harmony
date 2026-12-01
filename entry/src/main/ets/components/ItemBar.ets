import { ClueInfo } from '../model/ConfigModels';
import { CLUES } from '../model/StoryConfig';
import { clueLabel } from '../model/GameEnums';
import { Theme } from '../utils/Theme';
import { clueArtByIndex } from '../model/SceneArt';

/**
 * 底部道具条（改造方案 4.7 / 5.1）。
 * 只读：不持有任何业务状态，也不写 GameState —— 六个格子只按「已获得的线索 id」点亮。
 * 已获得的格子可点，弹出就地检视卡；这是「不能拖拽」时给玩家的回看出口。
 */
@Component
export struct ItemBar {
  /** 已获得的线索 id */
  @Prop clueIds: string[] = [];
  /** 线索总数（6） */
  total: number = 6;
  /** 落位脉冲：每次拾取 +1，触发整条抖动一次（不是每格抖） */
  @Prop @Watch('onPulse') pulse: number = 0;
  onInspect: (clue: ClueInfo) => void = (clue: ClueInfo) => {
  };
  onReason: () => void = () => {
  };

  @State private barScale: number = 1;

  private hasClue(id: string): boolean {
    for (const item of this.clueIds) {
      if (item === id) {
        return true;
      }
    }
    return false;
  }

  private onPulse(): void {
    animateTo({ duration: 90, curve: Curve.EaseOut }, () => {
      this.barScale = 1.05;
    });
    animateTo({ duration: 160, delay: 90, curve: Curve.EaseIn }, () => {
      this.barScale = 1;
    });
  }

  build() {
    Row() {
      Text('证物')
        .fontSize(9)
        .letterSpacing(1)
        .fontColor(Theme.TEXT_DIM)
        .margin({ right: 8 })

      Row() {
        ForEach(CLUES, (clue: ClueInfo, index: number) => {
          this.Slot(clue, index)
        }, (clue: ClueInfo) => clue.id + (this.hasClue(clue.id) ? '_1' : '_0'))
      }
      .layoutWeight(1)

      Text(this.clueIds.length + '/' + this.total)
        .fontSize(10)
        .fontColor(Theme.TEXT_SUB)
        .margin({ left: 6 })

      Row() {
        Text('推理')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT_ON_ACCENT)
      }
      .height(28)
      .padding({ left: 12, right: 12 })
      .borderRadius(14)
      .backgroundColor(Theme.ACCENT)
      .margin({ left: 8 })
      .onClick(() => {
        this.onReason();
      })
    }
    .width('100%')
    .height(46)
    .padding({ left: 10, right: 8 })
    .borderRadius(15)
    .backgroundColor(Theme.HUD)
    .border({ width: 1, color: Theme.LINE_SOFT })
    .backdropBlur(12)
    .scale({ x: this.barScale, y: this.barScale })
  }

  @Builder
  Slot(clue: ClueInfo, index: number) {
    Stack() {
      if (this.hasClue(clue.id)) {
        Image(clueArtByIndex(index))
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .borderRadius(7)
      } else {
        Text(clueLabel(clue.id))
          .fontSize(9)
          .fontColor(Theme.TEXT_DIM)
          .opacity(0.6)
      }
    }
    .width(30)
    .height(30)
    .borderRadius(8)
    .backgroundColor(this.hasClue(clue.id) ? Theme.CARD : Theme.TRANSPARENT)
    .border({ width: 1, color: this.hasClue(clue.id) ? Theme.ACCENT : Theme.LINE_SOFT })
    .margin({ right: 6 })
    .onClick(() => {
      if (this.hasClue(clue.id)) {
        this.onInspect(clue);
      }
    })
  }
}
