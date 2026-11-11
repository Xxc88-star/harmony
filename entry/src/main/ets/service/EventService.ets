import { ClueId, EndingType, EventId, GameStage, SceneId } from '../model/GameEnums';
import { ChoiceCondition, ClueGrant, DialogueLine, EventInfo, OptionRule, PointInfo, SceneInfo } from '../model/ConfigModels';
import { SCENES, findEvent, findScene } from '../model/StoryConfig';
import { GameState } from '../model/GameState';
import { ClueService } from './ClueService';
import { EndingJudgeService } from './EndingJudgeService';

/** 事件结算结果：本次事件给了什么、漏了什么 */
export class EventResult {
  grantedClueIds: ClueId[] = [];
  missedHints: string[] = [];
  stageChanged: boolean = false;
  isNewlyTriggered: boolean = false;
}

/**
 * 事件驱动服务（说明书 3.5）。
 * 负责：点位 -> 下一个事件、对话条件过滤、选项可用性、事件结算与线索发放。
 */
export class EventService {
  /** 点位上下一个待触发的事件；全部触发完返回 undefined（表示该点位已调查完） */
  static nextEventOf(state: GameState, point: PointInfo): EventId | undefined {
    for (const id of point.eventIds) {
      if (!state.triggeredEvents.has(id)) {
        return id;
      }
    }
    return undefined;
  }

  /** 点位是否已调查完 */
  static pointFinished(state: GameState, point: PointInfo): boolean {
    return EventService.nextEventOf(state, point) === undefined;
  }

  /** 已完成调查的点位数量（结局页统计用） */
  static completedPointCount(state: GameState): number {
    let count: number = 0;
    for (const scene of SCENES) {
      for (const point of scene.points) {
        if (EventService.pointFinished(state, point)) {
          count++;
        }
      }
    }
    return count;
  }

  /** 场景内已完成的点位数 */
  static completedPointCountOfScene(state: GameState, scene: SceneInfo): number {
    let count: number = 0;
    for (const point of scene.points) {
      if (EventService.pointFinished(state, point)) {
        count++;
      }
    }
    return count;
  }

  /** 某场景是否已经探索过（至少触发过一个事件） */
  static sceneTouched(state: GameState, scene: SceneInfo): boolean {
    for (const point of scene.points) {
      for (const id of point.eventIds) {
        if (state.triggeredEvents.has(id)) {
          return true;
        }
      }
    }
    return false;
  }

  /** 选择条件是否满足 */
  static choiceSatisfied(state: GameState, condition: ChoiceCondition | undefined): boolean {
    if (condition === undefined) {
      return true;
    }
    return state.selectRecord.get(condition.event) === condition.optionId;
  }

  /** 一组线索是否全部持有 */
  static cluesSatisfied(state: GameState, clues: ClueId[] | undefined): boolean {
    if (clues === undefined) {
      return true;
    }
    return ClueService.hasAll(state, clues);
  }

  /** 一组事件是否全部触发过 */
  static eventsSatisfied(state: GameState, events: EventId[] | undefined): boolean {
    if (events === undefined) {
      return true;
    }
    for (const id of events) {
      if (!state.triggeredEvents.has(id)) {
        return false;
      }
    }
    return true;
  }

  /** 单句对话是否可见（隐藏对话由线索 / 事件 / 历史选择控制） */
  static dialogueVisible(state: GameState, line: DialogueLine): boolean {
    if (!EventService.cluesSatisfied(state, line.requireClues)) {
      return false;
    }
    if (!EventService.eventsSatisfied(state, line.requireEvents)) {
      return false;
    }
    return EventService.choiceSatisfied(state, line.requireChoice);
  }

  /** 按当前状态筛出本次要播放的对话 */
  static buildDialogues(state: GameState, info: EventInfo): DialogueLine[] {
    const lines: DialogueLine[] = [];
    for (const line of info.dialogues) {
      if (EventService.dialogueVisible(state, line)) {
        lines.push(line);
      }
    }
    return lines;
  }

