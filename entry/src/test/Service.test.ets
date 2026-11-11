import { describe, it, expect } from '@ohos/hypium';
import { ClueId, EndingType, EventId } from '../main/ets/model/GameEnums';
import { GameState } from '../main/ets/model/GameState';
import { OptionIds } from '../main/ets/model/GameConstants';
import { findEvent } from '../main/ets/model/StoryConfig';
import { EventInfo, OptionRule, PointInfo } from '../main/ets/model/ConfigModels';
import { ClueService } from '../main/ets/service/ClueService';
import { EndingJudgeService } from '../main/ets/service/EndingJudgeService';
import { EventResult, EventService } from '../main/ets/service/EventService';

/** 构造成指定线索状态 / 最终选择的 GameState */
function buildState(clues: ClueId[], finalChoice: string): GameState {
  const state: GameState = new GameState();
  for (const clue of clues) {
    state.collectedClues.add(clue);
  }
  if (finalChoice.length > 0) {
    state.selectRecord.set(EventId.FINAL_CHOOSE, finalChoice);
  }
  return state;
}

/**
 * 单元测试：推理校验与结局判定（说明书 6.1 用例 1~3 及 6.2 重点用例）。
 */
export default function serviceTest() {
  describe('EndingJudgeService', () => {
    it('用例1_集齐ABF且选择人为破坏_真相结局', 0, () => {
      const state: GameState = buildState([ClueId.CLUE_A, ClueId.CLUE_B, ClueId.CLUE_F], OptionIds.FINAL_HUMAN);
      expect(EndingJudgeService.canUnlockTruth(state)).assertTrue();
      expect(EndingJudgeService.judge(state)).assertEqual(EndingType.TRUTH);
      expect(EndingJudgeService.missingKeyClues(state).length).assertEqual(0);
    });

    it('用例2_缺少线索F且选择人为破坏_误会结局', 0, () => {
      const state: GameState = buildState([ClueId.CLUE_A, ClueId.CLUE_B], OptionIds.FINAL_HUMAN);
      expect(EndingJudgeService.canUnlockTruth(state)).assertFalse();
      expect(EndingJudgeService.missingKeyClues(state).length).assertEqual(1);
      expect(EndingJudgeService.missingKeyClues(state)[0]).assertEqual(ClueId.CLUE_F);
      expect(EndingJudgeService.judge(state)).assertEqual(EndingType.MISUNDERSTAND);
    });

    it('集齐关键线索但选择设备意外_仍是误会结局', 0, () => {
      const state: GameState = buildState([ClueId.CLUE_A, ClueId.CLUE_B, ClueId.CLUE_F], OptionIds.FINAL_ACCIDENT);
      expect(EndingJudgeService.judge(state)).assertEqual(EndingType.MISUNDERSTAND);
    });

    it('用例3_无线索时真相选项不可用且提示缺少线索', 0, () => {
      const state: GameState = buildState([], '');
      const event: EventInfo | undefined = findEvent(EventId.FINAL_CHOOSE);
      expect(event === undefined).assertFalse();
      if (event !== undefined) {
        const options: OptionRule[] = EventService.visibleOptions(state, event);
        expect(options.length).assertEqual(2);
        let human: OptionRule | undefined = undefined;
        let accident: OptionRule | undefined = undefined;
        for (const rule of options) {
          if (rule.id === OptionIds.FINAL_HUMAN) {
            human = rule;
          }
          if (rule.id === OptionIds.FINAL_ACCIDENT) {
            accident = rule;
          }
        }
        expect(human === undefined).assertFalse();
        if (human !== undefined && accident !== undefined) {
          expect(EventService.optionUsable(state, human)).assertFalse();
          expect(EventService.optionUsable(state, accident)).assertTrue();
        }
      }
      expect(EndingJudgeService.verdictText(state).length > 0).assertTrue();
    });

    it('关键线索核对表按ABC顺序返回三条', 0, () => {
      const state: GameState = buildState([ClueId.CLUE_B], '');
      const checks = EndingJudgeService.keyClueChecks(state);
      expect(checks.length).assertEqual(3);
      expect(checks[0].collected).assertFalse();
      expect(checks[1].collected).assertTrue();
      expect(checks[2].collected).assertFalse();
    });
  });

  describe('ClueService', () => {
    it('重复拾取同一条线索只记一次', 0, () => {
      const state: GameState = new GameState();
      expect(ClueService.collectClue(state, ClueId.CLUE_A)).assertTrue();
      expect(ClueService.collectClue(state, ClueId.CLUE_A)).assertFalse();
      expect(ClueService.count(state)).assertEqual(1);
      expect(ClueService.hasClue(state, ClueId.CLUE_A)).assertTrue();
      expect(ClueService.hasClue(state, ClueId.CLUE_B)).assertFalse();
    });

    it('hasAll与missing互相对应', 0, () => {
      const state: GameState = new GameState();
      state.collectedClues.add(ClueId.CLUE_A);
      const ids: ClueId[] = [ClueId.CLUE_A, ClueId.CLUE_B];
      expect(ClueService.hasAll(state, ids)).assertFalse();
      expect(ClueService.missing(state, ids).length).assertEqual(1);
      expect(ClueService.missing(state, ids)[0]).assertEqual(ClueId.CLUE_B);
    });
  });

  describe('EventService', () => {
    it('套话路线可在杂物箱拿到D_E_F三条线索', 0, () => {
      const state: GameState = new GameState();
      state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_PROBE);
      const event: EventInfo | undefined = findEvent(EventId.PLAY_BOX);
      expect(event === undefined).assertFalse();
      if (event !== undefined) {
        const result: EventResult = EventService.finishEvent(state, event);
        expect(result.grantedClueIds.length).assertEqual(3);
        expect(ClueService.hasClue(state, ClueId.CLUE_D)).assertTrue();
        expect(ClueService.hasClue(state, ClueId.CLUE_E)).assertTrue();
        expect(ClueService.hasClue(state, ClueId.CLUE_F)).assertTrue();
        expect(state.triggeredEvents.has(EventId.PLAY_BOX)).assertTrue();
      }
    });

    it('直接质问路线拿不到便签纸与备用钥匙', 0, () => {
      const state: GameState = new GameState();
      state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_CONFRONT);
      const event: EventInfo | undefined = findEvent(EventId.PLAY_BOX);
      if (event !== undefined) {
        const result: EventResult = EventService.finishEvent(state, event);
        expect(result.grantedClueIds.length).assertEqual(1);
        expect(ClueService.hasClue(state, ClueId.CLUE_D)).assertTrue();
        expect(ClueService.hasClue(state, ClueId.CLUE_E)).assertFalse();
        expect(ClueService.hasClue(state, ClueId.CLUE_F)).assertFalse();
        expect(result.missedHints.length).assertEqual(2);
      }
    });

    it('持有线索B时管理员的隐藏对话才会出现', 0, () => {
      const state: GameState = new GameState();
      const event: EventInfo | undefined = findEvent(EventId.LIB_ADMIN);
      if (event !== undefined) {
        const before: number = EventService.buildDialogues(state, event).length;
        ClueService.collectClue(state, ClueId.CLUE_B);
        const after: number = EventService.buildDialogues(state, event).length;
        expect(after > before).assertTrue();
      }
    });

    it('序幕事件结算后阶段推进到现场调查', 0, () => {
      const state: GameState = new GameState();
      const event: EventInfo | undefined = findEvent(EventId.EVENT_START);
      if (event !== undefined) {
        const result: EventResult = EventService.finishEvent(state, event);
        expect(result.stageChanged).assertTrue();
        expect(state.stage).assertEqual(1);
      }
    });

    it('点位内多事件按顺序逐个触发', 0, () => {
      const state: GameState = new GameState();
      const point: PointInfo = {
        id: 'p_lib_counter',
        name: '管理员柜台',
        brief: '',
        eventIds: [EventId.LIB_ADMIN, EventId.LIB_COUNTER]
      };
      expect(EventService.nextEventOf(state, point)).assertEqual(EventId.LIB_ADMIN);
      state.triggeredEvents.add(EventId.LIB_ADMIN);
      expect(EventService.nextEventOf(state, point)).assertEqual(EventId.LIB_COUNTER);
      state.triggeredEvents.add(EventId.LIB_COUNTER);
      expect(EventService.pointFinished(state, point)).assertTrue();
    });

    it('提交最终抉择后归档并记录结局', 0, () => {
      const state: GameState = new GameState();
      state.collectedClues.add(ClueId.CLUE_A);
      state.collectedClues.add(ClueId.CLUE_B);
      state.collectedClues.add(ClueId.CLUE_F);
      const ending: EndingType = EventService.submitFinalChoice(state, OptionIds.FINAL_HUMAN);
      expect(ending).assertEqual(EndingType.TRUTH);
      expect(state.isFinished).assertTrue();
      expect(state.lastEnding).assertEqual(EndingType.TRUTH);
      expect(state.triggeredEvents.has(EventId.ENDING_JUDGE)).assertTrue();
    });
  });
}
