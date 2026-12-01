import { hotspotIcon } from '../model/SceneArt';

/**
 * 热点四态（对应改造方案 3.4 表 6）。
 * 过去这四种状态用文字表达（待调查 / 可继续调查 / 还没查完 / 已调查），
 * 画面化之后改用光与边表达。
 */
export enum HotspotState {
  /** 未调查：无描边，中心圆点呼吸提示 */
  IDLE = 0,
  /** 可继续：描边 + 图标常亮 */
  CONTINUE = 1,
  /** 还没查完：描边 + 半环，提示这里还差一个选择 */
  DEFERRED = 2,
  /** 已调查：图标降透明，点击只有回声 */
  DONE = 3
}

/**
 * 热点渲染态（纯数据）。
 * 只承载表现层需要的东西（坐标、状态），不参与任何业务判定；
 * 图标由 id 在渲染时查表，避免把 Resource 塞进要被深拷贝的 ViewModel。
 */
export class HotspotVM {
  /** 对应 PointInfo.id */
  id: string;
  name: string;
  /** 百分比坐标 */
  x: number;
  y: number;
  w: number;
  h: number;
  state: HotspotState;
  /** 点位有事件但从不产线索时为 true：用「已听」对勾代替「已取走」 */
  heard: boolean;

  constructor(id: string, name: string, x: number, y: number, w: number, h: number,
    state: HotspotState, heard: boolean) {
    this.id = id;
    this.name = name;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.state = state;
    this.heard = heard;
  }

  /** 该点位的剪影图标 */
  icon(): Resource {
    return hotspotIcon(this.id);
  }

  /** ForEach 的 key：状态或「已听」标记变化时重建热点 */
  key(): string {
    return this.id + '_' + this.state + '_' + (this.heard ? 1 : 0);
  }
}
