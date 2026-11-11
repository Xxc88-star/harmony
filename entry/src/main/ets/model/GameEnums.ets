/**
 * 全局枚举与展示文案映射。
 * 对应《软件需求说明书》3.4.1 枚举定义。
 */

/** 可探索场景 ID */
export enum SceneId {
  HALL = 'hall',
  LIBRARY = 'library',
  PLAYGROUND = 'playground'
}

/** 事件节点 ID（共 12 个，见说明书 3.1.3） */
export enum EventId {
  EVENT_START = 'e01',
  HALL_TALK1 = 'e02',
  HALL_WINDOW = 'e03',
  HALL_LOCKER = 'e04',
  LIB_TABLE = 'e05',
  LIB_ADMIN = 'e06',
  LIB_COUNTER = 'e07',
  PLAY_STEP = 'e08',
  PLAY_BOX = 'e09',
  REASON_BOARD = 'e10',
  FINAL_CHOOSE = 'e11',
  ENDING_JUDGE = 'e12'
}

/** 线索 ID（共 6 条，见说明书 3.1.4） */
export enum ClueId {
  CLUE_A = 'c01',
  CLUE_B = 'c02',
  CLUE_C = 'c03',
  CLUE_D = 'c04',
  CLUE_E = 'c05',
  CLUE_F = 'c06'
}

/** 结局类型（见说明书 3.1.5） */
export enum EndingType {
  TRUTH = 'truth',
  MISUNDERSTAND = 'misunderstand'
}

/** 剧情阶段 */
export enum GameStage {
  INIT = 0,
  EXPLORE = 1,
  REASONING = 2,
  ENDING = 3
}

/** 场景中文名 */
export function sceneName(id: SceneId): string {
  if (id === SceneId.HALL) {
    return '教学楼走廊';
  }
  if (id === SceneId.LIBRARY) {
    return '图书馆';
  }
  if (id === SceneId.PLAYGROUND) {
    return '操场看台';
  }
  return '未知场景';
}

/** 阶段提示文案（页面顶部状态条使用） */
export function stageName(stage: GameStage): string {
  if (stage === GameStage.INIT) {
    return '序幕 · 接受委托';
  }
  if (stage === GameStage.EXPLORE) {
    return '现场调查中';
  }
  if (stage === GameStage.REASONING) {
    return '推理归纳中';
  }
  if (stage === GameStage.ENDING) {
    return '档案已归档';
  }
  return '';
}

/** 线索编号字母（线索板上用于序号标签） */
export function clueLabel(id: ClueId): string {
  if (id === ClueId.CLUE_A) {
    return 'A';
  }
  if (id === ClueId.CLUE_B) {
    return 'B';
  }
  if (id === ClueId.CLUE_C) {
    return 'C';
  }
  if (id === ClueId.CLUE_D) {
    return 'D';
  }
  if (id === ClueId.CLUE_E) {
    return 'E';
  }
  if (id === ClueId.CLUE_F) {
    return 'F';
  }
  return '?';
}

/** 结局标题 */
export function endingName(type: EndingType): string {
  if (type === EndingType.TRUTH) {
    return '真相结局';
  }
  return '误会结局';
}
