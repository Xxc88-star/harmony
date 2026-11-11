/**
 * 网页版引擎单元测试（零依赖，Node 直接运行）
 *   node web/tests/engine.test.js
 *
 * 覆盖与 ArkTS 版 Service.test.ets 相同的 12 组用例，
 * 保证两套实现的剧情分支与结局判定完全一致。
 */
'use strict';

const fs = require('fs');
const path = require('path');
const vm = require('vm');

/* ---------------- 加载被测代码 ---------------- */

global.window = global;

// localStorage 桩：验证存档往返与容错
const memory = new Map();
global.localStorage = {
  getItem: (k) => (memory.has(k) ? memory.get(k) : null),
  setItem: (k, v) => { memory.set(k, String(v)); },
  removeItem: (k) => { memory.delete(k); },
  clear: () => { memory.clear(); }
};

const dir = path.join(__dirname, '..', 'js');
vm.runInThisContext(fs.readFileSync(path.join(dir, 'data.js'), 'utf8'));
vm.runInThisContext(fs.readFileSync(path.join(dir, 'engine.js'), 'utf8'));

const MA = global.MA;

/* ---------------- 极简断言框架 ---------------- */

let passed = 0;
let failed = 0;
const failures = [];

function expect(actual) {
  return {
    toBe(expected, label) {
      if (Object.is(actual, expected)) {
        passed++;
      } else {
        failed++;
        failures.push(`${label || ''} 期望 ${JSON.stringify(expected)}，实际 ${JSON.stringify(actual)}`);
      }
    },
    toBeTruthy(label) {
      if (actual) {
        passed++;
      } else {
        failed++;
        failures.push(`${label || ''} 期望为真，实际 ${JSON.stringify(actual)}`);
      }
    },
    toBeFalsy(label) {
      if (!actual) {
        passed++;
      } else {
        failed++;
        failures.push(`${label || ''} 期望为假，实际 ${JSON.stringify(actual)}`);
      }
    },
    toEqual(expected, label) {
      const a = JSON.stringify(actual);
      const b = JSON.stringify(expected);
      if (a === b) {
        passed++;
      } else {
        failed++;
        failures.push(`${label || ''} 期望 ${b}，实际 ${a}`);
      }
    }
  };
}

function test(name, fn) {
  try {
    fn();
    console.log('  ✓ ' + name);
  } catch (err) {
    failed++;
    failures.push(name + ' 抛出异常: ' + err.message);
    console.log('  ✗ ' + name + ' -> ' + err.message);
  }
}

/** 跑完整条真相路线的工具函数 */
function playTruthRoute() {
  const state = new MA.GameState();

  // 序幕
  MA.EventService.finishEvent(state, MA.findEvent('e01'));

  // 走廊：门口 -> 窗台 -> 储物柜（套话）
  MA.EventService.finishEvent(state, MA.findEvent('e02'));
  MA.EventService.finishEvent(state, MA.findEvent('e03'));
  MA.EventService.recordChoice(state, 'e04', MA.OPT.LOCKER_PROBE);
  MA.EventService.finishEvent(state, MA.findEvent('e04'));

  // 图书馆
  MA.EventService.finishEvent(state, MA.findEvent('e05'));
  MA.EventService.finishEvent(state, MA.findEvent('e06'));
  MA.EventService.finishEvent(state, MA.findEvent('e07'));

  // 操场
  MA.EventService.finishEvent(state, MA.findEvent('e08'));
  MA.EventService.finishEvent(state, MA.findEvent('e09'));

  return state;
}

/** 跑「直接质问」路线：拿不到 E，因此也拿不到 F */
function playConfrontRoute() {
  const state = new MA.GameState();
  MA.EventService.finishEvent(state, MA.findEvent('e01'));
  MA.EventService.finishEvent(state, MA.findEvent('e02'));
  MA.EventService.finishEvent(state, MA.findEvent('e03'));
  MA.EventService.recordChoice(state, 'e04', MA.OPT.LOCKER_CONFRONT);
  MA.EventService.finishEvent(state, MA.findEvent('e04'));
  MA.EventService.finishEvent(state, MA.findEvent('e05'));
  MA.EventService.finishEvent(state, MA.findEvent('e06'));
  MA.EventService.finishEvent(state, MA.findEvent('e07'));
  MA.EventService.finishEvent(state, MA.findEvent('e08'));
  MA.EventService.finishEvent(state, MA.findEvent('e09'));
  return state;
}

/* ---------------- 用例 ---------------- */

console.log('\n迷雾档案 · 网页版引擎测试\n');

