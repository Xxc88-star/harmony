import { ClueId, EndingType, EventId, SceneId } from './GameEnums';
import { ClueInfo, DialogueLine, EndingText, EventInfo, OptionRule, PointInfo, SceneInfo } from './ConfigModels';
import { OptionIds } from './GameConstants';
import { SceneArt } from './SceneArt';

/**
 * 静态剧情配置层：场景、线索、事件与结局文案。
 * 修改剧情文案时只改这里，无需改动业务判断代码（说明书第 8 章）。
 */

const NARRATOR: string = '旁白';

/** 首页玩法简介 */
export const INTRO_LINES: string[] = [
  '校园广播站的录音设备在一夜之间损坏，一段本该在校运会开幕式播放的录音消失了。',
  '你是被委托的调查者。三处现场、七个点位、十二个事件节点，线索会随你的选择出现或永远消失。',
  '部分对话只有在你手里握着特定线索时才会出现；有的线索，需要你先弄明白别人在隐瞒什么，才愿意被找到。',
  '最终，你需要在推理页给出判断：这是一场人为破坏，还是一次设备意外。'
];

/** 推理页开场旁白 */
export const REASON_INTRO: string =
  '你把所有线索摊在桌面上，按时间顺序重新排列。窗台上的碎片、登记单上的笔迹、柜台上那行潦草的签名——它们之间还差一道能把彼此连起来的缝隙。';

/** 场景配置（说明书 3.1.2 可探索场景与调查点位） */

/**
 * 场景美术资源（V2.0 画面化）。
 * 背景固定 1080×1920；中景层必须与背景同画布、同坐标系，否则门缝光对不上门。
 */
export const HALL_ART: SceneArt = {
  bg: $r('app.media.scene_hall_bg'),
  mid: $r('app.media.layer_hall'),
  ambient: 'dust',
  focusY: 0.55
};

export const LIB_ART: SceneArt = {
  bg: $r('app.media.scene_lib_bg'),
  mid: $r('app.media.layer_lib'),
  ambient: 'dust',
  focusY: 0.5
};

export const PLAY_ART: SceneArt = {
  bg: $r('app.media.scene_play_bg'),
  mid: $r('app.media.layer_play'),
  ambient: 'dust',
  focusY: 0.5
};

export const SCENES: SceneInfo[] = [
  {
    id: SceneId.HALL,
    name: '教学楼走廊',
    subtitle: '案发地 · 三层东侧',
    description: '广播站的门虚掩着，锁舌上有新鲜的划痕。走廊尽头的窗子没关严，风把灰尘吹成一道斜线，正好落在窗台上。',
    art: HALL_ART,
    points: [
      {
        id: 'p_hall_door',
        name: '广播站门口',
        brief: '门虚掩着，里面一片漆黑',
        eventIds: [EventId.HALL_TALK1],
        hotspot: { x: 9, y: 17, w: 31, h: 52 }
      },
      {
        id: 'p_hall_window',
        name: '窗台',
        brief: '窗没关严，灰上有压痕',
        eventIds: [EventId.HALL_WINDOW],
        hotspot: { x: 65, y: 35, w: 17, h: 22 }
      },
      {
        id: 'p_hall_locker',
        name: '储物柜',
        brief: '最下面一格没上锁',
        eventIds: [EventId.HALL_LOCKER],
        hotspot: { x: 86, y: 30, w: 14, h: 44 }
      }
    ]
  },
  {
    id: SceneId.LIBRARY,
    name: '图书馆',
    subtitle: '二层 · 借阅与自习区',
    description: '午后的图书馆安静得能听见翻页声。管理员柜台后的登记本摊开着，一摞旧期刊把借阅单压在最下面。',
    art: LIB_ART,
    points: [
      {
        id: 'p_lib_table',
        name: '阅览桌',
        brief: '摊开的书与一摞旧期刊',
        eventIds: [EventId.LIB_TABLE],
        hotspot: { x: 0, y: 63, w: 45, h: 24 }
      },
      {
        id: 'p_lib_counter',
        name: '管理员柜台',
        brief: '登记本与借阅单都在这儿',
        eventIds: [EventId.LIB_ADMIN, EventId.LIB_COUNTER],
        hotspot: { x: 55, y: 53, w: 45, h: 27 }
      }
    ]
  },
  {
    id: SceneId.PLAYGROUND,
    name: '操场看台',
    subtitle: '操场西侧 · 看台与器材区',
    description: '看台上零零散散坐着几个人。台阶下的杂物箱没锁，铁皮被太阳晒得发烫，掀开时会扬起一层白灰。',
    art: PLAY_ART,
    points: [
      {
        id: 'p_play_step',
        name: '看台台阶',
        brief: '最高几排坐着体育生',
        eventIds: [EventId.PLAY_STEP],
        hotspot: { x: 8, y: 30, w: 42, h: 30 }
      },
      {
        id: 'p_play_box',
        name: '杂物箱',
        brief: '没锁的铁皮箱，落满灰',
        eventIds: [EventId.PLAY_BOX],
        hotspot: { x: 55, y: 52, w: 42, h: 31 }
      }
    ]
  }
];

