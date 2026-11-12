import { describe, it, expect } from '@ohos/hypium';
import { ClueId, EndingType, EventId, GameStage, SceneId } from '../main/ets/model/GameEnums';
import { GameState, SaveSnapshot } from '../main/ets/model/GameState';
import { OptionIds } from '../main/ets/model/GameConstants';
import { findEvent, findScene } from '../main/ets/model/StoryConfig';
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

    it('先探杂物箱、后回储物柜套话，仍能补齐便签纸与备用钥匙', 0, () => {
      const state: GameState = new GameState();
      const event: EventInfo | undefined = findEvent(EventId.PLAY_BOX);
      expect(event === undefined).assertFalse();
      if (event !== undefined) {
        // 第一次调查：选择尚未做出，事件挂起、不标记完成
        const first: EventResult = EventService.finishEvent(state, event);
        expect(first.deferred).assertTrue();
        expect(state.triggeredEvents.has(EventId.PLAY_BOX)).assertFalse();
        expect(ClueService.hasClue(state, ClueId.CLUE_D)).assertTrue();
        expect(ClueService.hasClue(state, ClueId.CLUE_F)).assertFalse();

        // 点位仍可再次进入
        const point: PointInfo = {
          id: 'p_play_box', name: '杂物箱', brief: '', eventIds: [EventId.PLAY_BOX]
        };
        expect(EventService.nextInteractionOf(state, point)).assertEqual(EventId.PLAY_BOX);

        // 回走廊套话后再来，链式条件补齐
        state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_PROBE);
        const second: EventResult = EventService.finishEvent(state, event);
        expect(second.deferred).assertFalse();
        expect(ClueService.hasClue(state, ClueId.CLUE_E)).assertTrue();
        expect(ClueService.hasClue(state, ClueId.CLUE_F)).assertTrue();
        expect(state.triggeredEvents.has(EventId.PLAY_BOX)).assertTrue();
        expect(EventService.nextEventOf(state, point) === undefined).assertTrue();
      }
    });

    it('直接质问属于已做的相反选择，E/F 永久错过且事件正常完成', 0, () => {
      const state: GameState = new GameState();
      state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_CONFRONT);
      const event: EventInfo | undefined = findEvent(EventId.PLAY_BOX);
      if (event !== undefined) {
        const result: EventResult = EventService.finishEvent(state, event);
        expect(result.deferred).assertFalse();
        expect(state.triggeredEvents.has(EventId.PLAY_BOX)).assertTrue();
        expect(ClueService.hasClue(state, ClueId.CLUE_F)).assertFalse();
      }
    });

    it('管理员对话完成后仍可再次进入（可重访事件）', 0, () => {
      const state: GameState = new GameState();
      const point: PointInfo = {
        id: 'p_lib_counter', name: '管理员柜台', brief: '',
        eventIds: [EventId.LIB_ADMIN, EventId.LIB_COUNTER]
      };
      state.triggeredEvents.add(EventId.LIB_ADMIN);
      state.triggeredEvents.add(EventId.LIB_COUNTER);
      expect(EventService.pointFinished(state, point)).assertTrue();
      expect(EventService.nextEventOf(state, point) === undefined).assertTrue();
      expect(EventService.nextInteractionOf(state, point)).assertEqual(EventId.LIB_ADMIN);
      const admin: EventInfo | undefined = findEvent(EventId.LIB_ADMIN);
      expect(admin === undefined ? false : admin.repeatable === true).assertTrue();
    });

    it('看台追问细节后，杂物箱会多出一条推理旁白', 0, () => {
      const state: GameState = new GameState();
      const event: EventInfo | undefined = findEvent(EventId.PLAY_BOX);
      if (event !== undefined) {
        const before: number = EventService.buildDialogues(state, event).length;
        state.selectRecord.set(EventId.PLAY_STEP, OptionIds.STEP_DETAIL);
        const after: number = EventService.buildDialogues(state, event).length;
        expect(after > before).assertTrue();
      }
    });
  });

  describe('GameState 存档序列化', () => {
    it('快照往返后场景、阶段、线索、选择与结局全部还原', 0, () => {
      const state: GameState = new GameState();
      state.currentScene = SceneId.PLAYGROUND;
      state.stage = GameStage.REASONING;
      state.collectedClues.add(ClueId.CLUE_A);
      state.collectedClues.add(ClueId.CLUE_F);
      state.triggeredEvents.add(EventId.HALL_WINDOW);
      state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_PROBE);
      state.isFinished = true;
      state.lastEnding = EndingType.TRUTH;

      const restored: GameState = GameState.fromSnapshot(state.toSnapshot());
      expect(restored.currentScene).assertEqual(SceneId.PLAYGROUND);
      expect(restored.stage).assertEqual(GameStage.REASONING);
      expect(restored.collectedClues.size).assertEqual(2);
      expect(ClueService.hasClue(restored, ClueId.CLUE_A)).assertTrue();
      expect(restored.triggeredEvents.has(EventId.HALL_WINDOW)).assertTrue();
      expect(restored.selectRecord.get(EventId.HALL_LOCKER)).assertEqual(OptionIds.LOCKER_PROBE);
      expect(restored.isFinished).assertTrue();
      expect(restored.lastEnding).assertEqual(EndingType.TRUTH);
    });

    it('字段缺失或非法的快照降级为空存档，不抛异常', 0, () => {
      const snap: SaveSnapshot = new SaveSnapshot();
      snap.currentScene = 'nowhere';
      snap.stage = 99;
      snap.collectedClues = ['c01', '', 'not-a-clue'];
      snap.triggeredEvents = [];
      snap.selectRecord = {};
      snap.lastEnding = 'unknown';

      const restored: GameState = GameState.fromSnapshot(snap);
      expect(restored.currentScene).assertEqual(SceneId.HALL);
      expect(restored.stage).assertEqual(GameStage.INIT);
      // 空字符串与非法 ID 不会被识别为合法线索以外的字段，只保留非空字符串
      expect(restored.collectedClues.size).assertEqual(2);
      expect(restored.collectedClues.has('')).assertFalse();
      expect(restored.isFinished).assertFalse();
      expect(restored.lastEnding === undefined).assertTrue();
    });

    it('空快照等价于新游戏', 0, () => {
      const restored: GameState = GameState.fromSnapshot(new SaveSnapshot());
      expect(restored.collectedClues.size).assertEqual(0);
      expect(restored.triggeredEvents.size).assertEqual(0);
      expect(restored.selectRecord.size).assertEqual(0);
      expect(restored.stage).assertEqual(GameStage.INIT);
    });
  });

  describe('点位状态与重开本章', () => {
    it('还没做相关选择时点位判定为「还没查完」，做过相反选择后不再挂起', 0, () => {
      const play = findScene(SceneId.PLAYGROUND);
      expect(play !== undefined).assertTrue();
      if (play === undefined) {
        return;
      }
      const box = play.points[play.points.length - 1];
      const state: GameState = new GameState();
      expect(EventService.pointDeferred(state, box)).assertTrue();

      state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_CONFRONT);
      expect(EventService.pointDeferred(state, box)).assertFalse();
    });

    it('重开本章会连带退回依赖本章选择的下游点位，错过的线索可以重新拿到', 0, () => {
      const hall = findScene(SceneId.HALL);
      const play = findScene(SceneId.PLAYGROUND);
      const locker = findEvent(EventId.HALL_LOCKER);
      const box = findEvent(EventId.PLAY_BOX);
      expect(hall !== undefined && play !== undefined && locker !== undefined && box !== undefined).assertTrue();
      if (hall === undefined || play === undefined || locker === undefined || box === undefined) {
        return;
      }

      // 玩家先「直接质问」再去杂物箱：只有线索 D，E/F 错过
      const state: GameState = new GameState();
      state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_CONFRONT);
      EventService.finishEvent(state, locker);
      EventService.finishEvent(state, box);
      expect(ClueService.hasClue(state, ClueId.CLUE_E)).assertFalse();
      expect(ClueService.hasClue(state, ClueId.CLUE_F)).assertFalse();
      expect(EventService.pointFinished(state, play.points[play.points.length - 1])).assertTrue();

      // 重开走廊本章：本章选择清空，杂物箱被连带退回未调查
      const cleared: number = EventService.resetScene(state, hall);
      expect(cleared > 1).assertTrue();
      expect(state.selectRecord.has(EventId.HALL_LOCKER)).assertFalse();
      expect(state.triggeredEvents.has(EventId.PLAY_BOX)).assertFalse();

      // 重新套话后再查杂物箱，E 与 F 依次到手
      state.selectRecord.set(EventId.HALL_LOCKER, OptionIds.LOCKER_PROBE);
      EventService.finishEvent(state, locker);
      const result: EventResult = EventService.finishEvent(state, box);
      expect(result.deferred).assertFalse();
      expect(ClueService.hasClue(state, ClueId.CLUE_E)).assertTrue();
      expect(ClueService.hasClue(state, ClueId.CLUE_F)).assertTrue();
    });
  });
}
