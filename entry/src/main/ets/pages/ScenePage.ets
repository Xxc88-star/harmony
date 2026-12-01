import { common } from '@kit.AbilityKit';
import { EventId, GameStage, SceneId, clueLabel, stageName } from '../model/GameEnums';
import { ClueInfo, DialogueLine, EventInfo, OptionRule, PointInfo, SceneInfo } from '../model/ConfigModels';
import { CLUES, HALL_ART, SCENES, findClue, findEvent, findScene, totalPointCount } from '../model/StoryConfig';
import { SceneArt, HotspotSpec, clueArt } from '../model/SceneArt';
import { GameConstants } from '../model/GameConstants';
import { GameState } from '../model/GameState';
import { GameStore } from '../store/GameStore';
import { EventResult, EventService } from '../service/EventService';
import { DialogOptionVM, DialogVM } from '../viewmodel/DialogVM';
import { HotspotState, HotspotVM } from '../viewmodel/HotspotVM';
import { SceneTabVM } from '../viewmodel/PointVM';
import { DialogPopup } from '../components/DialogPopup';
import { ItemBar } from '../components/ItemBar';
import { SceneStage } from '../components/SceneStage';
import { Theme } from '../utils/Theme';
import { Nav } from '../utils/Nav';

/**
 * 探索场景模块（说明书 模块 2、模块 4；V2.0 画面化改造）。
 *
 * 结构变化：原先的「文字卡片 + 点位列表」换成固定 9:16 的分层舞台，
 * 7 个点位变成画面上的 7 个百分比坐标热点，HUD（状态条 / 场景标签 / 道具条）
 * 半透明浮在画面之上。业务逻辑一行未改：点击仍然走 EventService.nextInteractionOf，
 * 结算仍然走 finishEvent，飞入动画只是根据 grantedClueIds 多做了一段演出。
 */
@Entry
@Component
struct ScenePage {
  @State private currentScene: SceneId = SceneId.HALL;
  @State private art: SceneArt = HALL_ART;
  @State private hotspots: HotspotVM[] = [];
  @State private tabs: SceneTabVM[] = [];
  /** 已获得的线索 id，道具条只读渲染 */
  @State private clueIds: string[] = [];
  @State private stageText: string = '';
  @State private sceneTitle: string = '';
  @State private contentOpacity: number = 1;
  @State private dialog: DialogVM = new DialogVM();
  @State private pickupVisible: boolean = false;
  @State private pickupClues: ClueInfo[] = [];
  /** 就地检视：指向 CLUES 的下标，-1 表示关闭 */
  @State private inspectIndex: number = -1;
  /** 重开本章的二次确认面板 */
  @State private showSceneReset: boolean = false;
  /** 已达成结局后不再提供重开本章（避免与结局存档冲突） */
  @State private canResetScene: boolean = false;

  // ---- 拾取演出 ----
  /** 飞入信号：变化即触发一次精灵飞行 */
  @State private flyToken: number = 0;
  @State private flyCount: number = 0;
  @State private flyClueIndex: number = 0;
  /** 本次事件的来源热点，决定精灵从哪里起飞 */
  @State private activeId: string = '';
  @State private flying: boolean = false;
  /** 进入场景的章节卡：场景名 / 副标题 / 描述，2.8 秒后自动收起 */
  @State private cardVisible: boolean = false;
  @State private cardTitle: string = '';
  @State private cardSub: string = '';
  @State private cardDesc: string = '';
  @State private cardHint: string = '';

  private store: GameStore = GameStore.get();
  private currentEvent: EventInfo | undefined = undefined;
  private queue: DialogueLine[] = [];
  private lineIndex: number = 0;
  private answered: boolean = false;
  /** 线索弹窗关闭后要补的提示（暂未查完 / 漏掉的线索） */
  private pendingTip: string = '';
  private sceneTimer: number = -1;
  /** 飞入与提示相关的定时器，页面销毁时统一清理 */
  private fxTimers: number[] = [];
  /** 已调查点位的点击计数：第 3 次起不再提示（只在内存里） */
  private repeatTips: Map<string, number> = new Map<string, number>();
  /** 已给过引导的场景，不重复打扰 */
  private visited: Set<string> = new Set<string>();
  /** 章节卡被对话挡住时挂起，对话结束再补 */
  private pendingCard: boolean = false;