/** 线索清单（说明书 3.1.4，共 6 条） */
export const CLUES: ClueInfo[] = [
  {
    id: ClueId.CLUE_A,
    name: '窗台上的橡胶碎片',
    description: '半枚被压扁的橡胶碎片，纹路与广播站设备底座防滑垫完全一致。撕裂的边缘还是新的，说明它是最近才被扯下来的。',
    scene: SceneId.HALL,
    source: '窗台调查',
    isKey: true
  },
  {
    id: ClueId.CLUE_B,
    name: '图书馆借阅登记单',
    description: '一张夹在书里的借阅登记单。末尾两行是同一人的笔迹：《音频剪辑入门》与《录音设备维护手册》，借阅人一栏写着「陈默」，日期是案发前一天。',
    scene: SceneId.LIBRARY,
    source: '阅览桌调查',
    isKey: true
  },
  {
    id: ClueId.CLUE_C,
    name: '管理员值班记录',
    description: '值班记录显示：案发当晚 20:40，有人持广播站备用钥匙登记进入三层。签名潦草，但能认出「陈」字，备注栏写着「未归还」。',
    scene: SceneId.LIBRARY,
    source: '柜台调查',
    isKey: false
  },
  {
    id: ClueId.CLUE_D,
    name: '看台遗留耳机',
    description: '一副左耳断线的旧耳机，线上缠着一小段黑色胶带。你见过有人戴它——总在广播站门口徘徊的那个男生。',
    scene: SceneId.PLAYGROUND,
    source: '杂物箱调查',
    isKey: false
  },
  {
    id: ClueId.CLUE_E,
    name: '涂改过的便签纸',
    description: '便签纸被反复涂改，残留的字迹透过背面仍能看清：「东西放回原处，别让顾知道。」',
    scene: SceneId.PLAYGROUND,
    source: '杂物箱调查',
    isKey: false
  },
  {
    id: ClueId.CLUE_F,
    name: '广播站备用钥匙',
    description: '一把贴着「广播站 备用」标签的钥匙，齿口有新的磨损。备用钥匙只有广播站内部三人有权取用。',
    scene: SceneId.PLAYGROUND,
    source: '杂物箱调查',
    isKey: true
  }
];

/**
 * 事件节点配置（说明书 3.1.3，共 12 个）。
 * REASON_BOARD / FINAL_CHOOSE / ENDING_JUDGE 为流程事件，不绑定调查点位。
 */
