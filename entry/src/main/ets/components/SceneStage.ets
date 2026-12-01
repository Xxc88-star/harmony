import { ART_CANVAS_H, ART_CANVAS_W, ART_INSET_Y, SceneArt, clueArtByIndex, hotspotIcon } from '../model/SceneArt';
import { HotspotState, HotspotVM } from '../viewmodel/HotspotVM';
import { Theme } from '../utils/Theme';

/**
 * 分层舞台（改造方案 3.1）：
 * L0 背景 -> L1 中景 -> 暗角 -> L3 热点 -> L4 反馈（空点波纹 / 飞入精灵）。
 * L5 HUD 由调用方以兄弟节点叠在舞台之上，这样 HUD 与画面永远同一坐标系。
 *
 * 铺满策略（V2.1）：舞台直接占满整屏，底图 Cover 铺底，不再锁 9:16 ——
 * 那样在 19.5:9 的手机上上下会留黑边。图片按 Cover 放大后左右/上下会有裁切，
 * 所以热点不能按"舞台百分比"定位，必须按"图片实际绘制矩形"定位：
 * 先算出 drawX/drawY/drawW/drawH，再把画布百分比换算成 vp。
 * 这样无论屏幕多长、有没有裁切，热点始终贴在画面里的物体上。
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
  /** 量到真实尺寸前不放热点，避免首帧按默认值摆一次再跳位 */
  @State private measured: boolean = false;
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

  // ---------------- 坐标换算 ----------------

  /** 底图按 Cover 铺满舞台的缩放比 */
  private drawScale(): number {
    return Math.max(this.stageW / ART_CANVAS_W, this.stageH / ART_CANVAS_H);
  }

  /** 底图实际绘制宽高（Cover 会超出舞台，超出部分被裁掉） */
  private drawW(): number {
    return ART_CANVAS_W * this.drawScale();
  }

  private drawH(): number {
    return ART_CANVAS_H * this.drawScale();
  }

  /** 绘制矩形左上角：Cover 是居中裁切的，所以两端对称偏移 */
  private drawX(): number {
    return (this.stageW - this.drawW()) / 2;
  }

  private drawY(): number {
    return (this.stageH - this.drawH()) / 2;
  }

  /** 原图内容区（1080×1920）在屏幕上的矩形：热点百分比就是相对它写的 */
  private artTop(): number {
    return this.drawY() + this.drawH() * ART_INSET_Y;
  }

  private artH(): number {
    return this.drawH() * (1 - 2 * ART_INSET_Y);
  }

  /** 画布百分比 -> 舞台 vp */
  private px(percent: number): number {
    return this.drawX() + this.drawW() * percent / 100;
  }

  private py(percent: number): number {
    return this.artTop() + this.artH() * percent / 100;
  }

  /** 宽度 / 高度换算单独一套：不能复用 px/py，否则会把偏移量算进尺寸 */
  private wPx(percent: number): number {
    return this.drawW() * percent / 100;
  }

  private hPx(percent: number): number {
    return this.artH() * percent / 100;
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

      if (this.measured) {
        ForEach(this.hotspots, (hs: HotspotVM) => {
          this.Hotspot(hs)
        }, (hs: HotspotVM) => hs.id + '_' + hs.state + '_' + (hs.heard ? 1 : 0))
      }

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
      this.measured = true;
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
    .width(this.wPx(hs.w))
    .height(this.hPx(hs.h))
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
    const size: number = Math.min(this.wPx(hs.w), this.hPx(hs.h)) * 0.46;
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
