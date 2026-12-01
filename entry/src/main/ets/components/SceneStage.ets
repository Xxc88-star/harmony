import { SceneArt, clueArtByIndex, hotspotIcon } from '../model/SceneArt';
import { HotspotState, HotspotVM } from '../viewmodel/HotspotVM';
import { Theme } from '../utils/Theme';

/**
 * 分层舞台（改造方案 3.1）：
 * L0 背景 -> L1 中景 -> 暗角 -> L3 热点 -> L4 反馈（空点波纹 / 飞入精灵）。
 * L5 HUD 由调用方以兄弟节点叠在舞台之上，这样 HUD 与画面永远同一坐标系。
 *
 * 舞台尺寸由容器决定（9:16），热点按百分比换算成 vp，
 * 因此坐标一次校准、全机型有效。
 */
@Component
export struct SceneStage {
  @Prop art: SceneArt = { bg: '' };
  @Prop hotspots: HotspotVM[] = [];
  /** 本次事件来源热点，飞入动画从这里起飞 */
  @Prop activeId: string = '';
  /** 飞入信号：token 变化即触发一次拾取动画，没有产出时 count 为 0 */
  @Prop @Watch('onFlyToken') flyToken: number = 0;
  @Prop flyCount: number = 0;
  @Prop flyClueIndex: number = 0;
  /** 底部道具条占位高度，决定精灵落点 */
  barHeight: number = 92;
  onHotspotTap: (vm: HotspotVM) => void = (vm: HotspotVM) => {
  };

  @State private stageW: number = 360;
  @State private stageH: number = 640;
  /** 呼吸光晕强度，进入场景后呼吸三次即停 */
  @State private breath: number = 0.14;
  /** 空点波纹 */
  @State private rippleOn: boolean = false;
  @State private rippleX: number = 0;
  @State private rippleY: number = 0;
  @State private rippleScale: number = 0.2;
  @State private rippleOpacity: number = 0;
  /** 飞入精灵 */
  @State private flyVisible: boolean = false;
  @State private flyX: number = 0;
  @State private flyY: number = 0;
  @State private flyScale: number = 1;
  private timers: number[] = [];

  aboutToAppear(): void {
    // 两个来回（1.4s × 4 段）后停在低亮度：既有指引，又不把画面变成撒点
    animateTo({
      duration: 1400,
      curve: Curve.EaseInOut,
      iterations: 4,
      playMode: PlayMode.Alternate
    }, () => {
      this.breath = 0.62;
    });
  }

  aboutToDisappear(): void {
    this.cancelFly();
  }

  /** 画布百分比 -> 舞台 vp */
  private px(percent: number): number {
    return this.stageW * percent / 100;
  }

  private py(percent: number): number {
    return this.stageH * percent / 100;
  }

  private findHotspot(id: string): HotspotVM | undefined {
    for (const hs of this.hotspots) {
      if (hs.id === id) {
        return hs;
      }
    }
    return undefined;
  }

  private cancelFly(): void {
    for (const timer of this.timers) {
      clearTimeout(timer);
    }
    this.timers = [];
    this.flyVisible = false;
  }

  private later(action: () => void, delay: number): void {
    const timer: number = setTimeout(action, delay);
    this.timers.push(timer);
  }

  // ---------------- 反馈：空点波纹 ----------------

  private playRipple(x: number, y: number): void {
    this.rippleX = x;
    this.rippleY = y;
    this.rippleOn = true;
    this.rippleScale = 0.2;
    this.rippleOpacity = 0.3;
    animateTo({ duration: 420, curve: Curve.EaseOut }, () => {
      this.rippleScale = 1;
      this.rippleOpacity = 0;
    });
    this.later(() => {
      this.rippleOn = false;
    }, 460);
  }

  // ---------------- 反馈：拾取飞入 ----------------

  private onFlyToken(): void {
    // count 为 0 的信号表示「取消」：切场景 / 重开本章时立刻收起飞入精灵
    if (this.flyCount <= 0) {
      this.cancelFly();
      return;
    }
    this.startFly();
  }

  /**
   * 四拍：热点放大 -> 飞向道具条 -> 落位缩小 -> 交给入档卡（由调用方计时打开）。
   * 多条线索时按窗口错峰，共用同一个精灵，避免三条同时飞糊成一团。
   */
  private startFly(): void {
    this.cancelFly();
    const hs: HotspotVM | undefined = this.findHotspot(this.activeId);
    const startX: number = hs === undefined ? this.stageW * 0.5 : this.px(hs.x + hs.w / 2);
    const startY: number = hs === undefined ? this.stageH * 0.5 : this.py(hs.y + hs.h / 2);
    const endX: number = this.stageW * 0.5 - (this.flyCount > 1 ? 34 : 0);
    const endY: number = this.stageH - this.barHeight + 46;
    const window: number = this.flyCount > 1 ? 240 : 460;
    for (let i = 0; i < this.flyCount; i++) {
      const slotX: number = endX + i * 34;
      this.later(() => {
        this.spawnFly(startX, startY, slotX, endY, window);
      }, i * window);
    }
  }

