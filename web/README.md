# 迷雾档案 · 网页版

《迷雾档案》校园悬疑解谜的浏览器版本。玩法、剧情、线索链与结局判定与仓库中 HarmonyOS ArkTS 版**完全一致**，但零依赖、无需构建。

## 快速开始

**方式一：直接打开**

双击 `index.html` 即可（用的是传统 script 标签而非 ES Module，`file://` 下也能正常运行）。

**方式二：本地服务器**（推荐，localStorage 行为更接近线上）

```bash
cd web
python -m http.server 8765
# 浏览器打开 http://127.0.0.1:8765
```

**方式三：部署**

整个 `web/` 目录是无构建的静态站点，可直接托管到 GitHub Pages / Vercel / Netlify / 任意对象存储。

## 目录结构

```
web/
├── index.html            页面骨架（5 个视图共用一个容器，hash 路由）
├── css/style.css         暗色悬疑风格样式，含响应式与动效
├── js/
│   ├── data.js           剧情配置：3 场景 / 7 点位 / 12 事件 / 6 线索 / 2 结局
│   ├── engine.js         状态机 + 服务层（纯逻辑，不碰 DOM）
│   └── ui.js             视图渲染与交互（对话、选项、线索拾取、存档）
└── tests/engine.test.js   单元测试（Node 直接跑）
```

## 与 ArkTS 版的对应关系

| 网页版 | ArkTS 版 | 说明 |
|---|---|---|
| `js/data.js` | `model/GameEnums.ets` + `StoryConfig.ets` + `GameConstants.ets` | 剧情数据逐字移植 |
| `GameState`（engine.js） | `model/GameState.ets` | Set/Map 与 JSON 互转、损坏存档降级 |
| `ClueService` | `service/ClueService.ets` | 线索持有与拾取 |
| `EventService` | `service/EventService.ets` | 事件驱动、对话过滤、选项可用性、结算发放 |
| `JudgeService` | `service/EndingJudgeService.ets` | 关键线索核对与结局判定 |
| `SaveManager` | `service/GameSaveManager.ets` | Preferences → localStorage，键名结构保持一致 |
| `ui.js` | `pages/*` + `components/*` | 视图与交互 |
| `@Observed / @ObjectLink` | 重新渲染视图 | 浏览器没有细粒度绑定，改为状态变更后重绘当前视图 |

存档沿用同一套结构（`mystery_archive_store/game_save_v1`），字段为 `currentScene / stage / collectedClues / triggeredEvents / selectRecord / isFinished / lastEnding`。

## 操作

- 点击对白任意处 / 空格 / 回车 → 继续下一句（正在打字时先补全当前句）
- 点击调查点位 → 触发该点位的下一个事件
- 顶部「线索板」或底部按钮 → 查看线索，点击卡片展开详情
- 「进入推理」→ 核对关键线索，选择结论后提交

## 测试

```bash
node web/tests/engine.test.js
```

覆盖 6 组共 20 个用例、50 项断言：点位事件顺序、线索发放与前置条件、分支选择对线索链的影响、最终选项解锁、两种结局判定、阶段推进、存档序列化与容错。

引擎层不依赖 DOM，测试直接在 Node 中加载 `data.js` + `engine.js` 运行。

## 已验证内容

- 引擎逻辑：50 项断言全部通过，与 ArkTS 版单测覆盖同一批剧情分支
- 真实浏览器交互（headless Edge + CDP 驱动）：新游戏 → 序幕推进 → 窗台取证 → 线索入档 → 储物柜选项分支 → 存档刷新续玩，20 项检查全部通过，无 JS 报错
- 布局：320×568、360×640、390×844、414×896、768×1024、844×390（横屏）、1024×768、1280×800、1600×900、1920×1080 共 10 种视口下均无横向溢出
- 自适应：外壳高度用 `100dvh` 跟随可视区域，宽度上限 1200px；内容宽度按 760px / 1060px 两档居中，≥780px 自动切换双列，≥1600px 再放宽一档

## 自适应布局

页面不是固定尺寸的“手机壳”，而是随窗口伸缩的弹性布局：

| 断点 | 布局变化 |
|---|---|
| < 780px | 单列，内容占满宽度，内边距随视口从 14px 缩放到 34px |
| ≥ 720px 且 ≥ 640px 高 | 首页改为居中的视觉块，按钮宽度收窄到 360px，不再被拉到上下两端 |
| ≥ 780px | 调查点位与线索卡改为双列，内容宽度上限 1060px（`min(1060px, 96vw)`） |
| ≥ 1024px | 正文与说明文字略微放大（场景描述 14px、点位标题 16px） |
| ≥ 1600px | 阅读页 820px、信息页 1120px，避免超宽屏上行长过长 |
| 高 ≤ 720px | 压缩首页与结局页的纵向间距，保证矮窗口下主要信息一屏可见 |

高度用 `dvh` 而非 `vh`，移动端地址栏收起或展开时不会出现底部留白或内容被裁切；顶部与底部还留了 `env(safe-area-inset-*)` 的安全区，适配刘海屏与手势条。

## 与原生版的差异

- 存档介质：Preferences → localStorage
- 对话增加逐字显示效果（点击可跳过）
- 新增键盘操作（空格 / 回车推进）与 hash 路由（浏览器前进后退可用）
- 无签名、无安装步骤，链接即可游玩
