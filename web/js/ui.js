/**
 * 视图与交互层（网页版）
 * 五个视图：首页 / 场景探索 / 线索板 / 推理 / 结局
 * 弹层：游戏简介、对话（含分支选项）、线索入档
 */
(function (global) {
  'use strict';

  var MA = global.MA;
  var view = document.getElementById('view');
  var overlayRoot = document.getElementById('overlay-root');
  var toastEl = document.getElementById('toast');

  var App = {
    state: null,
    dialog: null,      // 当前对话状态
    switching: false,
    toastTimer: null
  };

  /* ==================== 基础工具 ==================== */

  function esc(value) {
    return String(value).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  function toast(message) {
    toastEl.textContent = message;
    toastEl.classList.add('show');
    if (App.toastTimer) {
      clearTimeout(App.toastTimer);
    }
    App.toastTimer = setTimeout(function () {
      toastEl.classList.remove('show');
    }, 2400);
  }

  function isNarration(speaker) {
    return speaker === MA.CONST.NARRATOR || speaker === '' || speaker === undefined;
  }

  /** 逐字显示；返回控制器，skip() 可立即补全 */
  function typeInto(node, text, done) {
    var i = 0;
    var finished = false;
    var timer = null;
    node.textContent = '';
    node.classList.add('caret');

    function finish() {
      if (finished) {
        return;
      }
      finished = true;
      if (timer) {
        clearInterval(timer);
      }
      node.textContent = text;
      node.classList.remove('caret');
      if (done) {
        done();
      }
    }

    if (!text) {
      finish();
      return { skip: finish };
    }

    timer = setInterval(function () {
      i += 3;
      if (i >= text.length) {
        finish();
        return;
      }
      node.textContent = text.slice(0, i);
    }, 16);

    return {
      skip: finish,
      isDone: function () { return finished; }
    };
  }

  function closeOverlay(node) {
    if (!node) {
      return;
    }
    var panel = node.querySelector('.panel');
    node.classList.add('closing');
    if (panel) {
      panel.classList.add('closing');
    }
    setTimeout(function () {
      if (node.parentNode) {
        node.parentNode.removeChild(node);
      }
    }, 170);
  }

  /* ==================== 路由 ==================== */

  var ROUTES = ['home', 'scene', 'clues', 'reason', 'ending'];

  function currentRoute() {
    var h = (location.hash || '').replace(/^#\/?/, '').split('?')[0];
    return ROUTES.indexOf(h) >= 0 ? h : 'home';
  }

  App.go = function (route) {
    if (currentRoute() === route) {
      App.render();
      return;
    }
    location.hash = '#/' + route;
  };

  App.render = function () {
    var route = currentRoute();

    // 路由守卫：结局页需要已判定；未存档直接访问退回首页
    if (route === 'ending' && App.state.lastEnding === null) {
      location.replace('#/');
      return;
    }
    if (route === 'reason' && App.state.isFinished) {
      location.replace('#/ending');
      return;
    }

    closeAllLayers();

    if (route === 'home') {
      renderHome();
    } else if (route === 'scene') {
      renderScene();
    } else if (route === 'clues') {
      renderClues();
    } else if (route === 'reason') {
      renderReason();
    } else if (route === 'ending') {
      renderEnding();
    }
    view.scrollTop = 0;
  };

  function closeAllLayers() {
    var nodes = overlayRoot.querySelectorAll('.overlay');
    for (var i = 0; i < nodes.length; i++) {
      if (nodes[i].parentNode) {
        nodes[i].parentNode.removeChild(nodes[i]);
      }
    }
  }

  /* ==================== 首页 ==================== */

  function renderHome() {
    var hasSave = MA.SaveManager.hasSave();
    var canSave = MA.SaveManager.available();
    view.innerHTML =
      '<div class="screen home">' +
        '<div class="meta-row"><span>校园悬疑 · 单人剧情</span><span>' + esc(MA.CONST.APP_VERSION) + '</span></div>' +
        '<div class="hero">' +
          '<h1 class="brand">迷雾档案</h1>' +
          '<div class="brand-en">CAMPUS MYSTERY ARCHIVE</div>' +
          '<div class="rule"></div>' +
          '<p class="tagline">三处现场，七处点位，十二个事件节点。\n线索会随你的选择出现，或永远消失。</p>' +
        '</div>' +
        '<div class="actions">' +
          '<button class="btn btn-primary" data-action="new-game">开始新游戏</button>' +
          '<button class="btn btn-ghost' + (hasSave ? '' : ' is-disabled') + '" data-action="continue"' +
            (hasSave ? '' : ' disabled') + '>' +
            (hasSave ? '继续调查' : '继续调查（暂无存档）') +
          '</button>' +
          '<button class="btn btn-text" data-action="intro">游戏简介</button>' +
        '</div>' +
        '<div class="footnote">纯离线运行 · 无需后端 · ' +
          (canSave ? '进度自动存档' : '当前环境禁用了本地存储，进度无法保存') + '</div>' +
      '</div>';
  }

  function startNewGame() {
    App.state.reset();
    MA.SaveManager.clear();
    App.go('scene');
  }

  function continueGame() {
    var loaded = MA.SaveManager.load();
    if (loaded === null) {
      toast('没有可读取的存档');
      App.render();
      return;
    }
    App.state = loaded;
    App.go(App.state.isFinished ? 'ending' : 'scene');
  }

  function showIntro() {
    var items = '';
    for (var i = 0; i < MA.INTRO_LINES.length; i++) {
      items += '<div class="intro-item"><i>' + (i + 1) + '</i><span>' + esc(MA.INTRO_LINES[i]) + '</span></div>';
    }
    openLayer(
      '<div class="panel-head">' +
        '<span class="panel-kicker">游戏简介</span>' +
        '<span class="panel-kicker-sub" data-action="close-layer" style="cursor:pointer">关闭</span>' +
      '</div>' +
      '<h2 class="panel-title">一段录音消失之后</h2>' +
      '<div class="intro-list">' + items + '</div>' +
      '<button class="btn btn-primary" style="margin-top:20px;height:46px;font-size:14px" data-action="close-layer">知道了</button>',
      true
    );
  }

  /* ==================== 场景探索 ==================== */

  function renderScene() {
    var state = App.state;
    var scene = MA.findScene(state.currentScene);
    if (scene === undefined) {
      scene = MA.SCENES[0];
    }

    var tabs = '';
    for (var i = 0; i < MA.SCENES.length; i++) {
      var s = MA.SCENES[i];
      var doneCount = MA.EventService.completedPointCountOfScene(state, s);
      tabs +=
        '<button class="' + (s.id === state.currentScene ? 'active' : '') + '" data-action="scene-tab" data-id="' + s.id + '">' +
          '<span class="tab-name">' + esc(s.name) + '</span>' +
          '<span class="tab-progress">' + doneCount + '/' + s.points.length + '</span>' +
        '</button>';
    }

    var points = '';
    for (var j = 0; j < scene.points.length; j++) {
      var p = scene.points[j];
      var next = MA.EventService.nextEventOf(state, p);
      var done = next === undefined;
      var status = '待调查';
      if (done) {
        status = '已调查';
      } else if (state.triggeredEvents.has(p.eventIds[0])) {
        status = '可继续调查';
      }
      points +=
        '<button class="point' + (done ? ' done' : '') + '" data-action="point" data-id="' + p.id + '"' +
          (done ? ' disabled' : '') + '>' +
          '<span class="body">' +
            '<span class="row1"><span class="name">' + esc(p.name) + '</span><span class="status">' + status + '</span></span>' +
            '<span class="brief">' + esc(p.brief) + '</span>' +
          '</span>' +
          '<span class="mark">' + (done ? '✓' : '›') + '</span>' +
        '</button>';
    }

    view.innerHTML =
      '<div class="screen wide">' +
        '<div class="topbar">' +
          '<button class="back" data-action="home" aria-label="返回首页">‹</button>' +
          '<div class="titles">' +
            '<div class="t1"><em style="color:var(--accent);font-style:normal">' + esc(MA.stageName(state.stage)) + '</em></div>' +
            '<div class="t2">线索 ' + state.collectedClues.size + ' / ' + MA.CONST.TOTAL_CLUES +
              ' · 点位 ' + MA.EventService.completedPointCount(state) + ' / ' + MA.totalPointCount() + '</div>' +
          '</div>' +
          '<button class="chip-btn" data-action="clues">线索板</button>' +
        '</div>' +
        '<div class="scroll"><div class="pad">' +
          '<div class="tabs">' + tabs + '</div>' +
          '<div class="scene-card">' +
            '<div class="scene-sub">' + esc(scene.subtitle) + '</div>' +
            '<p class="scene-desc">' + esc(scene.description) + '</p>' +
          '</div>' +
          '<div class="section-title">调查点位</div>' +
          '<div class="points">' + points + '</div>' +
          '<div class="bottom-actions">' +
            '<button class="btn btn-ghost" data-action="clues">线索板</button>' +
            '<button class="btn btn-primary" data-action="reason">进入推理</button>' +
          '</div>' +
          '<div style="height:28px"></div>' +
        '</div></div>' +
      '</div>';

    // 开场剧情：阶段仍在序幕时自动播放委托事件
    if (state.stage === 0 && !state.triggeredEvents.has('e01')) {
      setTimeout(function () {
        openDialog('e01');
      }, 420);
    }
  }

  function switchScene(id) {
    if (id === App.state.currentScene || App.switching) {
      return;
    }
    App.switching = true;
    view.style.transition = 'opacity 110ms ease-in';
    view.style.opacity = '0';
    setTimeout(function () {
      MA.EventService.moveToScene(App.state, id);
      MA.SaveManager.save(App.state);
      renderScene();
      view.style.transition = 'opacity 240ms cubic-bezier(0.22,0.61,0.36,1)';
      view.style.opacity = '1';
      setTimeout(function () {
        App.switching = false;
      }, 250);
    }, 120);
  }

  function tapPoint(pointId) {
    var point = MA.findPoint(pointId);
    if (point === undefined) {
      return;
    }
    var next = MA.EventService.nextEventOf(App.state, point);
    if (next === undefined) {
      toast('这里已经调查完了');
      return;
    }
    openDialog(next);
  }

  /* ==================== 对话弹窗 ==================== */

  function openLayer(innerHtml, dismissible) {
    var node = document.createElement('div');
    node.className = 'overlay';
    node.innerHTML = '<div class="panel" role="dialog" aria-modal="true">' + innerHtml + '</div>';
    if (dismissible !== false) {
      node.addEventListener('click', function (e) {
        if (e.target === node) {
          closeOverlay(node);
        }
      });
    }
    overlayRoot.appendChild(node);
    return node;
  }

  function openDialog(eventId) {
    var info = MA.findEvent(eventId);
    if (info === undefined) {
      return;
    }
    var queue = MA.EventService.buildDialogues(App.state, info);
    if (queue.length === 0) {
      queue = [{ speaker: MA.CONST.NARRATOR, text: '……' }];
    }

    App.dialog = {
      info: info,
      queue: queue,
      index: 0,
      answered: false,
      typing: null,
      node: null,
      phase: 'lines'   // lines | options
    };

    var node = openLayer(
      '<div class="panel-head">' +
        '<span class="panel-kicker">' + esc(info.title) + '</span>' +
        '<span class="panel-kicker-sub" data-role="phase">对话</span>' +
      '</div>' +
      '<div data-role="content"></div>' +
      '<div class="dialog-hint" data-role="hint"></div>',
      false
    );

    App.dialog.node = node;

    // 点击遮罩或面板空白处推进
    node.addEventListener('click', function (e) {
      if (e.target === node) {
        App.dialogAdvance();
      }
    });
    node.querySelector('.panel').addEventListener('click', function (e) {
      if (e.target.closest('[data-action]')) {
        return;
      }
      App.dialogAdvance();
    });

    showLine(0);
  }

  function showLine(index) {
    var d = App.dialog;
    if (d === null) {
      return;
    }
    d.index = index;
    var line = d.queue[index];
    var content = d.node.querySelector('[data-role="content"]');
    var hint = d.node.querySelector('[data-role="hint"]');
    var narration = isNarration(line.speaker);

    content.innerHTML = narration
      ? '<div class="dialog-narr" data-role="text"></div>'
      : '<div class="dialog-speaker">' + esc(line.speaker) + '</div><div class="dialog-text" data-role="text"></div>';

    hint.innerHTML = '';

    var textNode = content.querySelector('[data-role="text"]');
    d.typing = typeInto(textNode, line.text, function () {
      var isLast = index === d.queue.length - 1;
      hint.innerHTML = '<span>' + (isLast ? '轻触继续' : '轻触继续') + '</span><span class="arrow">›</span>';
    });
  }

  App.dialogAdvance = function () {
    var d = App.dialog;
    if (d === null || d.phase === 'options') {
      return;
    }
    if (d.typing && !d.typing.isDone()) {
      d.typing.skip();
      return;
    }
    if (d.index < d.queue.length - 1) {
      showLine(d.index + 1);
      return;
    }
    afterLines();
  };

  /** 对白播完：有选项先展示选项，否则直接结算 */
  function afterLines() {
    var d = App.dialog;
    if (d === null) {
      return;
    }
    if (!d.answered) {
      var rules = MA.EventService.visibleOptions(App.state, d.info);
      if (rules.length > 0) {
        renderOptions(rules);
        return;
      }
    }
    completeEvent();
  }

  function renderOptions(rules) {
    var d = App.dialog;
    d.phase = 'options';

    // 选项出现后收起对白区的保底高度，避免中间留下大段空白
    var bodyText = d.node.querySelector('[data-role="text"]');
    if (bodyText) {
      bodyText.style.minHeight = '0';
    }

    var html = '';
    for (var i = 0; i < rules.length; i++) {
      var rule = rules[i];
      var usable = MA.EventService.optionUsable(App.state, rule);
      var tip = rule.lockedTip === undefined ? '条件不足，暂不可选' : rule.lockedTip;
      html +=
        '<button class="option" data-action="choose" data-id="' + esc(rule.id) + '"' +
          (usable ? '' : ' data-locked="1" aria-disabled="true"') + '>' +
          esc(rule.text) +
          (usable ? '' : '<span class="tip">' + esc(tip) + '</span>') +
        '</button>';
    }

    var content = d.node.querySelector('[data-role="content"]');
    var hint = d.node.querySelector('[data-role="hint"]');
    hint.innerHTML = '';

    var wrap = document.createElement('div');
    wrap.className = 'options';
    wrap.innerHTML = html;
    content.parentNode.insertBefore(wrap, hint);

    d.node.querySelector('[data-role="phase"]').textContent = '做出选择';
  }

  function chooseOption(optionId) {
    var d = App.dialog;
    if (d === null) {
      return;
    }
    var rules = d.info.options;
    if (rules === undefined) {
      return;
    }
    var rule = null;
    for (var i = 0; i < rules.length; i++) {
      if (rules[i].id === optionId) {
        rule = rules[i];
      }
    }
    if (rule === null) {
      return;
    }
    if (!MA.EventService.optionUsable(App.state, rule)) {
      toast(rule.lockedTip === undefined ? '条件不足，暂不可选' : rule.lockedTip);
      return;
    }

    MA.EventService.recordChoice(App.state, d.info.id, rule.id);
    MA.SaveManager.save(App.state);
    d.answered = true;
    d.phase = 'lines';

    // 移除选项区，把 NPC 回应作为附加旁白继续播放
    var wrap = d.node.querySelector('.options');
    if (wrap && wrap.parentNode) {
      wrap.parentNode.removeChild(wrap);
    }
    d.node.querySelector('[data-role="phase"]').textContent = '对话';

    d.queue.push({ speaker: MA.CONST.NARRATOR, text: rule.reply });
    showLine(d.queue.length - 1);
  }

  /** 事件结算：线索发放、阶段推进、自动存档 */
  function completeEvent() {
    var d = App.dialog;
    if (d === null) {
      return;
    }
    var info = d.info;
    var result = MA.EventService.finishEvent(App.state, info);
    MA.EventService.moveToScene(App.state, App.state.currentScene);
    MA.SaveManager.save(App.state);

    var node = d.node;
    App.dialog = null;
    closeOverlay(node);
    renderScene();

    if (result.grantedClueIds.length > 0) {
      var picked = [];
      for (var i = 0; i < result.grantedClueIds.length; i++) {
        var clue = MA.findClue(result.grantedClueIds[i]);
        if (clue !== undefined) {
          picked.push(clue);
        }
      }
      setTimeout(function () {
        showPickup(picked);
      }, 200);
    } else if (result.missedHints.length > 0) {
      toast(result.missedHints[0]);
    }
  }

  function showPickup(clues) {
    var items = '';
    for (var i = 0; i < clues.length; i++) {
      items +=
        '<div class="pickup-item">' +
          '<div class="pickup-title">' +
            '<span class="pickup-letter">' + esc(MA.clueLabel(clues[i].id)) + '</span>' +
            '<span class="pickup-name">' + esc(clues[i].name) + '</span>' +
          '</div>' +
          '<p class="pickup-desc">' + esc(clues[i].description) + '</p>' +
        '</div>';
    }
    openLayer(
      '<div class="panel-head">' +
        '<span class="panel-kicker">线索入档</span>' +
        '<span class="panel-kicker-sub" data-action="close-layer" style="cursor:pointer">关闭</span>' +
      '</div>' +
      '<h2 class="panel-title">找到 ' + clues.length + ' 条新线索</h2>' +
      '<div class="pickup-list">' + items + '</div>' +
      '<button class="btn btn-primary" style="margin-top:18px;height:46px;font-size:14px" data-action="close-layer">收下线索</button>',
      true
    );
  }

  /* ==================== 线索板 ==================== */

  function renderClues() {
    var state = App.state;
    var collected = 0;
    var keyCount = 0;
    var cards = '';

    for (var i = 0; i < MA.CLUES.length; i++) {
      var clue = MA.CLUES[i];
      var got = state.collectedClues.has(clue.id);
      if (got) {
        collected++;
        if (clue.isKey) {
          keyCount++;
        }
      }
      var expanded = got && App.expandedClue === clue.id;
      cards +=
        '<button class="clue' + (got ? '' : ' locked') + '" data-action="clue-toggle" data-id="' + clue.id + '"' +
          (got ? '' : ' disabled') + '>' +
          '<span class="clue-head">' +
            '<span class="clue-badge">' + esc(MA.clueLabel(clue.id)) + '</span>' +
            '<span class="clue-main">' +
              '<span class="clue-title-row">' +
                '<span class="clue-name">' + (got ? esc(clue.name) : '未解锁线索') + '</span>' +
                (clue.isKey ? '<span class="badge-key">关键</span>' : '') +
              '</span>' +
              '<span class="clue-meta">' + esc(MA.sceneName(clue.scene)) + ' · ' +
                (got ? esc(clue.source) : '尚未获得') + '</span>' +
            '</span>' +
            '<span class="clue-toggle">' + (got ? (expanded ? '收起' : '详情') : '锁定') + '</span>' +
          '</span>' +
          (expanded ? '<span class="clue-body">' + esc(clue.description) + '</span>' : '') +
        '</button>';
    }

    view.innerHTML =
      '<div class="screen wide">' +
        '<div class="topbar">' +
          '<button class="back" data-action="back" aria-label="返回">‹</button>' +
          '<div class="titles">' +
            '<div class="t1">线索板</div>' +
            '<div class="t2">已收集 ' + collected + ' / ' + MA.CONST.TOTAL_CLUES +
              ' · 关键线索 ' + keyCount + ' / 3</div>' +
          '</div>' +
        '</div>' +
        '<div class="scroll"><div class="pad" style="padding-bottom:24px">' +
          '<div style="height:1px;background:var(--line-soft);margin:8px 0 18px"></div>' +
          '<div class="clue-grid">' + cards + '</div>' +
          '<p style="font-size:11px;line-height:19px;color:var(--text-dim);margin:8px 0 0">' +
            '线索只会在对应的现场出现；条件不足时，有些线索不会留下痕迹。</p>' +
        '</div></div>' +
      '</div>';
  }

  function toggleClue(id) {
    if (!App.state.collectedClues.has(id)) {
      return;
    }
    App.expandedClue = App.expandedClue === id ? null : id;
    renderClues();
  }

  /* ==================== 推理页 ==================== */

  function renderReason() {
    var state = App.state;
    MA.EventService.enterReasoning(state);
    MA.SaveManager.save(state);

    var checks = MA.JudgeService.keyClueChecks(state);
    var rows = '';
    for (var i = 0; i < checks.length; i++) {
      var c = checks[i];
      var hint = c.collected ? '已核对' : ('到「' + MA.clueHint(c.clueId) + '」找找看');
      rows +=
        '<div class="check-row' + (c.collected ? '' : ' miss') + '">' +
          '<span class="check-mark">' + (c.collected ? '✓' : '✕') + '</span>' +
          '<span class="check-body">' +
            '<span class="check-name">' + esc(c.label) + ' · ' + esc(c.name) + '</span>' +
            '<span class="check-hint">' + esc(hint) + '</span>' +
          '</span>' +
        '</div>';
    }

    var others = '';
    var otherCount = 0;
    for (var j = 0; j < MA.CLUES.length; j++) {
      if (!MA.CLUES[j].isKey && state.collectedClues.has(MA.CLUES[j].id)) {
        others += '<span class="tag">' + esc(MA.CLUES[j].name) + '</span>';
        otherCount++;
      }
    }
    var otherBlock = otherCount === 0
      ? '<p style="font-size:12px;color:var(--text-dim);margin:0 0 10px">暂时没有额外的旁证。</p>'
      : '<div class="tag-wrap">' + others + '</div>';

    var verdict = MA.JudgeService.verdictText(state);
    var unlocked = MA.JudgeService.canUnlockTruth(state);

    var event = MA.findEvent('e11');
    var optionsHtml = '';
    var selected = App.selectedChoice || '';
    for (var k = 0; k < event.options.length; k++) {
      var rule = event.options[k];
      var usable = MA.EventService.optionUsable(state, rule);
      var isSel = rule.id === selected;
      var tip = rule.lockedTip === undefined ? '条件不足，暂不可选' : rule.lockedTip;
      optionsHtml +=
        '<button class="choice' + (isSel ? ' selected' : '') + '" data-action="select-choice" data-id="' + esc(rule.id) + '"' +
          (usable ? '' : ' data-locked="1" aria-disabled="true"') + '>' +
          '<span class="radio">' + (isSel ? '●' : '○') + '</span>' +
          '<span class="label">' + esc(rule.text) +
            (usable ? '' : '<span class="lock-tip">' + esc(tip) + '</span>') +
          '</span>' +
        '</button>';
    }

    var canSubmit = selected.length > 0;

    view.innerHTML =
      '<div class="screen">' +
        '<div class="topbar">' +
          '<button class="back" data-action="back" aria-label="返回">‹</button>' +
          '<div class="titles">' +
            '<div class="t1">推理归纳</div>' +
            '<div class="t2">核对线索，给出结论</div>' +
          '</div>' +
        '</div>' +
        '<div class="scroll"><div class="pad" style="padding-bottom:24px">' +
          '<p class="reason-intro">' + esc(MA.REASON_INTRO) + '</p>' +
          '<div class="section-title">关键线索核对</div>' + rows +
          '<div class="section-title">其他线索</div>' + otherBlock +
          '<div class="section-title">校验结论</div>' +
          '<div class="verdict' + (unlocked ? ' unlocked' : '') + '">' + esc(verdict) + '</div>' +
          '<div class="section-title">最终抉择</div>' + optionsHtml +
          '<button class="btn btn-primary' + (canSubmit ? '' : ' is-disabled') + '" data-action="submit-reason"' +
            ' style="margin-top:12px">提交推理</button>' +
          '<p class="submit-hint">提示：结论一旦提交即归档，但你可以重新开局，走另一条路线。</p>' +
        '</div></div>' +
      '</div>';
  }

  function selectChoice(id) {
    var event = MA.findEvent('e11');
    var rule = null;
    for (var i = 0; i < event.options.length; i++) {
      if (event.options[i].id === id) {
        rule = event.options[i];
      }
    }
    if (rule === null) {
      return;
    }
    if (!MA.EventService.optionUsable(App.state, rule)) {
      toast(rule.lockedTip === undefined ? '条件不足，暂不可选' : rule.lockedTip);
      return;
    }
    App.selectedChoice = id;
    renderReason();
  }

  function submitReason() {
    if (!App.selectedChoice) {
      toast('请先做出最终判断');
      return;
    }
    MA.EventService.submitFinalChoice(App.state, App.selectedChoice);
    MA.SaveManager.save(App.state);
    App.selectedChoice = '';
    App.go('ending');
  }

  /* ==================== 结局页 ==================== */

  function renderEnding() {
    var state = App.state;
    var ending = state.lastEnding;
    var text = MA.endingText(ending);
    var isTruth = ending === 'truth';

    var paras = '';
    for (var i = 0; i < text.paragraphs.length; i++) {
      paras += '<p class="para" style="animation-delay:' + (0.08 * i + 0.1) + 's">' +
        esc(text.paragraphs[i]) + '</p>';
    }

    var keyGot = 0;
    for (var j = 0; j < MA.KEY_CLUES.length; j++) {
      if (state.collectedClues.has(MA.KEY_CLUES[j])) {
        keyGot++;
      }
    }

    view.innerHTML =
      '<div class="screen ending' + (isTruth ? ' truth' : '') + '">' +
        '<div class="scroll" style="width:100%"><div class="ending-body">' +
          '<div class="kicker">档案归档</div>' +
          '<div class="type-badge">' + esc(MA.endingName(ending)) + '</div>' +
          '<h1 class="title">' + esc(text.title) + '</h1>' +
          '<div class="subtitle">' + esc(text.subtitle) + '</div>' +
          '<div style="display:flex;justify-content:center"><div class="rule"></div></div>' +
          paras +
          '<div class="stats">' +
            '<div class="stat"><b>' + state.collectedClues.size + ' / ' + MA.CONST.TOTAL_CLUES + '</b><span>线索</span></div>' +
            '<div class="stat"><b>' + keyGot + ' / 3</b><span>关键线索</span></div>' +
            '<div class="stat"><b>' + MA.EventService.completedPointCount(state) + ' / ' + MA.totalPointCount() + '</b><span>调查点位</span></div>' +
          '</div>' +
          '<div class="actions">' +
            '<button class="btn btn-primary" data-action="restart">重新开局</button>' +
            '<button class="btn btn-ghost" data-action="home">返回首页</button>' +
          '</div>' +
          '<div style="height:32px"></div>' +
        '</div></div>' +
      '</div>';
  }

  /* ==================== 事件委托 ==================== */

  document.addEventListener('click', function (e) {
    var target = e.target.closest('[data-action]');
    if (target === null) {
      return;
    }
    var action = target.getAttribute('data-action');
    var id = target.getAttribute('data-id');

    if (action === 'close-layer') {
      closeOverlay(target.closest('.overlay'));
      return;
    }
    if (action === 'new-game') {
      startNewGame();
      return;
    }
    if (action === 'continue') {
      continueGame();
      return;
    }
    if (action === 'intro') {
      showIntro();
      return;
    }
    if (action === 'scene-tab') {
      switchScene(id);
      return;
    }
    if (action === 'point') {
      tapPoint(id);
      return;
    }
    if (action === 'clues') {
      App.go('clues');
      return;
    }
    if (action === 'reason') {
      App.go('reason');
      return;
    }
    if (action === 'home') {
      App.go('home');
      return;
    }
    if (action === 'back') {
      if (history.length > 1) {
        history.back();
      } else {
        App.go('scene');
      }
      return;
    }
    if (action === 'clue-toggle') {
      toggleClue(id);
      return;
    }
    if (action === 'select-choice') {
      selectChoice(id);
      return;
    }
    if (action === 'submit-reason') {
      submitReason();
      return;
    }
    if (action === 'choose') {
      chooseOption(id);
      return;
    }
    if (action === 'restart') {
      App.state.reset();
      MA.SaveManager.clear();
      App.selectedChoice = '';
      App.go('scene');
      return;
    }
  });

  // 空格 / 回车推进对话（键盘玩家）
  document.addEventListener('keydown', function (e) {
    if (App.dialog === null) {
      return;
    }
    if (e.key === ' ' || e.key === 'Enter') {
      e.preventDefault();
      App.dialogAdvance();
    }
  });

  /* ==================== 启动 ==================== */

  App.boot = function () {
    App.state = MA.SaveManager.load() || new MA.GameState();
    App.expandedClue = null;
    App.selectedChoice = '';
    window.addEventListener('hashchange', App.render);
    App.render();
  };

  MA.App = App;
  MA.toast = toast;

})(window);
