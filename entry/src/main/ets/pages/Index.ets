import { common } from '@kit.AbilityKit';
import { GameStore } from '../store/GameStore';
import { GameConstants } from '../model/GameConstants';
import { INTRO_LINES } from '../model/StoryConfig';
import { Nav } from '../utils/Nav';
import { Theme } from '../utils/Theme';

/**
 * 首页启动模块（说明书 模块 1）：
 * 新游戏 / 读取存档 / 游戏简介；无存档时「继续调查」置灰；开始新游戏会清空全部状态。
 */
@Entry
@Component
struct Index {
  @State private hasSave: boolean = false;
  @State private showIntro: boolean = false;
  @State private showResetConfirm: boolean = false;
  private store: GameStore = GameStore.get();

  aboutToAppear(): void {
    const ctx: common.Context = getContext(this) as common.Context;
    this.store.ensureReady(ctx);
    this.syncSaveState();
  }

  onPageShow(): void {
    this.syncSaveState();
  }

  private syncSaveState(): void {
    this.store.refreshSaveFlag();
    this.hasSave = this.store.hasSave;
  }

  /** 已有存档时先确认，避免一键覆盖玩家进度 */
  private requestNewGame(): void {
    if (this.store.hasSave) {
      this.showResetConfirm = true;
      return;
    }
    this.startNewGame();
  }

  private startNewGame(): void {
    this.showResetConfirm = false;
    this.store.newGame();
    Nav.push(this.getUIContext(), 'pages/ScenePage');
  }

  private continueGame(): void {
    if (!this.store.load()) {
      this.getUIContext().getPromptAction().showToast({ message: '没有可读取的存档' });
      this.hasSave = false;
      return;
    }
    if (this.store.state.isFinished) {
      Nav.push(this.getUIContext(), 'pages/EndingPage');
      return;
    }
    Nav.push(this.getUIContext(), 'pages/ScenePage');
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Text('校园悬疑 · 单人剧情')
            .fontSize(10)
            .letterSpacing(2)
            .fontColor(Theme.TEXT_DIM)
          Blank()
          Text(GameConstants.APP_VERSION)
            .fontSize(10)
            .letterSpacing(1)
            .fontColor(Theme.TEXT_DIM)
        }
        .width('100%')

        Column() {
          Text('迷雾档案')
            .fontSize(44)
            .fontWeight(FontWeight.Bold)
            .letterSpacing(10)
            .fontColor(Theme.TEXT)

          Text('CAMPUS MYSTERY ARCHIVE')
            .fontSize(10)
            .letterSpacing(4)
            .fontColor(Theme.ACCENT)
            .margin({ top: 12 })

          Divider()
            .width(40)
            .color(Theme.ACCENT)
            .margin({ top: 20, bottom: 20 })

          Text('三处现场，七处点位，十二个事件节点。\n线索会随你的选择出现，或永远消失。')
            .fontSize(13)
            .lineHeight(24)
            .textAlign(TextAlign.Center)
            .fontColor(Theme.TEXT_SUB)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)

        Column() {
          this.PrimaryButton('开始新游戏', true, (): void => {
            this.requestNewGame();
          })

          this.GhostButton(this.hasSave ? '继续调查' : '继续调查（暂无存档）', this.hasSave, (): void => {
            this.continueGame();
          })

          this.TextButton('游戏简介', (): void => {
            this.showIntro = true;
          })
        }
        .width('100%')

