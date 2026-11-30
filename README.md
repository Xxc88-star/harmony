# 迷雾档案 — 校园线索推理与多结局探索 App

HarmonyOS Next ArkTS + ArkUI 单机剧情推理实训项目
> 单人独立开发，无后端，Preferences 本地存档　|　当前版本 **v1.3.0**

## 项目特性

- 3 个可探索校园场景（教学楼走廊 / 图书馆 / 操场看台）、7 个调查点位、12 个事件节点、6 条线索、2 种结局
- 线索板、对话分支、条件选项（不足时置灰并提示缺什么）、本地存档读档
- 剧情走向由玩家状态（已收集线索、已触发事件、历史选择）决定，而非简单页面跳转
- 探索顺序容错：条件「未决」时事件挂起可回头补齐，避免因先走了别的场景而卡死死局
- 软件需求说明书：[软件需求说明书.docx](./软件需求说明书.docx)

## 演示录屏

> 本视频是 App 在 HarmonyOS 设备上**实际运行**的屏幕录制，不是界面原型、不是动画演示，也未做剪辑或后期合成。

[▶ 播放真实录屏（约 41 秒 / 6.9 MB）](./真实录屏.mp4)

GitHub 页面内可直接播放；如需保存到本地，使用[原始文件链接](https://github.com/Xxc88-star/harmony/raw/main/%E7%9C%9F%E5%AE%9E%E5%BD%95%E5%B1%8F.mp4)下载。

## 版本记录

| 版本 | 变更 |
| --- | --- |
| v1.3.0 | 点位状态新增「还没查完」（条件未决时不再显示为待调查）；新增「重开本章」：只回退当前场景的点位与选择，并自动退回依赖本章选择的下游点位，错过的线索可重新调查；补充相应单测 |
| v1.2.0 | 修复先探杂物箱导致线索 E/F 永久丢失的死局；管理员对话支持拿到线索 B 后再次进入；新游戏增加覆盖存档二次确认；色值与计数收敛到 Theme / 常量；看台选项产生真实分支；补充存档序列化与顺序容错单测；移除网页版 |
| v1.1.0 | 按软件需求说明书实现完整剧情、线索链、结局判定与存档 |

### 技术栈

HarmonyOS Next、ArkTS、ArkUI、Preferences 状态持久化、@Observed / @ObjectLink 状态管理

## 目录结构

```
entry/src/main/ets/
├── model/                 静态配置层（无平台依赖，可被单测直接引用）
│   ├── GameEnums.ets      场景 / 事件 / 线索 / 结局 / 阶段枚举
│   ├── GameState.ets      @Observed 全局状态 + 存档快照（Set/Map <-> JSON 互转）
│   ├── ConfigModels.ets   ClueInfo / EventInfo / OptionRule 等配置模型
│   ├── StoryConfig.ets    剧情、线索、事件、结局文案
│   └── GameConstants.ets  存档键、选项 ID、关键线索等常量表
├── service/               业务层（纯逻辑，与 UI 解耦）
│   ├── ClueService.ets    线索校验与拾取
│   ├── EventService.ets   事件驱动、条件过滤、选择记录、事件结算
│   ├── EndingJudgeService.ets  推理校验与结局判定（核心）
│   └── GameSaveManager.ets     Preferences 存档封装（含损坏容错）
├── store/GameStore.ets    全局状态单例：页面共享同一份 GameState
├── viewmodel/             ClueVM（@Observed）/ DialogVM / PointVM
├── components/            StoryText 剧情文本、ClueCard 线索卡片、DialogPopup 对话弹窗
├── pages/                 首页 / 场景 / 线索板 / 推理 / 结局
└── utils/                 Theme 色板、Logger、Nav 路由封装
```

分层关系：`pages` → `store` → `service` → `model`，UI 只消费 ViewModel 与状态镜像，判定逻辑全部收敛在 service 层，便于单元测试。

## 运行方式

1. 用 DevEco Studio 打开本目录（工程根目录）。
2. 选择 `entry` 模块，设备选择 HarmonyOS 模拟器或真机，点击 Run。
3. 首次运行需在 `File > Project Structure > Signing Configs` 勾选自动签名。

已通过命令行构建验证：

```bash
hvigorw --mode module -p product=default -p module=entry@default assembleHap
# BUILD SUCCESSFUL，产物：entry/build/default/outputs/default/entry-default-unsigned.hap
```

## 单元测试

测试位于 `entry/src/test`，共 23 个用例，覆盖结局判定、线索校验、顺序容错与存档序列化（对应说明书 6.1 用例 1~3）：

```bash
hvigorw --mode module -p product=default -p module=entry@default test
```

| 用例 | 断言 |
| --- | --- |
| 集齐 A、B、F 且选择人为破坏 | `judge() === TRUTH` |
| 缺少线索 F、选择同样指向人为破坏 | `judge() === MISUNDERSTAND` |
| 未收集任何线索进入推理页 | 真相选项置灰、意外选项可用、结论提示缺少线索 |
| 重复拾取同一条线索 | 只记一次，`count()` 不重复累加 |
| 套话路线 / 直接质问路线 | 杂物箱分别发放 D+E+F 与仅 D |
| 先探杂物箱、后回储物柜套话 | 事件挂起（`deferred`），补齐后仍拿到 E、F |
| 持有线索 B 时访问管理员 | 隐藏对话被解锁（对话条数变多） |
| 管理员对话完成后再点柜台 | `nextInteractionOf()` 返回可重访的 LIB_ADMIN |
| 存档快照往返 / 非法字段 | 字段完整还原；非法值降级为默认值且不抛异常 |
| 条件未决的点位 | `pointDeferred()` 为真（显示「还没查完」）；做出相反选择后为假 |
| 直接质问后重开走廊本章 | 杂物箱被连带退回，重新套话后可再拿 E、F |
| 提交最终抉择 | 归档标记、结局类型、ENDING_JUDGE 事件均正确 |

结果可用 DevEco 的 Test 面板或 `entry/.test/default/outputs/test/reports/index.html`（覆盖率报告）查看。

## 剧情与分支速查

| 线索 | 位置 | 拿到它的条件 |
| --- | --- | --- |
| A 窗台上的橡胶碎片 | 教学楼走廊 · 窗台 | 直接调查 |
| B 图书馆借阅登记单 | 图书馆 · 阅览桌 | 直接调查 |
| C 管理员值班记录 | 图书馆 · 管理员柜台 | 先与管理员对话，再调查柜台 |
| D 看台遗留耳机 | 操场看台 · 杂物箱 | 直接调查 |
| E 涂改过的便签纸 | 操场看台 · 杂物箱 | 储物柜处选择「先不急着问，和他聊聊」（套话） |
| F 广播站备用钥匙 | 操场看台 · 杂物箱 | 先拿到 E（链式解锁） |

- **真相结局**：A + B + F + 最终选择「人为破坏」
- **误会结局**：缺少 A/B/F 任意一条（此时「人为破坏」置灰），或选择「设备意外损坏」
- **顺序容错**：若先去了操场杂物箱、还没和储物柜的陈默套话，该点位不会判定为「已调查完」，回头补上选择后再点一次即可拿到 E、F
- **可重访对话**：管理员的柜台在调查完成后仍可再点，拿到线索 B 后返回会多出隐藏对话
- **看台分支**：选择「请他再想想，还有没有别的细节」后，杂物箱会多出一条推理旁白（不影响线索，只影响叙事）

## 存档

- Preferences 文件：`mystery_archive_store`，键：`game_save_v1`
- 保存内容：当前场景、阶段、已收集线索、已触发事件、选择记录、通关标记、结局类型
- 每次拾取线索 / 做出选择 / 触发事件 / 切换场景后自动存档；退到后台时补存一次
- `Set` / `Map` 不能直接 JSON 序列化，写入前转数组与字面量对象，读取时还原
- 存档损坏或字段缺失时按空存档处理，应用不崩溃