console.log('用例 1 · 剧情红线：点位事件按顺序推进');
test('走廊窗台返回 e03，全部触发后返回 undefined', () => {
  const state = new MA.GameState();
  const point = MA.findPoint('p_hall_window');

  expect(MA.EventService.nextEventOf(state, point)).toBe('e03', '首次');
  MA.EventService.finishEvent(state, MA.findEvent('e03'));
  expect(MA.EventService.nextEventOf(state, point)).toBe(undefined, '完成后');
  expect(MA.EventService.pointFinished(state, point)).toBe(true, 'pointFinished');
});

test('管理员柜台两个事件依次触发（e06 -> e07）', () => {
  const state = new MA.GameState();
  const point = MA.findPoint('p_lib_counter');
  expect(MA.EventService.nextEventOf(state, point)).toBe('e06', '第一次');
  MA.EventService.finishEvent(state, MA.findEvent('e06'));
  expect(MA.EventService.nextEventOf(state, point)).toBe('e07', '第二次');
  MA.EventService.finishEvent(state, MA.findEvent('e07'));
  expect(MA.EventService.nextEventOf(state, point)).toBe(undefined, '第三次');
});

console.log('\n用例 2 · 线索发放与前置条件');
test('窗台调查发放线索 A', () => {
  const state = new MA.GameState();
  const result = MA.EventService.finishEvent(state, MA.findEvent('e03'));
  expect(result.grantedClueIds).toEqual(['c01'], '发放列表');
  expect(MA.ClueService.hasClue(state, 'c01')).toBe(true, '持有 A');
});

test('未持有 B 时，王老师的隐藏对话不出现', () => {
  const state = new MA.GameState();
  const before = MA.EventService.buildDialogues(state, MA.findEvent('e06')).length;
  MA.ClueService.collectClue(state, 'c02');
  const after = MA.EventService.buildDialogues(state, MA.findEvent('e06')).length;
  expect(before).toBe(3, '无 B 时句数');
  expect(after).toBe(5, '有 B 时句数');
  expect(after - before).toBe(2, '隐藏对话 2 句');
});

console.log('\n用例 3 · 分支选择决定线索链');

test('选「套话」后，杂物箱一次给出 C/D/E/F 中的 D、E、F', () => {
  const state = playTruthRoute();
  expect(MA.ClueService.hasClue(state, 'c04')).toBe(true, '有 D');
  expect(MA.ClueService.hasClue(state, 'c05')).toBe(true, '有 E');
  expect(MA.ClueService.hasClue(state, 'c06')).toBe(true, '有 F');
  expect(MA.ClueService.count(state)).toBe(6, '共 6 条');
});

test('选「直接质问」后，E 与 F 永久丢失并给出提示', () => {
  const state = playConfrontRoute();
  expect(MA.ClueService.hasClue(state, 'c04')).toBe(true, '有 D');
  expect(MA.ClueService.hasClue(state, 'c05')).toBe(false, '无 E');
  expect(MA.ClueService.hasClue(state, 'c06')).toBe(false, '无 F');
  expect(MA.ClueService.count(state)).toBe(4, '共 4 条');
});

test('链式条件：E 是 F 的前置，顺序结算可以成立', () => {
  const state = new MA.GameState();
  const event = MA.findEvent('e09');
  const grantE = event.grants[1];
  const grantF = event.grants[2];

  // 没有选「套话」：E 不满足，F 依赖 E 也不满足
  expect(MA.EventService.grantSatisfied(state, grantE)).toBe(false, 'E 未满足');
  expect(MA.EventService.grantSatisfied(state, grantF)).toBe(false, 'F 未满足');

  // 记录选择并结算：E 先入袋，随后 F 的条件成立
  MA.EventService.recordChoice(state, 'e04', MA.OPT.LOCKER_PROBE);
  const result = MA.EventService.finishEvent(state, event);
  expect(result.grantedClueIds).toEqual(['c04', 'c05', 'c06'], '一次结算拿到 D/E/F');
});

console.log('\n用例 4 · 最终选项解锁与结局判定');

test('关键线索不全时，人为破坏选项不可用', () => {
  const state = playConfrontRoute();
  const human = MA.findEvent('e11').options[0];
  expect(MA.EventService.optionUsable(state, human)).toBe(false, '不可用');
  expect(MA.JudgeService.canUnlockTruth(state)).toBe(false, '真相未解锁');
});