        Text('纯离线运行 · 无后端 · 进度自动存档')
          .fontSize(10)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 22 })
      }
      .width('100%')
      .height('100%')
      .padding({ left: 28, right: 28, top: 28, bottom: 28 })
      .justifyContent(FlexAlign.SpaceBetween)

      if (this.showIntro) {
        this.IntroPanel()
      }

      if (this.showResetConfirm) {
        this.ResetConfirmPanel()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }

  @Builder
  PrimaryButton(label: string, enabled: boolean, action: () => void) {
    Row() {
      Text(label)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(enabled ? Theme.TEXT_ON_ACCENT : Theme.TEXT_DIM)
        .letterSpacing(1)
    }
    .width('100%')
    .height(52)
    .justifyContent(FlexAlign.Center)
    .borderRadius(14)
    .backgroundColor(enabled ? Theme.ACCENT : Theme.CONTROL_OFF)
    .margin({ bottom: 12 })
    .onClick(() => {
      if (enabled) {
        action();
      }
    })
  }

  @Builder
  GhostButton(label: string, enabled: boolean, action: () => void) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontColor(enabled ? Theme.TEXT : Theme.TEXT_DIM)
        .letterSpacing(1)
    }
    .width('100%')
    .height(50)
    .justifyContent(FlexAlign.Center)
    .borderRadius(14)
    .backgroundColor(Theme.CARD)
    .border({ width: 1, color: enabled ? Theme.LINE : Theme.LINE_SOFT })
    .onClick(() => {
      if (enabled) {
        action();
      }
    })
  }

  @Builder
  TextButton(label: string, action: () => void) {
    Row() {
      Text(label)
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
        .decoration({ type: TextDecorationType.Underline, color: Theme.TEXT_DIM })
    }
    .width('100%')
    .height(44)
    .justifyContent(FlexAlign.Center)
    .margin({ top: 6 })
    .onClick(() => {
      action();
    })
  }

  @Builder
  IntroPanel() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.OVERLAY)
      .onClick(() => {
        this.showIntro = false;
      })

      Column() {
        Text('游戏简介')
          .fontSize(11)
          .letterSpacing(3)
          .fontColor(Theme.ACCENT)
          .width('100%')

        Text('一段录音消失之后')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
          .margin({ top: 12, bottom: 14 })
          .width('100%')

        ForEach(INTRO_LINES, (line: string, index: number) => {
          Row() {
            Text((index + 1).toString())
              .fontSize(11)
              .fontColor(Theme.ACCENT)
              .width(18)
            Text(line)
              .fontSize(13)
              .lineHeight(22)
              .fontColor(Theme.TEXT_SUB)
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)
          .margin({ bottom: 12 })
        }, (line: string, index: number) => index.toString() + line)

        Row() {
          Text('知道了')
            .fontSize(14)
            .fontColor(Theme.TEXT_ON_ACCENT)
        }
        .width('100%')
        .height(46)
        .justifyContent(FlexAlign.Center)
        .borderRadius(12)
        .backgroundColor(Theme.ACCENT)
        .margin({ top: 8 })
        .onClick(() => {
          this.showIntro = false;
        })
      }
      .width('88%')
      .padding(22)
      .borderRadius(18)
      .backgroundColor(Theme.BG_SOFT)
      .border({ width: 1, color: Theme.LINE })
      .hitTestBehavior(HitTestMode.Default)
      .transition(TransitionEffect.OPACITY.animation({ duration: 180 })
        .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }).animation({ duration: 180 })))
    }
    .width('100%')
    .height('100%')
  }

  /** 覆盖存档前的二次确认（模块 1：开始新游戏会清空全部状态） */
  @Builder
  ResetConfirmPanel() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.OVERLAY)
      .onClick(() => {
        this.showResetConfirm = false;
      })

      Column() {
        Text('已有存档')
          .fontSize(11)
          .letterSpacing(3)
          .fontColor(Theme.DANGER)
          .width('100%')

        Text('重新开始会清空进度')
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
          .margin({ top: 12 })
          .width('100%')

        Text('当前存档里的线索、选择记录与场景进度都会被删除，且无法恢复。想保留进度，请选择「继续调查」。')
          .fontSize(13)
          .lineHeight(22)
          .fontColor(Theme.TEXT_SUB)
          .margin({ top: 10 })
          .width('100%')

        Row() {
          Text('清空并重新开始')
            .fontSize(14)
            .fontColor(Theme.DANGER)
        }
        .width('100%')
        .height(46)
        .justifyContent(FlexAlign.Center)
        .borderRadius(12)
        .backgroundColor(Theme.CARD)
        .border({ width: 1, color: Theme.DANGER })
        .margin({ top: 20 })
        .onClick(() => {
          this.startNewGame();
        })

        Row() {
          Text('取消')
            .fontSize(14)
            .fontColor(Theme.TEXT_SUB)
        }
        .width('100%')
        .height(44)
        .justifyContent(FlexAlign.Center)
        .margin({ top: 6 })
        .onClick(() => {
          this.showResetConfirm = false;
        })
      }
      .width('88%')
      .padding(22)
      .borderRadius(18)
      .backgroundColor(Theme.BG_SOFT)
      .border({ width: 1, color: Theme.LINE })
      .hitTestBehavior(HitTestMode.Default)
      .transition(TransitionEffect.OPACITY.animation({ duration: 180 })
        .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }).animation({ duration: 180 })))
    }
    .width('100%')
    .height('100%')
  }
}
