/**
 * 游戏引擎层（网页版）
 * 与 ArkTS 版 model/GameState.ets + service/* 逻辑一一对应：
 *   GameState    —— 剧情状态机与存档快照
 *   ClueService  —— 线索持有判定
 *   EventService —— 事件驱动、对话过滤、选项可用性、结算发放
 *   JudgeService —— 关键线索核对与结局判定
 *   SaveManager  —— localStorage 持久化（容错：损坏存档按空档处理）
 * 不依赖任何 DOM，可直接在 Node 中跑单元测试。
 */
(function (global) {
  'use strict';

  var MA = global.MA = global.MA || {};

  /* ==================== 状态机 ==================== */

  function GameState() {
    this.currentScene = 'hall';
    this.stage = 0;
    this.collectedClues = new Set();
    this.triggeredEvents = new Set();
    this.selectRecord = new Map();
    this.isFinished = false;
    this.lastEnding = null;
  }

  GameState.prototype.reset = function () {
    this.currentScene = 'hall';
    this.stage = 0;
    this.collectedClues = new Set();
    this.triggeredEvents = new Set();
    this.selectRecord = new Map();
    this.isFinished = false;
    this.lastEnding = null;
  };

  /** 输出可序列化快照：Set -> 数组，Map -> 字面量对象 */
  GameState.prototype.toSnapshot = function () {
    var snap = {
      currentScene: this.currentScene,
      stage: this.stage,
      collectedClues: [],
      triggeredEvents: [],
      selectRecord: {},
      isFinished: this.isFinished,
      lastEnding: this.lastEnding === null ? '' : this.lastEnding
    };
    this.collectedClues.forEach(function (v) { snap.collectedClues.push(v); });
    this.triggeredEvents.forEach(function (v) { snap.triggeredEvents.push(v); });
    this.selectRecord.forEach(function (v, k) { snap.selectRecord[k] = v; });
    return snap;
  };

  function toSet(arr) {
    var set = new Set();
    if (!Array.isArray(arr)) {
      return set;
    }
    for (var i = 0; i < arr.length; i++) {
      if (typeof arr[i] === 'string' && arr[i].length > 0) {
        set.add(arr[i]);
      }
    }
    return set;
  }

  function toMap(rec) {
    var map = new Map();
    if (rec === null || typeof rec !== 'object') {
      return map;
    }
    var keys = Object.keys(rec);
    for (var i = 0; i < keys.length; i++) {
      if (typeof rec[keys[i]] === 'string') {
        map.set(keys[i], rec[keys[i]]);
      }
    }
    return map;
  }

  function toScene(value) {
    if (value === 'library' || value === 'playground' || value === 'hall') {
      return value;
    }
    return 'hall';
  }

  function toStage(value) {
    if (value === 3) { return 3; }
    if (value === 2) { return 2; }
    if (value === 1) { return 1; }
    return 0;
  }

  function toEnding(value) {
    return value === 'truth' || value === 'misunderstand' ? value : null;
  }

  /** 由快照还原（字段缺失 / 非法时降级为空档，绝不抛错） */
  GameState.fromSnapshot = function (snap) {
    var state = new GameState();
    if (snap === null || typeof snap !== 'object') {
      return state;
    }
    state.currentScene = toScene(snap.currentScene);
    state.stage = toStage(snap.stage);
    state.collectedClues = toSet(snap.collectedClues);
    state.triggeredEvents = toSet(snap.triggeredEvents);
    state.selectRecord = toMap(snap.selectRecord);
    state.isFinished = snap.isFinished === true;
    state.lastEnding = toEnding(snap.lastEnding);
    return state;
  };

  MA.GameState = GameState;

  /* ==================== 线索服务 ==================== */

  var ClueService = {
    hasClue: function (state, clueId) {
      return state.collectedClues.has(clueId);
    },

    hasAll: function (state, clueIds) {
      for (var i = 0; i < clueIds.length; i++) {
        if (!state.collectedClues.has(clueIds[i])) {
          return false;
        }
      }
      return true;
    },

    missing: function (state, clueIds) {
      var result = [];
      for (var i = 0; i < clueIds.length; i++) {
        if (!state.collectedClues.has(clueIds[i])) {
          result.push(clueIds[i]);
        }
      }
      return result;
    },

    /** 拾取线索；已存在返回 false（避免重复提示） */
    collectClue: function (state, clueId) {
      if (state.collectedClues.has(clueId)) {
        return false;
      }
      state.collectedClues.add(clueId);
      return true;
    },

    count: function (state) {
      return state.collectedClues.size;
    },

    hasChoice: function (state, eventId, optionId) {
      return state.selectRecord.get(eventId) === optionId;
    }
  };

  /* ==================== 事件驱动服务 ==================== */

  function EventResult() {
    this.grantedClueIds = [];
    this.missedHints = [];
    this.stageChanged = false;
    this.isNewlyTriggered = false;
  }

  var EventService = {
    /** 点位上下一个待触发事件；undefined 表示已调查完 */
    nextEventOf: function (state, point) {
      for (var i = 0; i < point.eventIds.length; i++) {
        if (!state.triggeredEvents.has(point.eventIds[i])) {
          return point.eventIds[i];
        }
      }
      return undefined;
    },

    pointFinished: function (state, point) {
      return EventService.nextEventOf(state, point) === undefined;
    },

    completedPointCount: function (state) {
      var count = 0;
      for (var i = 0; i < MA.SCENES.length; i++) {
        var points = MA.SCENES[i].points;
        for (var j = 0; j < points.length; j++) {
          if (EventService.pointFinished(state, points[j])) {
            count++;
          }
        }
      }
      return count;
    },

    completedPointCountOfScene: function (state, scene) {
      var count = 0;
      for (var i = 0; i < scene.points.length; i++) {
        if (EventService.pointFinished(state, scene.points[i])) {
          count++;
        }
      }
      return count;
    },

    sceneTouched: function (state, scene) {
      for (var i = 0; i < scene.points.length; i++) {
        var ids = scene.points[i].eventIds;
        for (var j = 0; j < ids.length; j++) {
          if (state.triggeredEvents.has(ids[j])) {
            return true;
          }
        }
      }
      return false;
    },

    choiceSatisfied: function (state, condition) {
      if (condition === undefined || condition === null) {
        return true;
      }
      return state.selectRecord.get(condition.event) === condition.optionId;
    },

    cluesSatisfied: function (state, clues) {
      if (clues === undefined || clues === null) {
        return true;
      }
      return ClueService.hasAll(state, clues);
    },

    eventsSatisfied: function (state, events) {
      if (events === undefined || events === null) {
        return true;
      }
      for (var i = 0; i < events.length; i++) {
        if (!state.triggeredEvents.has(events[i])) {
          return false;
        }
      }
      return true;
    },

    dialogueVisible: function (state, line) {
      if (!EventService.cluesSatisfied(state, line.requireClues)) {
        return false;
      }
      if (!EventService.eventsSatisfied(state, line.requireEvents)) {
        return false;
      }
      return EventService.choiceSatisfied(state, line.requireChoice);
    },

    buildDialogues: function (state, info) {
      var lines = [];
      for (var i = 0; i < info.dialogues.length; i++) {
        if (EventService.dialogueVisible(state, info.dialogues[i])) {
          lines.push(info.dialogues[i]);
        }
      }
      return lines;
    },

    optionUsable: function (state, rule) {
      if (!EventService.cluesSatisfied(state, rule.requiredClues)) {
        return false;
      }
      return EventService.eventsSatisfied(state, rule.requiredEvents);
    },

    /** 当前应展示的选项（含置灰项，按 hideWhenLocked 过滤） */
    visibleOptions: function (state, info) {
      var result = [];
      if (info.options === undefined) {
        return result;
      }
      for (var i = 0; i < info.options.length; i++) {
        var rule = info.options[i];
        var usable = EventService.optionUsable(state, rule);
        if (!usable && rule.hideWhenLocked === true) {
          continue;
        }
        result.push(rule);
      }
      return result;
    },

    recordChoice: function (state, eventId, optionId) {
      state.selectRecord.set(eventId, optionId);
    },

    grantSatisfied: function (state, grant) {
      if (!EventService.cluesSatisfied(state, grant.requireClues)) {
        return false;
      }
      if (!EventService.eventsSatisfied(state, grant.requireEvents)) {
        return false;
      }
      return EventService.choiceSatisfied(state, grant.requireChoice);
    },

    /**
     * 事件结算：标记已触发 -> 按条件发放线索 -> 推进阶段。
     * 按 grants 顺序结算，因此「先拿 E 再拿 F」的链式条件可以成立。
     */
    finishEvent: function (state, info) {
      var result = new EventResult();
      result.isNewlyTriggered = !state.triggeredEvents.has(info.id);
      state.triggeredEvents.add(info.id);

      if (info.grants !== undefined) {
        for (var i = 0; i < info.grants.length; i++) {
          var grant = info.grants[i];
          if (EventService.grantSatisfied(state, grant)) {
            if (ClueService.collectClue(state, grant.clue)) {
              result.grantedClueIds.push(grant.clue);
            }
          } else if (grant.failText !== undefined) {
            result.missedHints.push(grant.failText);
          }
        }
      }

      if (info.id === 'e01' && state.stage === 0) {
        state.stage = 1;
        result.stageChanged = true;
      }
      return result;
    },

    enterReasoning: function (state) {
      state.triggeredEvents.add('e10');
      if (state.stage !== 3) {
        state.stage = 2;
      }
    },

    submitFinalChoice: function (state, optionId) {
      EventService.recordChoice(state, 'e11', optionId);
      state.triggeredEvents.add('e11');
      state.stage = 3;
      var ending = JudgeService.judge(state);
      state.lastEnding = ending;
      state.isFinished = true;
      state.triggeredEvents.add('e12');
      return ending;
    },

    moveToScene: function (state, sceneId) {
      if (MA.findScene(sceneId) !== undefined) {
        state.currentScene = sceneId;
      }
    },

    eventTitle: function (eventId) {
      var info = MA.findEvent(eventId);
      return info === undefined ? '' : info.title;
    }
  };

  /* ==================== 结局判定服务 ==================== */

  var JudgeService = {
    missingKeyClues: function (state) {
      return ClueService.missing(state, MA.KEY_CLUES);
    },

    /** 真相选项是否解锁：A + B + F 全部到手 */
    canUnlockTruth: function (state) {
      return ClueService.hasAll(state, MA.KEY_CLUES);
    },

    keyClueChecks: function (state) {
      var labels = ['A', 'B', 'F'];
      var rows = [];
      for (var i = 0; i < MA.KEY_CLUES.length; i++) {
        var id = MA.KEY_CLUES[i];
        rows.push({
          clueId: id,
          label: labels[i],
          name: MA.clueName(id),
          collected: ClueService.hasClue(state, id)
        });
      }
      return rows;
    },

    /**
     * 真相结局 —— 集齐 A、B、F，且最终选择指向人为破坏；
     * 误会结局 —— 缺少任意关键线索，或选择设备意外损坏。
     */
    judge: function (state) {
      var choice = state.selectRecord.get('e11');
      if (choice === MA.OPT.FINAL_HUMAN && JudgeService.canUnlockTruth(state)) {
        return 'truth';
      }
      return 'misunderstand';
    },

    verdictText: function (state) {
      var missing = JudgeService.missingKeyClues(state);
      if (missing.length === 0) {
        return '线索链闭合：窗台的橡胶碎片证明设备被人为拆卸，借阅登记单锁定案发前一天的行踪，备用钥匙则把嫌疑人指回广播站内部。';
      }
      var names = [];
      for (var i = 0; i < missing.length; i++) {
        names.push('「' + MA.clueName(missing[i]) + '」');
      }
      return '线索链仍有断口：缺少 ' + names.join('、') + '。在证据闭合之前，任何结论都只是猜测。';
    }
  };

  /* ==================== 存档管理 ==================== */

  var SaveManager = {
    _key: null,

    _storageKey: function () {
      if (SaveManager._key === null) {
        SaveManager._key = MA.CONST.STORE_NAME + '/' + MA.CONST.SAVE_KEY;
      }
      return SaveManager._key;
    },

    _safeStorage: function () {
      try {
        var s = global.localStorage;
        s.setItem('__ma_probe__', '1');
        s.removeItem('__ma_probe__');
        return s;
      } catch (e) {
        return null;
      }
    },

    /** 当前环境是否可用本地存档（隐私模式 / 禁用存储时返回 false） */
    available: function () {
      return SaveManager._safeStorage() !== null;
    },

    hasSave: function () {
      var s = SaveManager._safeStorage();
      if (s === null) {
        return false;
      }
      try {
        var raw = s.getItem(SaveManager._storageKey());
        return typeof raw === 'string' && raw.length > 2;
      } catch (e) {
        return false;
      }
    },

    save: function (state) {
      var s = SaveManager._safeStorage();
      if (s === null) {
        return false;
      }
      try {
        s.setItem(SaveManager._storageKey(), JSON.stringify(state.toSnapshot()));
        return true;
      } catch (e) {
        return false;
      }
    },

    /** 读档失败或损坏时返回 null */
    load: function () {
      var s = SaveManager._safeStorage();
      if (s === null) {
        return null;
      }
      try {
        var raw = s.getItem(SaveManager._storageKey());
        if (typeof raw !== 'string' || raw.length < 2) {
          return null;
        }
        var snap = JSON.parse(raw);
        if (snap === null || typeof snap !== 'object') {
          return null;
        }
        return GameState.fromSnapshot(snap);
      } catch (e) {
        return null;
      }
    },

    clear: function () {
      var s = SaveManager._safeStorage();
      if (s === null) {
        return;
      }
      try {
        s.removeItem(SaveManager._storageKey());
      } catch (e) {
        /* ignore */
      }
    }
  };

  /* ==================== 导出 ==================== */

  MA.ClueService = ClueService;
  MA.EventService = EventService;
  MA.JudgeService = JudgeService;
  MA.SaveManager = SaveManager;
  MA.EventResult = EventResult;

})(typeof window !== 'undefined' ? window : globalThis);
