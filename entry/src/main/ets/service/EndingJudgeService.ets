import { ClueId, EndingType, EventId } from '../model/GameEnums';
import { GameState } from '../model/GameState';
import { KEY_CLUES, OptionIds } from '../model/GameConstants';
import { clueName } from '../model/StoryConfig';
import { ClueService } from './ClueService';

/** 推理页中一条关键线索的核对结果 */
export class KeyClueCheck {
  clueId: ClueId;
  label: string;
  name: string;
  collected: boolean;

  constructor(clueId: ClueId, label: string, name: string, collected: boolean) {
    this.clueId = clueId;
    this.label = label;
    this.name = name;
    this.collected = collected;
  }
}

/**
 * 推理校验与结局判定服务（说明书 3.5、3.1.5）。
 * 本项目核心业务模块，也是单元测试的重点覆盖对象。
 */
export class EndingJudgeService {
  /** 缺失的关键线索 */
  static missingKeyClues(state: GameState): ClueId[] {
    return ClueService.missing(state, KEY_CLUES);
  }

  /** 真相选项是否解锁：A + B + F 全部到手 */
  static canUnlockTruth(state: GameState): boolean {
    return ClueService.hasAll(state, KEY_CLUES);
  }

  /** 关键线索核对表（推理页展示用） */
  static keyClueChecks(state: GameState): KeyClueCheck[] {
    const rows: KeyClueCheck[] = [];
    const labels: string[] = ['A', 'B', 'F'];
    for (let i = 0; i < KEY_CLUES.length; i++) {
      const id: ClueId = KEY_CLUES[i];
      rows.push(new KeyClueCheck(id, labels[i], clueName(id), ClueService.hasClue(state, id)));
    }
    return rows;
  }

  /**
   * 结局判定规则：
   * 真相结局 —— 集齐 A、B、F，且最终选择指向人为破坏；
   * 误会结局 —— 缺少任意一条关键线索，或选择设备意外损坏。
   */
  static judge(state: GameState): EndingType {
    const choice: string | undefined = state.selectRecord.get(EventId.FINAL_CHOOSE);
    if (choice === OptionIds.FINAL_HUMAN && EndingJudgeService.canUnlockTruth(state)) {
      return EndingType.TRUTH;
    }
    return EndingType.MISUNDERSTAND;
  }

  /** 推理结论文案：供推理页实时展示校验结果 */
  static verdictText(state: GameState): string {
    const missing: ClueId[] = EndingJudgeService.missingKeyClues(state);
    if (missing.length === 0) {
      return '线索链闭合：窗台的橡胶碎片证明设备被人为拆卸，借阅登记单锁定案发前一天的行踪，备用钥匙则把嫌疑人指回广播站内部。';
    }
    const names: string[] = [];
    for (const id of missing) {
      names.push('「' + clueName(id) + '」');
    }
    return '线索链仍有断口：缺少 ' + names.join('、') + '。在证据闭合之前，任何结论都只是猜测。';
  }
}