export const EVENTS: EventInfo[] = [
  {
    id: EventId.EVENT_START,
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
    id: EventId.HALL_TALK1,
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
    id: EventId.HALL_WINDOW,
    title: '没关严的窗',
    pointId: 'p_hall_window',
    dialogues: [
      { speaker: NARRATOR, text: '窗台上积着一层薄灰，灰面上有一道被压过的痕迹，宽度和一个人的手掌差不多。' },
      { speaker: NARRATOR, text: '窗框的缝隙里嵌着一块碎片——半枚压扁的橡胶垫片，边缘还带着没来得及发硬的毛刺。' },
      { speaker: '你', text: '（设备底座的防滑垫是橡胶的。要把它扯下来，得先掀翻整台机器。）' }
    ],
    grants: [
      {
        clue: ClueId.CLUE_A,
        successText: '获得线索：窗台上的橡胶碎片'
      }
    ]
  },
  {
    id: EventId.HALL_LOCKER,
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
        id: OptionIds.LOCKER_PROBE,
        text: '先不急着问，和他聊聊广播站的事',
        reply: '你们靠在储物柜边聊了十几分钟。他说设备老了，调音台经常跳闸；说案发那晚他确实不在；说到最后，他的手一直插在口袋里没拿出来。临走时他忽然说：有些东西，不是我想藏。'
      },
      {
        id: OptionIds.LOCKER_CONFRONT,
        text: '直接问他：门锁坏了为什么不报修',
        reply: '他的脸色变了一下：报修单我交过，上面没批。说完他就把柜门关上了，动作比刚才快，胶带的一角被夹在门缝里。'
      }
    ]
  },
  {
    id: EventId.LIB_TABLE,
    title: '夹在书里的登记单',
    pointId: 'p_lib_table',
    dialogues: [
      { speaker: NARRATOR, text: '阅览桌上摊着几本书，其中一本被翻得很旧：《音频剪辑入门》。' },
      { speaker: NARRATOR, text: '书页之间夹着一张借阅登记单。末尾两行是同一人的笔迹：《音频剪辑入门》和《录音设备维护手册》。' },
      { speaker: NARRATOR, text: '借阅人一栏写着「陈默」。登记日期，是案发前一天。' }
    ],
    grants: [
      {
        clue: ClueId.CLUE_B,
        successText: '获得线索：图书馆借阅登记单'
      }
    ]
  },
  {
    id: EventId.LIB_ADMIN,
    title: '管理员的柜台',
    pointId: 'p_lib_counter',
    /** 拿到新线索后可以回来再问一次（说明书 6.2） */
    repeatable: true,
    dialogues: [
      { speaker: '王老师', text: '同学，这里不能吃东西……哦，是你。查什么呢？' },
      { speaker: '你', text: '想问问，最近有没有人来借录音、剪辑方面的书。' },
      {
        speaker: '王老师',
        text: '你说那个孩子啊。他借的两本书到现在都没还，前天闭馆前还跑来问我广播站怎么走。',
        requireClues: [ClueId.CLUE_B]
      },
      {
        speaker: '王老师',
        text: '我问他为什么不问自己学校的人，他说——不想让人知道他在查什么。',
        requireClues: [ClueId.CLUE_B]
      },
      { speaker: NARRATOR, text: '（如果登记单上的名字和柜台后的说法对得上，那这条时间线就立住了一半。）' }
    ]
  },
  {
    id: EventId.LIB_COUNTER,
    title: '值班记录',
    pointId: 'p_lib_counter',
    dialogues: [
      { speaker: NARRATOR, text: '柜台上摊开的登记本记录着每一次门禁登记。你翻到案发那天。' },
      { speaker: NARRATOR, text: '20:40，广播站备用钥匙，登记人签名潦草，只能认出一个「陈」字。' },
      { speaker: NARRATOR, text: '值班的管理员在备注栏写了一行小字：未归还。' }
    ],
    grants: [
      {
        clue: ClueId.CLUE_C,
        successText: '获得线索：管理员值班记录'
      }
    ]
  },
  {
    id: EventId.PLAY_STEP,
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
        id: OptionIds.STEP_DETAIL,
        text: '请他再想想，还有没有别的细节',
        reply: '他想了半天：那人的鞋底沾着白灰，站起来的时候，右手一直护着口袋。'
      },
      {
        id: OptionIds.STEP_ALONE,
        text: '道过谢，自己去台阶下面看看',
        reply: '他耸耸肩继续喝水。你顺着台阶往下走，太阳把影子压得很短，杂物箱就在台阶背面。'
      }
    ]
  },
  {
    id: EventId.PLAY_BOX,
    title: '杂物箱',
    pointId: 'p_play_box',
    dialogues: [
      { speaker: NARRATOR, text: '杂物箱没锁。铁皮盖子一掀，尘土腾起来，白灰扑了你一裤脚。' },
      { speaker: NARRATOR, text: '最上面是一副旧耳机，左耳断线，线上缠着一小段黑色胶带——你在广播站门口见过它。' },
      { speaker: NARRATOR, text: '耳机下面还压着东西。箱子底下有一道被反复摩擦的痕迹，像是有人在这里翻找过什么。' },
      {
        speaker: '你',
        text: '（张野说他看见那人站起来时右手一直护着口袋、鞋底沾着白灰——箱子底下这道痕迹，正好是一个蹲着的人反复翻找留下的。）',
        requireChoice: { event: EventId.PLAY_STEP, optionId: OptionIds.STEP_DETAIL }
      }
    ],
    grants: [
      {
        clue: ClueId.CLUE_D,
        successText: '获得线索：看台遗留耳机'
      },
      {
        clue: ClueId.CLUE_E,
        requireChoice: { event: EventId.HALL_LOCKER, optionId: OptionIds.LOCKER_PROBE },
        successText: '获得线索：涂改过的便签纸',
        failText: '便签纸被揉成一团，字迹糊成一片——你还没弄清他到底在隐瞒什么，它就只是一团废纸。'
      },
      {
        clue: ClueId.CLUE_F,
        requireClues: [ClueId.CLUE_E],
        successText: '获得线索：广播站备用钥匙',
        failText: '箱子最底下还卡着一点硬物，但你没有依据去把它撬出来。'
      }
    ]
  },
  {
    id: EventId.REASON_BOARD,
    title: '推理归纳',
    dialogues: [
      { speaker: NARRATOR, text: '你把线索摊开，按时间顺序重排。设备、钥匙、笔迹——还差一道能把它们连起来的缝。' }
    ]
  },
  {
    id: EventId.FINAL_CHOOSE,
    title: '最终抉择',
    dialogues: [
      { speaker: NARRATOR, text: '学生会要一份结论。你手里的线索，决定了这份结论能写到多深。' }
    ],
    options: [
      {
        id: OptionIds.FINAL_HUMAN,
        text: '人为破坏：设备被人拆过，录音被带走',
        requiredClues: [ClueId.CLUE_A, ClueId.CLUE_B, ClueId.CLUE_F],
        lockedTip: '线索不足：缺少关键证据，无法指认人为破坏',
        hideWhenLocked: false,
        reply: '你把碎片、登记单和钥匙摆在一起。这条线索链能咬合，但咬合之后指向的是一个具体的人。'
      },
      {
        id: OptionIds.FINAL_ACCIDENT,
        text: '设备意外损坏：录音随之损毁',
        hideWhenLocked: false,
        reply: '这也是一种解释。设备确实老旧，调音台本来就三天两头跳闸。'
      }
    ]
  },
  {
    id: EventId.ENDING_JUDGE,
    title: '结局判定',
    dialogues: [
      { speaker: NARRATOR, text: '结论落笔的那一刻，档案就归档了。' }
    ]
  }
];

