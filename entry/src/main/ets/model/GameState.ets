import { EndingType, GameStage, SceneId } from './GameEnums';

/**
 * Preferences 存档 JSON 结构。
 * 对应《软件需求说明书》3.4.4：Set / Map 不能直接 JSON 序列化，
 * 保存时转换为数组 / 字面量对象，读取时再还原为集合（模块 6 注意事项）。
 */
export class SaveSnapshot {
  currentScene: string = 'hall';
  stage: number = 0;
  collectedClues: string[] = [];
  triggeredEvents: string[] = [];
  selectRecord: Record<string, string> = {};
  isFinished: boolean = false;
  lastEnding: string = '';
}

/** 字符串数组 -> 集合（对损坏存档做容错） */
function toSet(arr: string[] | undefined): Set<string> {
  const set: Set<string> = new Set<string>();
  if (arr === undefined || arr === null) {
    return set;
  }
  for (const item of arr) {
    if (typeof item === 'string' && item.length > 0) {
      set.add(item);
    }
  }
  return set;
}

/** 字面量对象 -> Map */
function toMap(rec: Record<string, string> | undefined): Map<string, string> {
  const map: Map<string, string> = new Map<string, string>();
  if (rec === undefined || rec === null) {
    return map;
  }
  const keys: string[] = Object.keys(rec);
  for (const key of keys) {
    const value: string = rec[key];
    if (typeof value === 'string') {
      map.set(key, value);
    }
  }
  return map;
}

/** 存档字符串 -> 场景枚举（非法值回退到默认场景） */
function toScene(value: string | undefined): SceneId {
  if (value === 'library') {
    return SceneId.LIBRARY;
  }
  if (value === 'playground') {
    return SceneId.PLAYGROUND;
  }
  return SceneId.HALL;
}

/** 存档数字 -> 阶段枚举 */
function toStage(value: number | undefined): GameStage {
  if (value === 3) {
    return GameStage.ENDING;
  }
  if (value === 2) {
    return GameStage.REASONING;
  }
  if (value === 1) {
    return GameStage.EXPLORE;
  }
  return GameStage.INIT;
}

/** 存档字符串 -> 结局枚举 */
function toEnding(value: string | undefined): EndingType | undefined {
  if (value === 'truth') {
    return EndingType.TRUTH;
  }
  if (value === 'misunderstand') {
    return EndingType.MISUNDERSTAND;
  }
  return undefined;
}

/**
 * 剧情状态机（说明书 3.4.2）。
 * 记录玩家全部进度信息，控制剧情分支、选项显隐与结局判定。
 */
@Observed
export class GameState {
  currentScene: SceneId = SceneId.HALL;
  stage: GameStage = GameStage.INIT;
  collectedClues: Set<string> = new Set<string>();
  triggeredEvents: Set<string> = new Set<string>();
  selectRecord: Map<string, string> = new Map<string, string>();
  isFinished: boolean = false;
  lastEnding: EndingType | undefined = undefined;

  /** 清空全部状态（开始新游戏时调用） */
  reset(): void {
    this.currentScene = SceneId.HALL;
    this.stage = GameStage.INIT;
    this.collectedClues = new Set<string>();
    this.triggeredEvents = new Set<string>();
    this.selectRecord = new Map<string, string>();
    this.isFinished = false;
    this.lastEnding = undefined;
  }

  /** 输出可序列化的存档快照 */
  toSnapshot(): SaveSnapshot {
    const snap: SaveSnapshot = new SaveSnapshot();
    snap.currentScene = this.currentScene;
    snap.stage = this.stage;
    snap.collectedClues = [];
    this.collectedClues.forEach((value: string) => {
      snap.collectedClues.push(value);
    });
    snap.triggeredEvents = [];
    this.triggeredEvents.forEach((value: string) => {
      snap.triggeredEvents.push(value);
    });
    snap.selectRecord = {};
    this.selectRecord.forEach((value: string, key: string) => {
      snap.selectRecord[key] = value;
    });
    snap.isFinished = this.isFinished;
    snap.lastEnding = this.lastEnding === undefined ? '' : this.lastEnding;
    return snap;
  }

  /** 由存档快照还原状态（字段缺失 / 非法时按空存档处理，保证不崩溃） */
  static fromSnapshot(snap: SaveSnapshot): GameState {
    const state: GameState = new GameState();
    state.currentScene = toScene(snap.currentScene);
    state.stage = toStage(snap.stage);
    state.collectedClues = toSet(snap.collectedClues);
    state.triggeredEvents = toSet(snap.triggeredEvents);
    state.selectRecord = toMap(snap.selectRecord);
    state.isFinished = snap.isFinished === true;
    state.lastEnding = toEnding(snap.lastEnding);
    return state;
  }
}
