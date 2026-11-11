/**
 * 静态剧情配置层（网页版）
 * 与 ArkTS 版 model/StoryConfig.ets 逐字对应：场景、线索、事件、结局文案。
 * 修改剧情只改这里，业务逻辑无需变动。
 */
(function (global) {
  'use strict';

  var MA = global.MA = global.MA || {};

  /* ---------------- 枚举与常量 ---------------- */

  var NARRATOR = '旁白';

  /** 选项 ID */
  MA.OPT = {
    LOCKER_PROBE: 'opt_probe',
    LOCKER_CONFRONT: 'opt_confront',
    STEP_DETAIL: 'opt_detail',
    STEP_ALONE: 'opt_alone',
    FINAL_HUMAN: 'opt_human',
    FINAL_ACCIDENT: 'opt_accident'
  };

  MA.CONST = {
    APP_VERSION: 'V1.1',
    APP_SUBTITLE: '校园线索推理与多结局探索',
    TOTAL_CLUES: 6,
    STORE_NAME: 'mystery_archive_store',
    SAVE_KEY: 'game_save_v1',
    NARRATOR: NARRATOR
  };

  /** 真相结局所需的三条关键线索 */
  MA.KEY_CLUES = ['c01', 'c02', 'c06'];

  /** 剧情阶段 */
  MA.STAGE = { INIT: 0, EXPLORE: 1, REASONING: 2, ENDING: 3 };

  /* ---------------- 首页与推理页文案 ---------------- */

  MA.INTRO_LINES = [
    '校园广播站的录音设备在一夜之间损坏，一段本该在校运会开幕式播放的录音消失了。',
    '你是被委托的调查者。三处现场、七个点位、十二个事件节点，线索会随你的选择出现或永远消失。',
    '部分对话只有在你手里握着特定线索时才会出现；有的线索，需要你先弄明白别人在隐瞒什么，才愿意被找到。',
    '最终，你需要在推理页给出判断：这是一场人为破坏，还是一次设备意外。'
  ];

  MA.REASON_INTRO = '你把所有线索摊在桌面上，按时间顺序重新排列。窗台上的碎片、登记单上的笔迹、柜台上那行潦草的签名——它们之间还差一道能把彼此连起来的缝隙。';

  /* ---------------- 场景与点位（3 场景 / 7 点位） ---------------- */

  MA.SCENES = [
    {
      id: 'hall',
      name: '教学楼走廊',
      subtitle: '案发地 · 三层东侧',
      description: '广播站的门虚掩着，锁舌上有新鲜的划痕。走廊尽头的窗子没关严，风把灰尘吹成一道斜线，正好落在窗台上。',
      points: [
        { id: 'p_hall_door', name: '广播站门口', brief: '门虚掩着，里面一片漆黑', eventIds: ['e02'] },
        { id: 'p_hall_window', name: '窗台', brief: '窗没关严，灰上有压痕', eventIds: ['e03'] },
        { id: 'p_hall_locker', name: '储物柜', brief: '最下面一格没上锁', eventIds: ['e04'] }
      ]
    },
    {
      id: 'library',
      name: '图书馆',
      subtitle: '二层 · 借阅与自习区',
      description: '午后的图书馆安静得能听见翻页声。管理员柜台后的登记本摊开着，一摞旧期刊把借阅单压在最下面。',
      points: [
        { id: 'p_lib_table', name: '阅览桌', brief: '摊开的书与一摞旧期刊', eventIds: ['e05'] },
        { id: 'p_lib_counter', name: '管理员柜台', brief: '登记本与借阅单都在这儿', eventIds: ['e06', 'e07'] }
      ]
    },
    {
      id: 'playground',
      name: '操场看台',
      subtitle: '操场西侧 · 看台与器材区',
      description: '看台上零零散散坐着几个人。台阶下的杂物箱没锁，铁皮被太阳晒得发烫，掀开时会扬起一层白灰。',
      points: [
        { id: 'p_play_step', name: '看台台阶', brief: '最高几排坐着体育生', eventIds: ['e08'] },
        { id: 'p_play_box', name: '杂物箱', brief: '没锁的铁皮箱，落满灰', eventIds: ['e09'] }
      ]
    }
  ];

  /* ---------------- 线索（6 条） ---------------- */

  MA.CLUES = [
    {
      id: 'c01',
      name: '窗台上的橡胶碎片',
      description: '半枚被压扁的橡胶碎片，纹路与广播站设备底座防滑垫完全一致。撕裂的边缘还是新的，说明它是最近才被扯下来的。',
      scene: 'hall',
      source: '窗台调查',
      isKey: true
    },
    {
      id: 'c02',
      name: '图书馆借阅登记单',
      description: '一张夹在书里的借阅登记单。末尾两行是同一人的笔迹：《音频剪辑入门》与《录音设备维护手册》，借阅人一栏写着「陈默」，日期是案发前一天。',
      scene: 'library',
      source: '阅览桌调查',
      isKey: true
    },
    {
      id: 'c03',
      name: '管理员值班记录',
      description: '值班记录显示：案发当晚 20:40，有人持广播站备用钥匙登记进入三层。签名潦草，但能认出「陈」字，备注栏写着「未归还」。',
      scene: 'library',
      source: '柜台调查',
      isKey: false
    },
    {
      id: 'c04',
      name: '看台遗留耳机',
      description: '一副左耳断线的旧耳机，线上缠着一小段黑色胶带。你见过有人戴它——总在广播站门口徘徊的那个男生。',
      scene: 'playground',
      source: '杂物箱调查',
      isKey: false
    },
    {
      id: 'c05',
      name: '涂改过的便签纸',
      description: '便签纸被反复涂改，残留的字迹透过背面仍能看清：「东西放回原处，别让顾知道。」',
      scene: 'playground',
      source: '杂物箱调查',
      isKey: false
    },
    {
      id: 'c06',
      name: '广播站备用钥匙',
      description: '一把贴着「广播站 备用」标签的钥匙，齿口有新的磨损。备用钥匙只有广播站内部三人有权取用。',
      scene: 'playground',
      source: '杂物箱调查',
      isKey: true
    }
  ];

  /* ---------------- 事件节点（12 个） ---------------- */

  MA.EVENTS = [
    {
      id: 'e01',
      title: '委托',
      dialogues: [
        { speaker: '林晓', text: '你终于来了。广播站的录音设备昨晚被人动了手脚，一段很重要的录音不见了。' },
        { speaker: '林晓', text: '校运会开幕式要用那段录音当开场素材。现在设备坏了，录音也没了，学生会明天就要交差。' },
        { speaker: '你', text: '有怀疑的人吗？' },
        { speaker: '林晓', text: '广播站一共三个人有钥匙，可他们都说昨晚没去过。保卫处说没有证据，他们没法查。' },
        { speaker: NARRATOR, text: '（她说话时一直捏着袖口。这不是她第一次为别人的事着急。）' },
        { speaker: '林晓', text: '所以想请你帮忙。你比谁都清楚，那些没人愿意说出口的细节藏在哪儿。' },
        { speaker: NARRATOR, text: '（我在心里记下三个名字：站长、技术员陈默，还有那个总在门口徘徊的男生。现在先去现场。）' }
      ]
    },
    {
      id: 'e02',
      title: '门口的人',
      pointId: 'p_hall_door',
      dialogues: [
        { speaker: NARRATOR, text: '门虚掩着，门内一片漆黑。你推开一条缝，听见里面有轻微的响动。' },
        { speaker: '陈默', text: '……谁？' },
        { speaker: NARRATOR, text: '一个男生从调音台后面站起来，手里还攥着一小卷胶带。他是广播站的技术员，陈默。' },
        { speaker: '陈默', text: '门我没锁，是因为锁坏了。设备……设备不是我弄坏的。' },
        { speaker: '你', text: '你昨晚在这里？' },
        { speaker: '陈默', text: '我在操场。有人能证明。' },
        { speaker: NARRATOR, text: '他说这句话的时候，视线越过你的肩膀，落在走廊尽头那扇没关严的窗子上。' }
      ]
    },
    {
      id: 'e03',
      title: '没关严的窗',
      pointId: 'p_hall_window',
      dialogues: [
        { speaker: NARRATOR, text: '窗台上积着一层薄灰，灰面上有一道被压过的痕迹，宽度和一个人的手掌差不多。' },
        { speaker: NARRATOR, text: '窗框的缝隙里嵌着一块碎片——半枚压扁的橡胶垫片，边缘还带着没来得及发硬的毛刺。' },
        { speaker: '你', text: '（设备底座的防滑垫是橡胶的。要把它扯下来，得先掀翻整台机器。）' }
      ],
      grants: [
        { clue: 'c01', successText: '获得线索：窗台上的橡胶碎片' }
      ]
    },
    {
      id: 'e04',
      title: '没上锁的柜子',
      pointId: 'p_hall_locker',
      dialogues: [
        { speaker: NARRATOR, text: '一排储物柜贴着墙壁。最下面那格没上锁，柜门缝里露出一角黑色胶带。' },
        { speaker: '陈默', text: '那是我的柜子。' },
        { speaker: NARRATOR, text: '他不知什么时候跟了过来，站在你身后两步远的地方，双手插在口袋里。' },
        { speaker: '陈默', text: '你想问什么，直接问吧。' }
      ],
      options: [
        {
          id: 'opt_probe',
          text: '先不急着问，和他聊聊广播站的事',
          reply: '你们靠在储物柜边聊了十几分钟。他说设备老了，调音台经常跳闸；说案发那晚他确实不在；说到最后，他的手一直插在口袋里没拿出来。临走时他忽然说：有些东西，不是我想藏。'
        },
        {
          id: 'opt_confront',
          text: '直接问他：门锁坏了为什么不报修',
          reply: '他的脸色变了一下：报修单我交过，上面没批。说完他就把柜门关上了，动作比刚才快，胶带的一角被夹在门缝里。'
        }
      ]
    },
    {
      id: 'e05',
      title: '夹在书里的登记单',
      pointId: 'p_lib_table',
      dialogues: [
        { speaker: NARRATOR, text: '阅览桌上摊着几本书，其中一本被翻得很旧：《音频剪辑入门》。' },
        { speaker: NARRATOR, text: '书页之间夹着一张借阅登记单。末尾两行是同一人的笔迹：《音频剪辑入门》和《录音设备维护手册》。' },
        { speaker: NARRATOR, text: '借阅人一栏写着「陈默」。登记日期，是案发前一天。' }
      ],
      grants: [
        { clue: 'c02', successText: '获得线索：图书馆借阅登记单' }
      ]
    },
    {
      id: 'e06',
      title: '管理员的柜台',
      pointId: 'p_lib_counter',
      dialogues: [
        { speaker: '王老师', text: '同学，这里不能吃东西……哦，是你。查什么呢？' },
        { speaker: '你', text: '想问问，最近有没有人来借录音、剪辑方面的书。' },
        {
          speaker: '王老师',
          text: '你说那个孩子啊。他借的两本书到现在都没还，前天闭馆前还跑来问我广播站怎么走。',
          requireClues: ['c02']
        },
        {
          speaker: '王老师',
          text: '我问他为什么不问自己学校的人，他说——不想让人知道他在查什么。',
          requireClues: ['c02']
        },
        { speaker: NARRATOR, text: '（如果登记单上的名字和柜台后的说法对得上，那这条时间线就立住了一半。）' }
      ]
    },
    {
      id: 'e07',
      title: '值班记录',
      pointId: 'p_lib_counter',
      dialogues: [
        { speaker: NARRATOR, text: '柜台上摊开的登记本记录着每一次门禁登记。你翻到案发那天。' },
        { speaker: NARRATOR, text: '20:40，广播站备用钥匙，登记人签名潦草，只能认出一个「陈」字。' },
        { speaker: NARRATOR, text: '值班的管理员在备注栏写了一行小字：未归还。' }
      ],
      grants: [
        { clue: 'c03', successText: '获得线索：管理员值班记录' }
      ]
    },
    {
      id: 'e08',
      title: '看台上的证词',
      pointId: 'p_play_step',
      dialogues: [
        { speaker: NARRATOR, text: '看台最高几排坐着几个体育生。其中一个把矿泉水瓶捏得咔咔响。' },
        { speaker: '张野', text: '昨天那事？队里都在说。设备坏了还能修，录音没了就真没了。' },
        { speaker: '你', text: '你昨晚在操场？' },
        { speaker: '张野', text: '训练到八点半。走的时候看见看台下面有人蹲着，黑衣服，低着头，像在藏东西。' }
      ],
      options: [
        {
          id: 'opt_detail',
          text: '请他再想想，还有没有别的细节',
          reply: '他想了半天：那人的鞋底沾着白灰，站起来的时候，右手一直护着口袋。'
        },
        {
          id: 'opt_alone',
          text: '道过谢，自己去台阶下面看看',
          reply: '他耸耸肩继续喝水。你顺着台阶往下走，太阳把影子压得很短，杂物箱就在台阶背面。'
        }
      ]
    },
    {
      id: 'e09',
      title: '杂物箱',
      pointId: 'p_play_box',
      dialogues: [
        { speaker: NARRATOR, text: '杂物箱没锁。铁皮盖子一掀，尘土腾起来，白灰扑了你一裤脚。' },
        { speaker: NARRATOR, text: '最上面是一副旧耳机，左耳断线，线上缠着一小段黑色胶带——你在广播站门口见过它。' },
        { speaker: NARRATOR, text: '耳机下面还压着东西。箱子底下有一道被反复摩擦的痕迹，像是有人在这里翻找过什么。' }
      ],
      grants: [
        { clue: 'c04', successText: '获得线索：看台遗留耳机' },
        {
          clue: 'c05',
          requireChoice: { event: 'e04', optionId: 'opt_probe' },
          successText: '获得线索：涂改过的便签纸',
          failText: '便签纸被揉成一团，字迹糊成一片——你还没弄清他到底在隐瞒什么，它就只是一团废纸。'
        },
        {
          clue: 'c06',
          requireClues: ['c05'],
          successText: '获得线索：广播站备用钥匙',
          failText: '箱子最底下还卡着一点硬物，但你没有依据去把它撬出来。'
        }
      ]
    },
    {
      id: 'e10',
      title: '推理归纳',
      dialogues: [
        { speaker: NARRATOR, text: '你把线索摊开，按时间顺序重排。设备、钥匙、笔迹——还差一道能把它们连起来的缝。' }
      ]
    },
    {
      id: 'e11',
      title: '最终抉择',
      dialogues: [
        { speaker: NARRATOR, text: '学生会要一份结论。你手里的线索，决定了这份结论能写到多深。' }
      ],
      options: [
        {
          id: 'opt_human',
          text: '人为破坏：设备被人拆过，录音被带走',
          requiredClues: ['c01', 'c02', 'c06'],
          lockedTip: '线索不足：缺少关键证据，无法指认人为破坏',
          hideWhenLocked: false,
          reply: '你把碎片、登记单和钥匙摆在一起。这条线索链能咬合，但咬合之后指向的是一个具体的人。'
        },
        {
          id: 'opt_accident',
          text: '设备意外损坏：录音随之损毁',
          hideWhenLocked: false,
          reply: '这也是一种解释。设备确实老旧，调音台本来就三天两头跳闸。'
        }
      ]
    },
    {
      id: 'e12',
      title: '结局判定',
      dialogues: [
        { speaker: NARRATOR, text: '结论落笔的那一刻，档案就归档了。' }
      ]
    }
  ];

  /* ---------------- 结局文案 ---------------- */

  MA.ENDING_TEXTS = [
    {
      type: 'truth',
      title: '被还原的声音',
      subtitle: '真相结局 · 关键线索闭合',
      paragraphs: [
        '你把橡胶碎片、借阅登记单和那把备用钥匙摆到陈默面前。他沉默了很久，久到走廊的灯都暗了一档。',
        '「录音里是顾清和老师谈校运会名额的事。」他终于开口，「他给了我一笔钱，让我把那段抹掉。我以为只要把设备弄坏，谁都不会知道少了什么。」',
        '真相并不响亮。它只是把一句被人拿掉的话，重新放回了原位。三天后，处理结果公布，广播站的锁换成了新的。',
        '陈默把备用钥匙放在桌上，推向你。他没有再说话，也没有再看那扇没关严的窗。'
      ]
    },
    {
      type: 'misunderstand',
      title: '尘封的调音台',
      subtitle: '误会结局 · 线索链断裂',
      paragraphs: [
        '报告的最后一行写着：设备老化，录音文件随之损毁。字迹很规整，看不出任何犹豫。',
        '陈默站在广播站门口，看你把封条贴上。他张了张嘴，最后只说了一句：谢谢你来查。',
        '那盘录音最终谁都没有听见。走廊尽头那扇窗被人关严了，风再也吹不进来，灰面上那道压痕也慢慢被新的灰盖住。',
        '你始终觉得少了点什么。但结论已经归档，没有人会再问第二遍。'
      ]
    }
  ];

  /* ---------------- 查询与展示辅助 ---------------- */

  MA.findScene = function (id) {
    for (var i = 0; i < MA.SCENES.length; i++) {
      if (MA.SCENES[i].id === id) {
        return MA.SCENES[i];
      }
    }
    return undefined;
  };

  MA.findClue = function (id) {
    for (var i = 0; i < MA.CLUES.length; i++) {
      if (MA.CLUES[i].id === id) {
        return MA.CLUES[i];
      }
    }
    return undefined;
  };

  MA.findEvent = function (id) {
    for (var i = 0; i < MA.EVENTS.length; i++) {
      if (MA.EVENTS[i].id === id) {
        return MA.EVENTS[i];
      }
    }
    return undefined;
  };

  MA.clueName = function (id) {
    var info = MA.findClue(id);
    return info === undefined ? '未知线索' : info.name;
  };

  MA.endingText = function (type) {
    for (var i = 0; i < MA.ENDING_TEXTS.length; i++) {
      if (MA.ENDING_TEXTS[i].type === type) {
        return MA.ENDING_TEXTS[i];
      }
    }
    return { type: type, title: '结局缺失', subtitle: '', paragraphs: [] };
  };

  MA.sceneName = function (id) {
    var scene = MA.findScene(id);
    return scene === undefined ? '未知场景' : scene.name;
  };

  MA.stageName = function (stage) {
    if (stage === 0) { return '序幕 · 接受委托'; }
    if (stage === 1) { return '现场调查中'; }
    if (stage === 2) { return '推理归纳中'; }
    if (stage === 3) { return '档案已归档'; }
    return '';
  };

  MA.clueLabel = function (id) {
    var map = { c01: 'A', c02: 'B', c03: 'C', c04: 'D', c05: 'E', c06: 'F' };
    return map[id] === undefined ? '?' : map[id];
  };

  MA.endingName = function (type) {
    return type === 'truth' ? '真相结局' : '误会结局';
  };

  MA.totalPointCount = function () {
    var total = 0;
    for (var i = 0; i < MA.SCENES.length; i++) {
      total += MA.SCENES[i].points.length;
    }
    return total;
  };

  /** 关键线索在哪个点位可以拿到 */
  MA.clueHint = function (clueId) {
    for (var i = 0; i < MA.SCENES.length; i++) {
      var scene = MA.SCENES[i];
      for (var j = 0; j < scene.points.length; j++) {
        var point = scene.points[j];
        for (var k = 0; k < point.eventIds.length; k++) {
          var ev = MA.findEvent(point.eventIds[k]);
          if (ev === undefined || ev.grants === undefined) {
            continue;
          }
          for (var m = 0; m < ev.grants.length; m++) {
            if (ev.grants[m].clue === clueId) {
              return scene.name + ' · ' + point.name;
            }
          }
        }
      }
    }
    return '';
  };

  /** 按 id 找点位（跨场景） */
  MA.findPoint = function (pointId) {
    for (var i = 0; i < MA.SCENES.length; i++) {
      var scene = MA.SCENES[i];
      for (var j = 0; j < scene.points.length; j++) {
        if (scene.points[j].id === pointId) {
          return scene.points[j];
        }
      }
    }
    return undefined;
  };

})(typeof window !== 'undefined' ? window : globalThis);