  aboutToAppear(): void {
    const ctx: common.Context = getContext(this) as common.Context;
    this.store.ensureReady(ctx);
    this.currentScene = this.store.state.currentScene;
    this.refresh();
    this.playPrologueIfNeeded();
  }

  aboutToDisappear(): void {
    if (this.sceneTimer !== -1) {
      clearTimeout(this.sceneTimer);
      this.sceneTimer = -1;
    }
    this.clearFxTimers();
  }

  /** 从线索板 / 推理页返回时刷新状态条与热点 */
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
    if (scene.art !== undefined) {
      this.art = scene.art;
    }
    this.sceneTitle = scene.name;
    this.stageText = stageName(state.stage);
    this.canResetScene = !state.isFinished;

    const ids: string[] = [];
    state.collectedClues.forEach((id: string) => {
      ids.push(id);
    });
    this.clueIds = ids;

    const tabList: SceneTabVM[] = [];
    for (const item of SCENES) {
      const done: number = EventService.completedPointCountOfScene(state, item);
      tabList.push(new SceneTabVM(item.id, item.name, item.id === this.currentScene,
        EventService.sceneTouched(state, item), done + '/' + item.points.length));
    }
    this.tabs = tabList;

    const list: HotspotVM[] = [];
    for (const point of scene.points) {
      const spec: HotspotSpec | undefined = point.hotspot;
      if (spec === undefined) {
        continue;
      }
      list.push(new HotspotVM(point.id, point.name, spec.x, spec.y, spec.w, spec.h,
        this.stateOfPoint(state, point), this.producesNoClue(point)));
    }
    this.hotspots = list;
  }

  /** 点位四态：与旧版 refresh() 的文字状态一一对应 */
  private stateOfPoint(state: GameState, point: PointInfo): HotspotState {
    const next: EventId | undefined = EventService.nextInteractionOf(state, point);
    if (next === undefined) {
      return HotspotState.DONE;
    }
    if (EventService.pointDeferred(state, point)) {
      return HotspotState.DEFERRED;
    }
    const finished: boolean = EventService.pointFinished(state, point);
    let touched: boolean = false;
    for (const id of point.eventIds) {
      if (state.triggeredEvents.has(id)) {
        touched = true;
      }
    }
    if (finished || touched) {
      return HotspotState.CONTINUE;
    }
    return HotspotState.IDLE;
  }

  /** 该点位是否从不产出线索：这类点位用「已听」对勾，而不是「已取走」 */
  private producesNoClue(point: PointInfo): boolean {
    for (const id of point.eventIds) {
      const info: EventInfo | undefined = findEvent(id);
      if (info !== undefined && info.grants !== undefined && info.grants.length > 0) {
        return false;
      }
    }
    return true;
  }

  /** 开场剧情：阶段仍在序幕时自动播放委托事件 */
  private playPrologueIfNeeded(): void {
    const state: GameState = this.store.state;
    if (state.stage === GameStage.INIT && !state.triggeredEvents.has(EventId.EVENT_START)) {
      this.startEvent(EventId.EVENT_START);
    }
    this.showSceneCard();
  }

  /**
   * 进入场景的章节卡。
   * 画面化之后，原先那段场景描述如果直接删掉就是内容损失；
   * 这里把它做成「到达新地点」的一拍：读一次，然后让位给画面。
   */
  private showSceneCard(): void {
    const scene: SceneInfo | undefined = findScene(this.currentScene);
    if (scene === undefined) {
      return;
    }
    // 序幕对话还在播：等它结束再出场，避免两张卡叠在一起
    if (this.dialog.active) {
      this.pendingCard = true;
      return;
    }
    const firstEnter: boolean = this.visited.size === 0;
    this.visited.add(this.currentScene);
    this.cardTitle = scene.name;
    this.cardSub = scene.subtitle;
    this.cardDesc = scene.description;
    this.cardHint = firstEnter ? '点画面里发光的地方，把东西拿走' : '';
    this.cardVisible = true;
    this.later(() => {
      this.cardVisible = false;
    }, 3000);
  }

  private switchScene(id: SceneId): void {
    if (id === this.currentScene) {
      return;
    }
    // 飞行中切场景：立刻结束，避免精灵飞向已经换掉的画面
    this.cancelFly();
    animateTo({ duration: 110, curve: Curve.EaseIn }, () => {
      this.contentOpacity = 0;
    });
    this.sceneTimer = setTimeout(() => {
      this.sceneTimer = -1;
      this.currentScene = id;
      EventService.moveToScene(this.store.state, id);
      this.store.save();
      this.refresh();
      animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
        this.contentOpacity = 1;
      });
      this.showSceneCard();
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

  /** 热点点击：逻辑与旧版 tapPoint 完全一致，只多了飞行态保护与已调查分支 */
  private onHotspotTap(vm: HotspotVM): void {
    if (this.flying) {
      return;
    }
    const point: PointInfo | undefined = this.findPoint(vm.id);
    if (point === undefined) {
      return;
    }
    const next: EventId | undefined = EventService.nextInteractionOf(this.store.state, point);
    if (next === undefined) {
      const seen: number = this.repeatTips.has(vm.id) ? this.repeatTips.get(vm.id) as number : 0;
      this.repeatTips.set(vm.id, seen + 1);
      if (seen < 2) {
        this.toast(vm.heard ? '这里的话已经听完了' : '这里已经调查完了');
      }
      return;
    }
    this.activeId = vm.id;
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
    const isLast: boolean = index === this.queue.length - 1;
    this.dialog.tapHint = isLast && this.hasPendingOptions() ? '轻触查看选择' : '轻触继续';
  }

  /** 当前事件是否还有待玩家做出的选择 */
  private hasPendingOptions(): boolean {
    const info: EventInfo | undefined = this.currentEvent;
    if (info === undefined || this.answered) {
      return false;
    }
    const rules: OptionRule[] = EventService.visibleOptions(this.store.state, info);
    return rules.length > 0;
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
      const rules: OptionRule[] = EventService.visibleOptions(this.store.state, info);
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

  /**
   * 事件结算：线索发放、阶段推进、自动存档。
   * 拾取演出接在结算之后 —— 有线索就从热点飞进道具条，没线索只补一句提示。
   */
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

    // 前置选择还没做：点位保持可再次调查，并提示玩家先弄清别的线索
    let tip: string = '';
    if (result.deferred) {
      tip = '这个点位还没查完：有些线索要等你弄清别人在隐瞒什么，才会露出来。';
    } else if (result.missedHints.length > 0) {
      tip = result.missedHints[0];
    }

    if (result.grantedClueIds.length > 0) {
      const picked: ClueInfo[] = [];
      for (const id of result.grantedClueIds) {
        const clue: ClueInfo | undefined = findClue(id);
        if (clue !== undefined) {
          picked.push(clue);
        }
      }
      this.pickupClues = picked;
      this.pendingTip = tip;
      this.playPickupFly(picked);
    } else if (tip.length > 0) {
      this.toast(tip);
    }

    // 序幕对话结束后再补上章节卡
    if (this.pendingCard) {
      this.pendingCard = false;
      this.showSceneCard();
    }
  }

  /** 拾取四拍：精灵从热点起飞 -> 落进道具条 -> 入档卡随后出现 */
  private playPickupFly(picked: ClueInfo[]): void {
    this.flyClueIndex = this.clueIndexOf(picked[0]);
    this.flyCount = picked.length;
    this.flying = true;
    this.flyToken = this.flyToken + 1;
    // 单条：460ms 一轮；多条：240ms 一条错峰，留 120ms 收尾
    const delay: number = picked.length > 1 ? 40 + picked.length * 240 + 120 : 520;
    this.later(() => {
      this.flying = false;
      this.pickupVisible = true;
    }, delay);
  }

  private clueIndexOf(clue: ClueInfo): number {
    for (let i = 0; i < CLUES.length; i++) {
      if (CLUES[i].id === clue.id) {
        return i;
      }
    }
    return 0;
  }

  private cancelFly(): void {
    this.clearFxTimers();
    this.flying = false;
    this.flyCount = 0;
    // count 为 0 的信号会让舞台立刻收起飞入精灵
    this.flyToken = this.flyToken + 1;
  }

  private clearFxTimers(): void {
    for (const timer of this.fxTimers) {
      clearTimeout(timer);
    }
    this.fxTimers = [];
  }

  private later(action: () => void, delay: number): void {
    const timer: number = setTimeout(action, delay);
    this.fxTimers.push(timer);
  }

  /** 关闭线索入档弹窗：补上结算时被弹窗挡住的那句提示 */
  private closePickup(): void {
    this.pickupVisible = false;
    if (this.pendingTip.length > 0) {
      this.toast(this.pendingTip);
      this.pendingTip = '';
    }
  }

  /** 重开本章：只把当前场景退回未调查，线索保留 */
  private resetCurrentScene(): void {
    const scene: SceneInfo | undefined = findScene(this.currentScene);
    if (scene === undefined) {
      return;
    }
    this.showSceneReset = false;
    this.cancelFly();
    EventService.resetScene(this.store.state, scene);
    this.currentEvent = undefined;
    this.queue = [];
    this.answered = false;
    this.dialog.close();
    EventService.moveToScene(this.store.state, this.currentScene);
    this.store.save();
    this.refresh();
    this.toast('已重开本章：点位回到未调查状态，已获得的线索保留');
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
      // 高屏上下余量：同图放大模糊垫底，比纯黑边自然
      Image(this.art.bg)
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .blur(26)
        .opacity(0.5)
        .hitTestBehavior(HitTestMode.None)

      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Theme.BG)
        .opacity(0.82)
        .hitTestBehavior(HitTestMode.None)

      // 固定 9:16 舞台：热点只认画布，屏幕适配交给这个容器
      Stack() {
        SceneStage({
          art: this.art,
          hotspots: this.hotspots,
          activeId: this.activeId,
          flyToken: this.flyToken,
          flyCount: this.flyCount,
          flyClueIndex: this.flyClueIndex,
          barHeight: 92,
          onHotspotTap: (vm: HotspotVM): void => {
            this.onHotspotTap(vm);
          }
        })
          .width('100%')
          .height('100%')
          .opacity(this.contentOpacity)

        Column() {
          this.TopHud()
          Blank()
          this.BottomHud()
        }
        .width('100%')
        .height('100%')
        .padding({ left: 14, right: 14, top: 10, bottom: 12 })
        .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%')
      .aspectRatio(9 / 16)
      .constraintSize({ maxWidth: 480 })
      .clip(true)

      if (this.cardVisible) {
        this.SceneCard()
      }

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

      if (this.inspectIndex >= 0) {
        this.InspectPanel()
      }

      if (this.showSceneReset) {
        this.SceneResetPanel()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }

  /** 顶部 HUD：状态条 + 场景切换（半透明浮层，功能与旧版完全一致） */
  @Builder
  TopHud() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(26)
          .fontColor(Theme.TEXT)
          .width(26)
          .onClick(() => {
            this.backToHome();
          })

        Column() {
          Text(this.stageText)
            .fontSize(10)
            .fontColor(Theme.ACCENT)
          Text('线索 ' + this.clueIds.length + ' / ' + GameConstants.TOTAL_CLUES + ' · 点位 '
            + EventService.completedPointCount(this.store.state) + ' / ' + totalPointCount())
            .fontSize(9)
            .fontColor(Theme.TEXT_SUB)
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 4 })

        Text('重开')
          .fontSize(10)
          .fontColor(this.canResetScene ? Theme.TEXT_SUB : Theme.TEXT_DIM)
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .borderRadius(9)
          .backgroundColor(Theme.HUD)
          .border({ width: 1, color: Theme.LINE })
          .onClick(() => {
            if (!this.canResetScene) {
              this.toast('已经达成结局了，重开本章不会改写结局');
              return;
            }
            this.showSceneReset = true;
          })

        Text('线索板')
          .fontSize(10)
          .fontColor(Theme.ACCENT)
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .borderRadius(9)
          .backgroundColor(Theme.HUD)
          .border({ width: 1, color: Theme.ACCENT })
          .margin({ left: 6 })
          .onClick(() => {
            this.openClueBoard();
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row() {
        ForEach(this.tabs, (tab: SceneTabVM) => {
          Column() {
            Text(tab.name)
              .fontSize(11)
              .fontColor(tab.active ? Theme.TEXT : Theme.TEXT_DIM)
              .fontWeight(tab.active ? FontWeight.Medium : FontWeight.Normal)
            Text(tab.progress)
              .fontSize(9)
              .fontColor(tab.active ? Theme.ACCENT : Theme.TEXT_DIM)
              .margin({ top: 2 })
            Divider()
              .width(16)
              .color(tab.active ? Theme.ACCENT : Theme.TRANSPARENT)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .onClick(() => {
            this.switchScene(tab.id as SceneId);
          })
        }, (tab: SceneTabVM) => tab.id + '_' + tab.active + '_' + tab.progress)
      }
      .width('100%')
      .margin({ top: 8 })
      .padding({ top: 5, bottom: 2 })
      .borderRadius(12)
      .backgroundColor(Theme.HUD)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 底部 HUD：道具条（只读，点击已获得的格子就地检视） */
  @Builder
  BottomHud() {
    ItemBar({
      clueIds: this.clueIds,
      total: GameConstants.TOTAL_CLUES,
      pulse: this.flyToken,
      onInspect: (clue: ClueInfo): void => {
        this.inspectIndex = this.clueIndexOf(clue);
      },
      onReason: (): void => {
        this.goReason();
      }
    })
  }

  /** 章节卡：进入场景时读一次描述，轻触可提前收起 */
  @Builder
  SceneCard() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Theme.OVERLAY)
        .onClick(() => {
          this.cardVisible = false;
        })

      Column() {
        Text(this.cardSub)
          .fontSize(10)
          .letterSpacing(2)
          .fontColor(Theme.ACCENT)

        Text(this.cardTitle)
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .letterSpacing(3)
          .fontColor(Theme.TEXT)
          .margin({ top: 12 })

        Divider()
          .width(36)
          .color(Theme.ACCENT)
          .margin({ top: 18, bottom: 18 })

        Text(this.cardDesc)
          .fontSize(13)
          .lineHeight(24)
          .textAlign(TextAlign.Center)
          .fontColor(Theme.TEXT_SUB)

        if (this.cardHint.length > 0) {
          Text(this.cardHint)
            .fontSize(11)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 18 })
        }
      }
      .width('82%')
      .padding({ left: 24, right: 24, top: 30, bottom: 30 })
      .alignItems(HorizontalAlign.Center)
      .hitTestBehavior(HitTestMode.Default)
      .onClick(() => {
        this.cardVisible = false;
      })
      .transition(TransitionEffect.OPACITY.animation({ duration: 320 })
        .combine(TransitionEffect.scale({ x: 0.96, y: 0.96 }).animation({ duration: 320 })))
    }
    .width('100%')
    .height('100%')
  }

  /** 入档卡：保留原实现，只把入场方向改成正下方滑入，并补上线索缩略图 */
  @Builder
  PickupPanel() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.OVERLAY)
      .onClick(() => {
        this.closePickup();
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
              Image(clueArt(clue.id))
                .width(44)
                .height(44)
                .borderRadius(8)
                .objectFit(ImageFit.Cover)
                .border({ width: 1, color: Theme.LINE })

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
                  .lineHeight(20)
                  .fontColor(Theme.TEXT_SUB)
                  .margin({ top: 6 })
                  .width('100%')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 12 })
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
          }
          .width('100%')
          .padding(14)
          .borderRadius(12)
          .backgroundColor(Theme.CARD)
          .margin({ top: 12 })
        }, (clue: ClueInfo) => clue.id)

        Row() {
          Text('收下线索')
            .fontSize(14)
            .fontColor(Theme.TEXT_ON_ACCENT)
        }
        .width('100%')
        .height(46)
        .justifyContent(FlexAlign.Center)
        .borderRadius(12)
        .backgroundColor(Theme.ACCENT)
        .margin({ top: 18 })
        .onClick(() => {
          this.closePickup();
        })
      }
      .width('88%')
      .padding(22)
      .borderRadius(18)
      .backgroundColor(Theme.BG_SOFT)
      .border({ width: 1, color: Theme.LINE })
      .hitTestBehavior(HitTestMode.Default)
      .transition(TransitionEffect.OPACITY.animation({ duration: 180 })
        .combine(TransitionEffect.translate({ y: 40 }).animation({ duration: 240, curve: Curve.EaseOut })))
    }
    .width('100%')
    .height('100%')
  }

  /** 就地检视（没有拖拽时，「再看一眼」的唯一出口） */
  @Builder
  InspectPanel() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.OVERLAY)
      .onClick(() => {
        this.inspectIndex = -1;
      })

      Column() {
        Text('就地检视')
          .fontSize(11)
          .letterSpacing(3)
          .fontColor(Theme.ACCENT)
          .width('100%')

        Image(clueArt(CLUES[this.inspectIndex].id))
          .width(150)
          .height(150)
          .borderRadius(14)
          .objectFit(ImageFit.Cover)
          .border({ width: 1, color: Theme.LINE })
          .margin({ top: 14 })

        Text(clueLabel(CLUES[this.inspectIndex].id) + '　' + CLUES[this.inspectIndex].name)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
          .width('100%')
          .margin({ top: 14 })

        Text(CLUES[this.inspectIndex].description)
          .fontSize(13)
          .lineHeight(22)
          .fontColor(Theme.TEXT_SUB)
          .width('100%')
          .margin({ top: 10 })

        Text('收好')
          .fontSize(14)
          .fontColor(Theme.TEXT_SUB)
          .width('100%')
          .height(44)
          .textAlign(TextAlign.Center)
          .borderRadius(12)
          .backgroundColor(Theme.CARD)
          .border({ width: 1, color: Theme.LINE })
          .margin({ top: 18 })
          .onClick(() => {
            this.inspectIndex = -1;
          })
      }
      .width('86%')
      .padding(22)
      .borderRadius(18)
      .backgroundColor(Theme.BG_SOFT)
      .border({ width: 1, color: Theme.LINE })
      .alignItems(HorizontalAlign.Start)
      .hitTestBehavior(HitTestMode.Default)
      .transition(TransitionEffect.OPACITY.animation({ duration: 160 })
        .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }).animation({ duration: 180 })))
    }
    .width('100%')
    .height('100%')
  }

  /** 重开本章的二次确认：只回退本章，不动已获得的线索 */
  @Builder
  SceneResetPanel() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.OVERLAY)
      .onClick(() => {
        this.showSceneReset = false;
      })

      Column() {
        Text('重开本章')
          .fontSize(11)
          .letterSpacing(3)
          .fontColor(Theme.ACCENT)
          .width('100%')

        Text('把「' + this.sceneTitle + '」退回未调查')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
          .margin({ top: 10 })
          .width('100%')

        Text('本章的点位会重新变成「待调查」，在这里做过的选择也会清空；'
          + '因为本章选择而没拿到的线索，可以重新调查一次。已获得的线索不会收回。')
          .fontSize(13)
          .lineHeight(22)
          .fontColor(Theme.TEXT_SUB)
          .margin({ top: 10 })
          .width('100%')

        Row() {
          Text('确认重开本章')
            .fontSize(14)
            .fontColor(Theme.ACCENT)
        }
        .width('100%')
        .height(46)
        .justifyContent(FlexAlign.Center)
        .borderRadius(12)
        .backgroundColor(Theme.CARD)
        .border({ width: 1, color: Theme.ACCENT })
        .margin({ top: 20 })
        .onClick(() => {
          this.resetCurrentScene();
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
          this.showSceneReset = false;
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