test('集齐 A/B/F 且选择人为破坏 -> 真相结局', () => {
  const state = playTruthRoute();
  expect(MA.JudgeService.canUnlockTruth(state)).toBe(true, '真相已解锁');
  const ending = MA.EventService.submitFinalChoice(state, MA.OPT.FINAL_HUMAN);
  expect(ending).toBe('truth', '结局类型');
  expect(state.isFinished).toBe(true, '已归档');
  expect(state.lastEnding).toBe('truth', 'lastEnding');
});

test('集齐 A/B/F 但选择设备意外 -> 仍是误会结局', () => {
  const state = playTruthRoute();
  const ending = MA.EventService.submitFinalChoice(state, MA.OPT.FINAL_ACCIDENT);
  expect(ending).toBe('misunderstand', '结局类型');
});

test('缺关键线索时即使选人为破坏，也判为误会结局', () => {
  const state = playConfrontRoute();
  const ending = MA.EventService.submitFinalChoice(state, MA.OPT.FINAL_HUMAN);
  expect(ending).toBe('misunderstand', '结局类型');
});

test('校验结论文案随线索补齐而变化', () => {
  const state = new MA.GameState();
  expect(MA.JudgeService.verdictText(state).indexOf('断口') > -1).toBe(true, '缺线索时提示断口');
  MA.ClueService.collectClue(state, 'c01');
  MA.ClueService.collectClue(state, 'c02');
  MA.ClueService.collectClue(state, 'c06');
  expect(MA.JudgeService.verdictText(state).indexOf('闭合') > -1).toBe(true, '集齐后提示闭合');
});

console.log('\n用例 5 · 阶段推进与统计');

test('序幕结算后进入探索阶段', () => {
  const state = new MA.GameState();
  expect(state.stage).toBe(0, '初始');
  MA.EventService.finishEvent(state, MA.findEvent('e01'));
  expect(state.stage).toBe(1, '探索');
  MA.EventService.enterReasoning(state);
  expect(state.stage).toBe(2, '推理');
});

test('完成点位数统计正确', () => {
  const state = playTruthRoute();
  expect(MA.EventService.completedPointCount(state)).toBe(7, '7 个点位全部完成');
  expect(MA.EventService.completedPointCountOfScene(state, MA.findScene('hall'))).toBe(3, '走廊 3 个');
});

console.log('\n用例 6 · 存档序列化与容错');

test('Set / Map 序列化为数组与对象，读回后完全还原', () => {
  const state = playTruthRoute();
  const saved = MA.SaveManager.save(state);
  expect(saved).toBe(true, '写入成功');

  const loaded = MA.SaveManager.load();
  expect(loaded.collectedClues.size).toBe(6, '线索数');
  expect(loaded.triggeredEvents.size).toBe(9, '事件数');
  expect(loaded.selectRecord.get('e04')).toBe(MA.OPT.LOCKER_PROBE, '选择记录');
  expect(loaded.currentScene).toBe('hall', '场景');
  expect(loaded.stage).toBe(1, '阶段');
});

test('损坏的存档按空档处理，不抛异常', () => {
  memory.set(MA.CONST.STORE_NAME + '/' + MA.CONST.SAVE_KEY, '{ this is not json');
  expect(MA.SaveManager.load()).toBe(null, '返回 null');

  memory.set(MA.CONST.STORE_NAME + '/' + MA.CONST.SAVE_KEY, 'null');
  expect(MA.SaveManager.load()).toBe(null, 'null 存档返回 null');
});

test('字段缺失 / 类型非法的快照降级为默认值', () => {
  const state = MA.GameState.fromSnapshot({ currentScene: 'unknown', stage: 99, collectedClues: 'oops' });
  expect(state.currentScene).toBe('hall', '非法场景回退');
  expect(state.stage).toBe(0, '非法阶段回退');
  expect(state.collectedClues.size).toBe(0, '非法线索数组降级');
});

test('存档可跨「重启」继续：读档后点位状态一致', () => {
  const state = playTruthRoute();
  MA.SaveManager.save(state);
  const resumed = MA.SaveManager.load();
  const point = MA.findPoint('p_play_box');
  expect(MA.EventService.nextEventOf(resumed, point)).toBe(undefined, '点位保持已完成');
  expect(MA.JudgeService.canUnlockTruth(resumed)).toBe(true, '真相仍可解锁');
});

/* ---------------- 汇总 ---------------- */

console.log('\n' + '─'.repeat(48));
if (failed === 0) {
  console.log(`全部通过：${passed} 项断言，0 失败`);
  process.exit(0);
} else {
  console.log(`未通过：${passed} 项通过，${failed} 项失败`);
  failures.forEach((f) => console.log('  · ' + f));
  process.exit(1);
}