  private spawnFly(startX: number, startY: number, endX: number, endY: number, window: number): void {
    this.flyX = startX;
    this.flyY = startY;
    this.flyScale = 0.72;
    this.flyVisible = true;
    const grow: number = window * 0.28;
    animateTo({ duration: grow, curve: Curve.EaseOut }, () => {
      this.flyScale = 1.08;
    });
    this.later(() => {
      animateTo({ duration: window - grow, curve: Curve.EaseInOut }, () => {
        this.flyX = endX;
        this.flyY = endY;
        this.flyScale = 0.5;
      });
    }, grow);
    this.later(() => {
      this.flyVisible = false;
    }, window + 10);
  }

  // ---------------- UI ----------------

  build() {
    Stack() {
      Image(this.art.bg)
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .interpolation(ImageInterpolation.High)
        .draggable(false)

      if (this.art.mid !== undefined) {
        Image(this.art.mid)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .blendMode(BlendMode.SCREEN)
          .opacity(0.55)
          .hitTestBehavior(HitTestMode.None)
      }

      // 上下暗角：给 HUD 让出对比，压住背景的亮部
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 180,
          colors: [[Theme.SCRIM_TOP, 0.0], [Theme.TRANSPARENT, 0.16],
            [Theme.TRANSPARENT, 0.72], [Theme.SCRIM_BOTTOM, 1.0]]
        })
        .hitTestBehavior(HitTestMode.None)

      ForEach(this.hotspots, (hs: HotspotVM) => {
        this.Hotspot(hs)
      }, (hs: HotspotVM) => hs.id + '_' + hs.state + '_' + (hs.heard ? 1 : 0))

      if (this.rippleOn) {
        Circle()
          .width(72)
          .height(72)
          .fill(Theme.TRANSPARENT)
          .border({ width: 1.5, color: Theme.ACCENT })
          .opacity(this.rippleOpacity)
          .scale({ x: this.rippleScale, y: this.rippleScale })
          .position({ x: this.rippleX - 36, y: this.rippleY - 36 })
          .hitTestBehavior(HitTestMode.None)
      }

      if (this.flyVisible) {
        Image(clueArtByIndex(this.flyClueIndex))
          .width(56)
          .height(56)
          .borderRadius(10)
          .border({ width: 1, color: Theme.ACCENT })
          .position({ x: this.flyX - 28, y: this.flyY - 28 })
          .scale({ x: this.flyScale, y: this.flyScale })
          .shadow({ radius: 18, color: Theme.SHADOW, offsetY: 8 })
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
    .clip(true)
    .onAreaChange((oldArea: Area, newArea: Area) => {
      this.stageW = newArea.width as number;
      this.stageH = newArea.height as number;
    })
    .onClick((event: ClickEvent) => {
      this.playRipple(event.x, event.y);
    })
  }

  @Builder
  Hotspot(hs: HotspotVM) {
    Stack() {
      // 呼吸光晕：只在「未调查」时出现，作为「这里有东西」的暗示
      if (hs.state === HotspotState.IDLE) {
        Circle()
          .width(this.iconSize(hs) * 1.9)
          .height(this.iconSize(hs) * 1.9)
          .fill(Theme.GLOW)
          .opacity(this.breath)
      }

      // 描边：可继续 / 还没查完
      if (hs.state === HotspotState.CONTINUE || hs.state === HotspotState.DEFERRED) {
        Circle()
          .width(this.iconSize(hs) * 1.5)
          .height(this.iconSize(hs) * 1.5)
          .fill(Theme.TRANSPARENT)
          .border({ width: 1, color: Theme.ACCENT })
          .opacity(hs.state === HotspotState.DEFERRED ? 0.9 : 0.55)
      }

      Image(hotspotIcon(hs.id))
        .width(this.iconSize(hs))
        .height(this.iconSize(hs))
        .objectFit(ImageFit.Contain)
        .opacity(this.iconOpacity(hs))
        .shadow({ radius: 12, color: Theme.SHADOW, offsetY: 4 })

      if (hs.state === HotspotState.IDLE) {
        Circle()
          .width(6)
          .height(6)
          .fill(Theme.ACCENT)
          .opacity(0.85)
          .margin({ top: this.iconSize(hs) * 0.5 + 6 })
      }

      // 已听 / 已调查：一个极小的对勾，回答「我点过这里了吗」
      if (hs.state === HotspotState.DONE) {
        Text(hs.heard ? '✓' : '·')
          .fontSize(hs.heard ? 13 : 18)
          .fontColor(Theme.ACCENT)
          .opacity(hs.heard ? 0.6 : 0.45)
          .margin({ top: this.iconSize(hs) * 0.42 + 10 })
      }
    }
    .width(this.px(hs.w))
    .height(this.py(hs.h))
    .position({ x: this.px(hs.x), y: this.py(hs.y) })
    .onClick(() => {
      if (hs.state === HotspotState.DONE) {
        this.playRipple(this.px(hs.x + hs.w / 2), this.py(hs.y + hs.h / 2));
      }
      this.onHotspotTap(hs);
    })
  }

  /** 图标边长：跟热点短边走，限幅 34–68vp，小屏也不糊、大屏不压画面 */
  private iconSize(hs: HotspotVM): number {
    const size: number = Math.min(this.px(hs.w), this.py(hs.h)) * 0.46;
    return Math.max(34, Math.min(68, size));
  }

  private iconOpacity(hs: HotspotVM): number {
    if (hs.state === HotspotState.IDLE) {
      return 0;
    }
    if (hs.state === HotspotState.DONE) {
      return 0.28;
    }
    return 0.62;
  }
}
