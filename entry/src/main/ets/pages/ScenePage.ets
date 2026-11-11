import { common } from '@kit.AbilityKit';
import { EventId, GameStage, SceneId, clueLabel, sceneName, stageName } from '../model/GameEnums';
import { ClueInfo, DialogueLine, EventInfo, PointInfo, SceneInfo } from '../model/ConfigModels';
import { SCENES, findClue, findEvent, findScene, totalPointCount } from '../model/StoryConfig';
import { GameConstants } from '../model/GameConstants';
import { GameState } from '../model/GameState';
import { GameStore } from '../store/GameStore';
import { ClueService } from '../service/ClueService';
import { EventResult, EventService } from '../service/EventService';
import { DialogOptionVM, DialogVM } from '../viewmodel/DialogVM';
import { PointVM, SceneTabVM } from '../viewmodel/PointVM';
import { DialogPopup } from '../components/DialogPopup';
import { Theme } from '../utils/Theme';
import { Nav } from '../utils/Nav';

/**
 * 探索场景模块（说明书 模块 2、模块 4）：
 * 场景切换（带淡入淡出转场）、调查点位交互与已调查标记、
 * 对话弹窗驱动的分支选项、线索拾取弹窗动画、页面顶部阶段状态提示。
 */
@Entry
@Component
struct ScenePage {
  @State private currentScene: SceneId = SceneId.HALL;
  @State private sceneSubtitle: string = '';
  @State private sceneDesc: string = '';
  @State private tabs: SceneTabVM[] = [];
  @State private points: PointVM[] = [];
  @State private clueCount: number = 0;
  @State private stageText: string = '';
  @State private contentOpacity: number = 1;
  @State private dialog: DialogVM = new DialogVM();
  @State private pickupVisible: boolean = false;
  @State private pickupClues: ClueInfo[] = [];

  private store: GameStore = GameStore.get();
  private currentEvent: EventInfo | undefined = undefined;
  private queue: DialogueLine[] = [];
  private lineIndex: number = 0;
  private answered: boolean = false;

  aboutToAppear(): void {
    const ctx: common.Context = getContext(this) as common.Context;
    this.store.ensureReady(ctx);
    this.currentScene = this.store.state.currentScene;
    this.refresh();
    this.playPrologueIfNeeded();
  }

  /** 从线索板 / 推理页返回时刷新状态条与点位 */
  onPageShow(): void {
    this.refresh();
  }

  // ---------------- 数据刷新 ----------------

  private refresh(): void {
    const state: GameState = this.store.state;
    const scene: SceneInfo | undefined = findScene(this.currentScene);
    if (scene === undefined) {
      return;
    }
    this.sceneSubtitle = scene.subtitle;
    this.sceneDesc = scene.description;
    this.stageText = stageName(state.stage);
    this.clueCount = ClueService.count(state);

    const tabList: SceneTabVM[] = [];
    for (const item of SCENES) {
      const done: number = EventService.completedPointCountOfScene(state, item);
      tabList.push(new SceneTabVM(item.id, item.name, item.id === this.currentScene,
        EventService.sceneTouched(state, item), done + '/' + item.points.length));
    }
    this.tabs = tabList;

    const pointList: PointVM[] = [];
    for (const point of scene.points) {
      const next: EventId | undefined = EventService.nextEventOf(state, point);
      const done: boolean = next === undefined;
      let status: string = '待调查';
      if (done) {
        status = '已调查';
      } else if (state.triggeredEvents.has(point.eventIds[0])) {
        status = '可继续调查';
      }
      pointList.push(new PointVM(point.id, point.name, point.brief, status, done, !done));
    }
    this.points = pointList;
  }

  /** 开场剧情：阶段仍在序幕时自动播放委托事件 */
  private playPrologueIfNeeded(): void {
    const state: GameState = this.store.state;
    if (state.stage === GameStage.INIT && !state.triggeredEvents.has(EventId.EVENT_START)) {
      this.startEvent(EventId.EVENT_START);
    }
  }