  /** 选项是否可用（条件不足时置灰或隐藏） */
  static optionUsable(state: GameState, rule: OptionRule): boolean {
    if (!EventService.cluesSatisfied(state, rule.requiredClues)) {
      return false;
    }
    return EventService.eventsSatisfied(state, rule.requiredEvents);
  }

  /** 当前状态下应该展示的选项（含置灰项，按 hideWhenLocked 过滤） */
  static visibleOptions(state: GameState, info: EventInfo): OptionRule[] {
    const result: OptionRule[] = [];
    const rules: OptionRule[] | undefined = info.options;
    if (rules === undefined) {
      return result;
    }
    for (const rule of rules) {
      const usable: boolean = EventService.optionUsable(state, rule);
      if (!usable && rule.hideWhenLocked === true) {
        continue;
      }
      result.push(rule);
    }
    return result;
  }

  /** 记录玩家选择 */
  static recordChoice(state: GameState, eventId: EventId, optionId: string): void {
    state.selectRecord.set(eventId, optionId);
  }

  /** 线索发放条件是否满足 */
  static grantSatisfied(state: GameState, grant: ClueGrant): boolean {
    if (!EventService.cluesSatisfied(state, grant.requireClues)) {
      return false;
    }
    if (!EventService.eventsSatisfied(state, grant.requireEvents)) {
      return false;
    }
    return EventService.choiceSatisfied(state, grant.requireChoice);
  }

  /**
   * 事件结算：标记已触发 -> 按条件发放线索 -> 推进阶段。
   * 按 grants 数组顺序结算，因此「先拿 E 再拿 F」这类链式条件可以成立。
   */
  static finishEvent(state: GameState, info: EventInfo): EventResult {
    const result: EventResult = new EventResult();
    result.isNewlyTriggered = !state.triggeredEvents.has(info.id);
    state.triggeredEvents.add(info.id);

    const grants: ClueGrant[] | undefined = info.grants;
    if (grants !== undefined) {
      for (const grant of grants) {
        if (EventService.grantSatisfied(state, grant)) {
          if (ClueService.collectClue(state, grant.clue)) {
            result.grantedClueIds.push(grant.clue);
          }
        } else if (grant.failText !== undefined) {
          result.missedHints.push(grant.failText);
        }
      }
    }

    if (info.id === EventId.EVENT_START && state.stage === GameStage.INIT) {
      state.stage = GameStage.EXPLORE;
      result.stageChanged = true;
    }
    return result;
  }

  /** 进入推理页：标记推理事件并推进阶段 */
  static enterReasoning(state: GameState): void {
    state.triggeredEvents.add(EventId.REASON_BOARD);
    if (state.stage !== GameStage.ENDING) {
      state.stage = GameStage.REASONING;
    }
  }

  /** 提交最终抉择：记录选择、标记结局事件、判定结局并归档 */
  static submitFinalChoice(state: GameState, optionId: string): EndingType {
    EventService.recordChoice(state, EventId.FINAL_CHOOSE, optionId);
    state.triggeredEvents.add(EventId.FINAL_CHOOSE);
    state.stage = GameStage.ENDING;
    const ending: EndingType = EndingJudgeService.judge(state);
    state.lastEnding = ending;
    state.isFinished = true;
    state.triggeredEvents.add(EventId.ENDING_JUDGE);
    return ending;
  }

  /** 切换场景时同步当前场景到状态机 */
  static moveToScene(state: GameState, sceneId: SceneId): void {
    const scene: SceneInfo | undefined = findScene(sceneId);
    if (scene !== undefined) {
      state.currentScene = sceneId;
    }
  }

  /** 事件标题（找不到时返回空串） */
  static eventTitle(eventId: EventId): string {
    const info: EventInfo | undefined = findEvent(eventId);
    return info === undefined ? '' : info.title;
  }
}
