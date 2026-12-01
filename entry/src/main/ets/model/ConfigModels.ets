import { ClueId, EndingType, EventId, SceneId } from './GameEnums';
import { HotspotSpec, SceneArt } from './SceneArt';

/**
 * 静态配置模型。
 * 对应《软件需求说明书》3.4.3 静态配置模型：ClueInfo / EventInfo / OptionRule。
 * 这些结构在项目周期内保持稳定，是「静态配置层」的唯一定义来源。
 */

/** 选项 / 线索的前置选择条件 */
export interface ChoiceCondition {
  event: EventId;
  optionId: string;
}

/** 一句对白或旁白 */
export interface DialogueLine {
  speaker: string;
  text: string;
  /** 仅当已持有这些线索时才会出现（隐藏对话） */
  requireClues?: ClueId[];
  /** 仅当已触发这些事件时才会出现 */
  requireEvents?: EventId[];
  /** 仅当某个事件做过某个选择时才会出现 */
  requireChoice?: ChoiceCondition;
}

/** 分支选项规则（说明书 3.4.3 OptionRule） */
export interface OptionRule {
  id: string;
  text: string;
  /** 需要持有的线索 */
  requiredClues?: ClueId[];
  /** 需要已触发的事件 */
  requiredEvents?: EventId[];
  /** 条件不足时的提示文案 */
  lockedTip?: string;
  /** 条件不足时直接隐藏（false 表示置灰显示） */
  hideWhenLocked?: boolean;
  /** 选择后 NPC 的回应，作为附加旁白播放 */
  reply: string;
}

/** 线索发放规则：支持按线索 / 事件 / 历史选择做条件发放 */
export interface ClueGrant {
  clue: ClueId;
  requireClues?: ClueId[];
  requireEvents?: EventId[];
  requireChoice?: ChoiceCondition;
  /** 达成时的提示 */
  successText: string;
  /** 未达成时展示的旁白提示 */
  failText?: string;
}

/** 调查点位：一个点位可挂多个事件，按顺序逐个触发 */
export interface PointInfo {
  id: string;
  name: string;
  brief: string;
  eventIds: EventId[];
  /**
   * 画面化热点（V2.0）：相对 1080×1920 画布的百分比坐标。
   * 缺省时该点位只出现在兜底列表里，不影响业务判定。
   */
  hotspot?: HotspotSpec;
}

/** 场景配置（说明书 3.1.2） */
export interface SceneInfo {
  id: SceneId;
  name: string;
  subtitle: string;
  description: string;
  points: PointInfo[];
  /** 场景美术（V2.0）：底图与可选叠加层 */
  art?: SceneArt;
}

/** 线索基础信息（说明书 3.4.3 ClueInfo） */
export interface ClueInfo {
  id: ClueId;
  name: string;
  description: string;
  scene: SceneId;
  source: string;
  /** 是否为真相结局所需的关键线索 */
  isKey: boolean;
}

/** 事件配置（说明书 3.4.3 EventInfo） */
export interface EventInfo {
  id: EventId;
  title: string;
  /** 所属调查点位，非探索类事件（序幕、推理、结局）为空 */
  pointId?: string;
  dialogues: DialogueLine[];
  options?: OptionRule[];
  grants?: ClueGrant[];
  /**
   * 完成后是否允许再次进入对话。
   * 用于「拿到新线索后回来找 NPC 复述」这类场景（说明书 6.2：获取线索 B 后可再次询问管理员）。
   */
  repeatable?: boolean;
}

/** 结局文本配置 */
export interface EndingText {
  type: EndingType;
  title: string;
  subtitle: string;
  paragraphs: string[];
}