/** 结局文本（说明书 3.1.5） */
export const ENDING_TEXTS: EndingText[] = [
  {
    type: EndingType.TRUTH,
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
    type: EndingType.MISUNDERSTAND,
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

/** 按 ID 查找场景 */
export function findScene(id: SceneId): SceneInfo | undefined {
  for (const scene of SCENES) {
    if (scene.id === id) {
      return scene;
    }
  }
  return undefined;
}

/** 按 ID 查找线索 */
export function findClue(id: ClueId): ClueInfo | undefined {
  for (const clue of CLUES) {
    if (clue.id === id) {
      return clue;
    }
  }
  return undefined;
}

/** 线索名称（找不到时返回占位文案，避免界面出现 undefined） */
export function clueName(id: ClueId): string {
  const info: ClueInfo | undefined = findClue(id);
  return info === undefined ? '未知线索' : info.name;
}

/** 按 ID 查找事件 */
export function findEvent(id: EventId): EventInfo | undefined {
  for (const event of EVENTS) {
    if (event.id === id) {
      return event;
    }
  }
  return undefined;
}

/** 按结局类型取结局文案 */
export function endingText(type: EndingType): EndingText {
  for (const text of ENDING_TEXTS) {
    if (text.type === type) {
      return text;
    }
  }
  const empty: EndingText = { type: type, title: '结局缺失', subtitle: '', paragraphs: [] };
  return empty;
}

/** 全部调查点位总数 */
export function totalPointCount(): number {
  let total: number = 0;
  for (const scene of SCENES) {
    total += scene.points.length;
  }
  return total;
}

/** 事件所属点位的展示名 */
export function pointNameOf(eventId: EventId): string {
  const event: EventInfo | undefined = findEvent(eventId);
  if (event === undefined || event.pointId === undefined) {
    return '';
  }
  for (const scene of SCENES) {
    for (const point of scene.points) {
      if (point.id === event.pointId) {
        return point.name;
      }
    }
  }
  return '';
}

/** 关键线索在哪个点位可以拿到（推理页给出下一步提示用） */
export function clueHint(clueId: ClueId): string {
  for (const scene of SCENES) {
    for (const point of scene.points) {
      for (const evId of point.eventIds) {
        const event: EventInfo | undefined = findEvent(evId);
        if (event === undefined || event.grants === undefined) {
          continue;
        }
        for (const grant of event.grants) {
          if (grant.clue === clueId) {
            return scene.name + ' · ' + point.name;
          }
        }
      }
    }
  }
  return '';
}