  private switchScene(id: SceneId): void {
    if (id === this.currentScene) {
      return;
    }
    animateTo({ duration: 110, curve: Curve.EaseIn }, () => {
      this.contentOpacity = 0;
    });
    setTimeout(() => {
      this.currentScene = id;
      EventService.moveToScene(this.store.state, id);
      this.store.save();
      this.refresh();
      animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
        this.contentOpacity = 1;
      });
    }, 120);
  }

  // ---------------- 事件与对话 ----------------

  private findPoint(pointId: string): PointInfo | undefined {
    const scene: SceneInfo | undefined = findScene(this.currentScene);
    if (scene === undefined) {
      return undefined;
    }
    for (const point of scene.points) {
      if (point.id === pointId) {
        return point;
      }
    }
    return undefined;
  }

  private tapPoint(vm: PointVM): void {
    const point: PointInfo | undefined = this.findPoint(vm.id);
    if (point === undefined) {
      return;
    }
    const next: EventId | undefined = EventService.nextEventOf(this.store.state, point);
    if (next === undefined) {
      this.toast('这里已经调查完了');
      return;
    }
    this.startEvent(next);
  }

  private startEvent(eventId: EventId): void {
    const info: EventInfo | undefined = findEvent(eventId);
    if (info === undefined) {
      return;
    }
    this.currentEvent = info;
    this.queue = EventService.buildDialogues(this.store.state, info);
    this.lineIndex = 0;
    this.answered = false;
    this.dialog.open(info.title);
    if (this.queue.length === 0) {
      this.dialog.showLine('旁白', '……');
    } else {
      this.showLine(0);
    }
  }

  private showLine(index: number): void {
    const line: DialogueLine = this.queue[index];
    this.dialog.showLine(line.speaker, line.text);
    this.dialog.tapHint = index === this.queue.length - 1 ? '轻触继续' : '轻触继续';
  }

  private advance(): void {
    if (!this.dialog.active || this.dialog.showOptions) {
      return;
    }
    if (this.lineIndex < this.queue.length - 1) {
      this.lineIndex++;
      this.showLine(this.lineIndex);
      return;
    }
    this.afterLines();
  }

  /** 对白播完：有选项就先展示选项，否则直接结算 */
  private afterLines(): void {
    const info: EventInfo | undefined = this.currentEvent;
    if (info === undefined) {
      this.dialog.close();
      return;
    }
    if (!this.answered) {
      const rules = EventService.visibleOptions(this.store.state, info);
      if (rules.length > 0) {
        const vms: DialogOptionVM[] = [];
        for (const rule of rules) {
          const usable: boolean = EventService.optionUsable(this.store.state, rule);
          const tip: string = rule.lockedTip === undefined ? '条件不足，暂不可选' : rule.lockedTip;
          vms.push(new DialogOptionVM(rule.id, rule.text, usable, tip));
        }
        this.dialog.options = vms;
        this.dialog.showOptions = true;
        return;
      }
    }
    this.completeCurrentEvent();
  }

  private chooseOption(optionId: string): void {
    const info: EventInfo | undefined = this.currentEvent;
    if (info === undefined || info.options === undefined) {
      return;
    }
    for (const rule of info.options) {
      if (rule.id !== optionId) {
        continue;
      }
      if (!EventService.optionUsable(this.store.state, rule)) {
        const tip: string = rule.lockedTip === undefined ? '条件不足，暂不可选' : rule.lockedTip;
        this.toast(tip);
        return;
      }
      EventService.recordChoice(this.store.state, info.id, rule.id);
      this.store.save();
      this.answered = true;
      this.dialog.showOptions = false;
      this.dialog.options = [];
      const reply: DialogueLine = { speaker: '旁白', text: rule.reply };
      this.queue.push(reply);
      this.lineIndex = this.queue.length - 1;
      this.showLine(this.lineIndex);
      return;
    }
  }

  /** 事件结算：线索发放、阶段推进、自动存档 */
  private completeCurrentEvent(): void {
    const info: EventInfo | undefined = this.currentEvent;
    if (info === undefined) {
      return;
    }
    const result: EventResult = EventService.finishEvent(this.store.state, info);
    EventService.moveToScene(this.store.state, this.currentScene);
    this.store.save();
    this.dialog.close();
    this.currentEvent = undefined;
    this.queue = [];
    this.answered = false;
    this.refresh();

    if (result.grantedClueIds.length > 0) {
      const picked: ClueInfo[] = [];
      for (const id of result.grantedClueIds) {
        const clue: ClueInfo | undefined = findClue(id);
        if (clue !== undefined) {
          picked.push(clue);
        }
      }
      this.pickupClues = picked;
      this.pickupVisible = true;
    } else if (result.missedHints.length > 0) {
      this.toast(result.missedHints[0]);
    }
  }

  // ---------------- 跳转与提示 ----------------

  private openClueBoard(): void {
    Nav.push(this.getUIContext(), 'pages/ClueBoardPage');
  }

  private goReason(): void {
    Nav.push(this.getUIContext(), 'pages/ReasonPage');
  }

  private backToHome(): void {
    Nav.back(this.getUIContext());
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2200 });
  }

  // ---------------- UI ----------------

  build() {
    Stack() {
      Column() {
        this.TopBar()

        Scroll() {
          Column() {
            this.SceneTabs()
            this.SceneCard()
            this.PointSection()
            this.BottomActions()
          }
          .width('100%')
          .padding({ left: 20, right: 20, bottom: 28 })
          .opacity(this.contentOpacity)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
      .width('100%')
      .height('100%')

      if (this.dialog.active) {
        DialogPopup({
          vm: this.dialog,
          onAdvance: (): void => {
            this.advance();
          },
          onChoose: (optionId: string): void => {
            this.chooseOption(optionId);
          }
        })
      }

      if (this.pickupVisible) {
        this.PickupPanel()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }

  @Builder
  TopBar() {
    Row() {
      Text('‹')
        .fontSize(28)
        .fontColor(Theme.TEXT)
        .width(34)
        .onClick(() => {
          this.backToHome();
        })

      Column() {
        Text(this.stageText)
          .fontSize(11)
          .fontColor(Theme.ACCENT)
        Text('线索 ' + this.clueCount + ' / ' + GameConstants.TOTAL_CLUES + ' · 点位 '
          + EventService.completedPointCount(this.store.state) + ' / ' + totalPointCount())
          .fontSize(10)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 6 })

      Row() {
        Text('线索板')
          .fontSize(12)
          .fontColor(Theme.ACCENT)
      }
      .padding({ left: 12, right: 12, top: 7, bottom: 7 })
      .borderRadius(10)
      .border({ width: 1, color: Theme.ACCENT })
      .onClick(() => {
        this.openClueBoard();
      })
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 16, bottom: 12 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  SceneTabs() {
    Row() {
      ForEach(this.tabs, (tab: SceneTabVM) => {
        Column() {
          Text(tab.name)
            .fontSize(13)
            .fontColor(tab.active ? Theme.TEXT : Theme.TEXT_DIM)
            .fontWeight(tab.active ? FontWeight.Medium : FontWeight.Normal)
          Text(tab.progress)
            .fontSize(10)
            .fontColor(tab.active ? Theme.ACCENT : Theme.TEXT_DIM)
            .margin({ top: 4 })
          Divider()
            .width(18)
            .color(tab.active ? Theme.ACCENT : '#00000000')
            .margin({ top: 7 })
        }
        .layoutWeight(1)
        .onClick(() => {
          this.switchScene(tab.id as SceneId);
        })
      }, (tab: SceneTabVM) => tab.id + '_' + tab.active + '_' + tab.progress)
    }
    .width('100%')
    .padding({ top: 6, bottom: 14 })
  }

  @Builder
  SceneCard() {
    Column() {
      Text(this.sceneSubtitle)
        .fontSize(10)
        .letterSpacing(2)
        .fontColor(Theme.TEXT_DIM)
        .width('100%')
      Text(this.sceneDesc)
        .fontSize(13)
        .lineHeight(23)
        .fontColor(Theme.TEXT_SUB)
        .margin({ top: 10 })
        .width('100%')
    }
    .width('100%')
    .padding(16)
    .borderRadius(14)
    .backgroundColor(Theme.BG_SOFT)
    .border({ width: 1, color: Theme.LINE_SOFT })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  PointSection() {
    Column() {
      Row() {
        Text('调查点位')
          .fontSize(11)
          .letterSpacing(2)
          .fontColor(Theme.TEXT_DIM)
        Blank()
        Text(sceneName(this.currentScene))
          .fontSize(10)
          .fontColor(Theme.TEXT_DIM)
      }
      .width('100%')
      .margin({ top: 22, bottom: 12 })

      ForEach(this.points, (point: PointVM) => {
        Row() {
          Column() {
            Row() {
              Text(point.name)
                .fontSize(15)
                .fontColor(point.done ? Theme.TEXT_SUB : Theme.TEXT)
                .layoutWeight(1)
              Text(point.status)
                .fontSize(10)
                .fontColor(point.done ? Theme.TEXT_DIM : Theme.ACCENT)
            }
            .width('100%')

            Text(point.brief)
              .fontSize(11)
              .fontColor(Theme.TEXT_DIM)
              .margin({ top: 6 })
              .width('100%')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Text(point.done ? '✓' : '›')
            .fontSize(17)
            .fontColor(point.done ? Theme.OK : Theme.ACCENT)
            .margin({ left: 12 })
        }
        .width('100%')
        .padding(16)
        .borderRadius(14)
        .backgroundColor(point.done ? '#11161F' : Theme.CARD)
        .border({ width: 1, color: point.done ? Theme.LINE_SOFT : Theme.LINE })
        .margin({ bottom: 10 })
        .onClick(() => {
          this.tapPoint(point);
        })
      }, (point: PointVM) => point.id + '_' + point.status)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  BottomActions() {
    Row() {
      Row() {
        Text('线索板')
          .fontSize(14)
          .fontColor(Theme.TEXT_SUB)
      }
      .layoutWeight(1)
      .height(48)
      .justifyContent(FlexAlign.Center)
      .borderRadius(13)
      .backgroundColor(Theme.CARD)
      .border({ width: 1, color: Theme.LINE })
      .onClick(() => {
        this.openClueBoard();
      })

      Row() {
        Text('进入推理')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#15110A')
      }
      .layoutWeight(1)
      .height(48)
      .justifyContent(FlexAlign.Center)
      .borderRadius(13)
      .backgroundColor(Theme.ACCENT)
      .margin({ left: 12 })
      .onClick(() => {
        this.goReason();
      })
    }
    .width('100%')
    .margin({ top: 22 })
  }

  @Builder
  PickupPanel() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#D9060910')
      .onClick(() => {
        this.pickupVisible = false;
      })

      Column() {
        Text('线索入档')
          .fontSize(11)
          .letterSpacing(3)
          .fontColor(Theme.ACCENT)
          .width('100%')

        Text('找到 ' + this.pickupClues.length + ' 条新线索')
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
          .margin({ top: 10 })
          .width('100%')

        ForEach(this.pickupClues, (clue: ClueInfo) => {
          Column() {
            Row() {
              Text(clueLabel(clue.id))
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.ACCENT)
                .width(22)
              Text(clue.name)
                .fontSize(14)
                .fontColor(Theme.TEXT)
                .layoutWeight(1)
            }
            .width('100%')

            Text(clue.description)
              .fontSize(12)
              .lineHeight(21)
              .fontColor(Theme.TEXT_SUB)
              .margin({ top: 8 })
              .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(14)
          .borderRadius(12)
          .backgroundColor(Theme.CARD)
          .margin({ top: 12 })
        }, (clue: ClueInfo) => clue.id)

        Row() {
          Text('收下线索')
            .fontSize(14)
            .fontColor('#15110A')
        }
        .width('100%')
        .height(46)
        .justifyContent(FlexAlign.Center)
        .borderRadius(12)
        .backgroundColor(Theme.ACCENT)
        .margin({ top: 18 })
        .onClick(() => {
          this.pickupVisible = false;
        })
      }
      .width('88%')
      .padding(22)
      .borderRadius(18)
      .backgroundColor(Theme.BG_SOFT)
      .border({ width: 1, color: Theme.LINE })
      .hitTestBehavior(HitTestMode.Default)
      .transition(TransitionEffect.OPACITY.animation({ duration: 180 })
        .combine(TransitionEffect.translate({ y: 24 }).animation({ duration: 220, curve: Curve.EaseOut })))
    }
    .width('100%')
    .height('100%')
  }
}
