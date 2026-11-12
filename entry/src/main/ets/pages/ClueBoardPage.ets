import { common } from '@kit.AbilityKit';
import { clueLabel, sceneName } from '../model/GameEnums';
import { ClueInfo } from '../model/ConfigModels';
import { CLUES } from '../model/StoryConfig';
import { GameConstants, KEY_CLUES } from '../model/GameConstants';
import { GameState } from '../model/GameState';
import { GameStore } from '../store/GameStore';
import { ClueService } from '../service/ClueService';
import { ClueVM } from '../viewmodel/ClueVM';
import { ClueCard } from '../components/ClueCard';
import { Theme } from '../utils/Theme';
import { Nav } from '../utils/Nav';

/**
 * 线索板模块（说明书 模块 3）：
 * 独立页面、可全局唤起；已收集线索高亮并支持展开详情，未收集线索置灰锁定；
 * 卡片通过 @Observed / @ObjectLink 响应式刷新。
 */
@Entry
@Component
struct ClueBoardPage {
  @State private clues: ClueVM[] = [];
  @State private collectedCount: number = 0;
  @State private keyCount: number = 0;
  private store: GameStore = GameStore.get();

  aboutToAppear(): void {
    const ctx: common.Context = getContext(this) as common.Context;
    this.store.ensureReady(ctx);
    this.reload();
  }

  onPageShow(): void {
    this.reload();
  }

  private reload(): void {
    const state: GameState = this.store.state;
    const list: ClueVM[] = [];
    let keyCount: number = 0;
    for (const clue of CLUES) {
      const got: boolean = state.collectedClues.has(clue.id);
      if (got && clue.isKey) {
        keyCount++;
      }
      list.push(new ClueVM(clue.id, clueLabel(clue.id), clue.name, clue.description,
        clue.source, sceneName(clue.scene), clue.isKey, got));
    }
    this.clues = list;
    this.collectedCount = ClueService.count(state);
    this.keyCount = keyCount;
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(28)
          .fontColor(Theme.TEXT)
          .width(34)
          .onClick(() => {
            Nav.back(this.getUIContext());
          })

        Column() {
          Text('线索板')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT)
          Text('已收集 ' + this.collectedCount + ' / ' + GameConstants.TOTAL_CLUES
            + ' · 关键线索 ' + this.keyCount + ' / ' + KEY_CLUES.length)
            .fontSize(10)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 6 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16, bottom: 8 })
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column() {
          Divider()
            .color(Theme.LINE_SOFT)
            .margin({ bottom: 18 })

          ForEach(this.clues, (item: ClueVM) => {
            ClueCard({ vm: item })
          }, (item: ClueVM) => item.id + '_' + item.collected)

          Text('线索只会在对应的现场出现；条件不足时，有些线索不会留下痕迹。')
            .fontSize(11)
            .lineHeight(19)
            .fontColor(Theme.TEXT_DIM)
            .width('100%')
            .margin({ top: 8, bottom: 24 })
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }
}
