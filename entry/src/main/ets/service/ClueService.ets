import { ClueId, EventId } from '../model/GameEnums';
import { GameState } from '../model/GameState';

/**
 * 线索服务（说明书 3.5 内部服务接口）。
 * 纯逻辑实现，不依赖 UI 与持久化，便于编写单元测试。
 */
export class ClueService {
  /** 是否已持有某条线索 */
  static hasClue(state: GameState, clueId: ClueId): boolean {
    return state.collectedClues.has(clueId);
  }

  /** 是否已持有一组线索 */
  static hasAll(state: GameState, clueIds: ClueId[]): boolean {
    for (const id of clueIds) {
      if (!state.collectedClues.has(id)) {
        return false;
      }
    }
    return true;
  }

  /** 返回尚未获得的线索列表 */
  static missing(state: GameState, clueIds: ClueId[]): ClueId[] {
    const result: ClueId[] = [];
    for (const id of clueIds) {
      if (!state.collectedClues.has(id)) {
        result.push(id);
      }
    }
    return result;
  }

  /** 拾取线索：已存在时返回 false（用于避免重复提示） */
  static collectClue(state: GameState, clueId: ClueId): boolean {
    if (state.collectedClues.has(clueId)) {
      return false;
    }
    state.collectedClues.add(clueId);
    return true;
  }

  /** 已收集线索数量 */
  static count(state: GameState): number {
    return state.collectedClues.size;
  }

  /** 玩家是否在某个事件中做过某个选择 */
  static hasChoice(state: GameState, eventId: EventId, optionId: string): boolean {
    return state.selectRecord.get(eventId) === optionId;
  }
}
