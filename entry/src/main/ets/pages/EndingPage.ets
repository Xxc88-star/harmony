import { common } from '@kit.AbilityKit';
import { EndingType, endingName } from '../model/GameEnums';
import { EndingText } from '../model/ConfigModels';
import { GameConstants, KEY_CLUES } from '../model/GameConstants';
import { totalPointCount, endingText } from '../model/StoryConfig';
import { GameStore } from '../store/GameStore';
import { ClueService } from '../service/ClueService';
import { EventService } from '../service/EventService';
import { Theme } from '../utils/Theme';
import { Nav } from '../utils/Nav';

/**
 * 结局展示模块（说明书 模块 7）：
 * 展示结局类型、剧情文本与本次调查统计，并提供重新开局入口。
 */
@Entry
@Component
struct EndingPage {
  @State private ending: EndingType = EndingType.MISUNDERSTAND;
  @State private title: string = '';
  @State private subtitle: string = '';
  @State private paragraphs: string[] = [];
  @State private isTruth: boolean = false;
  @State private clueText: string = '';
  @State private keyText: string = '';
  @State private pointText: string = '';
  private store: GameStore = GameStore.get();

  aboutToAppear(): void {
    const ctx: common.Context = getContext(this) as common.Context;
    this.store.ensureReady(ctx);
    const ending: EndingType | undefined = this.store.state.lastEnding;
    if (ending === undefined) {
      Nav.replace(this.getUIContext(), 'pages/Index');
      return;
    }
    this.ending = ending;
    const text: EndingText = endingText(ending);
    this.title = text.title;
    this.subtitle = text.subtitle;
    this.paragraphs = text.paragraphs;
    this.isTruth = ending === EndingType.TRUTH;
    this.clueText = ClueService.count(this.store.state) + ' / ' + GameConstants.TOTAL_CLUES;
    this.keyText = (KEY_CLUES.length - this.missingKeyCount()) + ' / ' + KEY_CLUES.length;
    this.pointText = EventService.completedPointCount(this.store.state) + ' / ' + totalPointCount();
  }

  private missingKeyCount(): number {
    let count: number = 0;
    for (const id of KEY_CLUES) {
      if (!ClueService.hasClue(this.store.state, id)) {
        count++;
      }
    }
    return count;
  }

  private restart(): void {
    this.store.newGame();
    Nav.reset(this.getUIContext(), 'pages/ScenePage');
  }

  private backHome(): void {
    Nav.reset(this.getUIContext(), 'pages/Index');
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          Text('档案归档')
            .fontSize(10)
            .letterSpacing(4)
            .fontColor(Theme.TEXT_DIM)

          Text(endingName(this.ending))
            .fontSize(11)
            .letterSpacing(2)
            .fontColor(this.isTruth ? Theme.OK : Theme.TEXT_SUB)
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .borderRadius(6)
            .border({ width: 1, color: this.isTruth ? Theme.OK : Theme.LINE })
            .margin({ top: 16 })

          Text(this.title)
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT)
            .letterSpacing(2)
            .textAlign(TextAlign.Center)
            .margin({ top: 18 })
            .width('100%')

          Text(this.subtitle)
            .fontSize(11)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 10 })

          Divider()
            .width(40)
            .color(Theme.ACCENT)
            .margin({ top: 22, bottom: 22 })

          ForEach(this.paragraphs, (line: string) => {
            Text(line)
              .fontSize(14)
              .lineHeight(26)
              .fontColor(Theme.TEXT_SUB)
              .width('100%')
              .margin({ bottom: 16 })
          }, (line: string, index: number) => index.toString())

          Column() {
            Row() {
              this.StatCell('线索', this.clueText)
              this.StatCell('关键线索', this.keyText)
              this.StatCell('调查点位', this.pointText)
            }
            .width('100%')
          }
          .width('100%')
          .padding({ top: 18, bottom: 18 })
          .borderRadius(14)
          .backgroundColor(Theme.BG_SOFT)
          .border({ width: 1, color: Theme.LINE_SOFT })
          .margin({ top: 8 })

          Row() {
            Text('重新开局')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT_ON_ACCENT)
          }
          .width('100%')
          .height(50)
          .justifyContent(FlexAlign.Center)
          .borderRadius(13)
          .backgroundColor(Theme.ACCENT)
          .margin({ top: 26 })
          .onClick(() => {
            this.restart();
          })

          Row() {
            Text('返回首页')
              .fontSize(14)
              .fontColor(Theme.TEXT_SUB)
          }
          .width('100%')
          .height(48)
          .justifyContent(FlexAlign.Center)
          .borderRadius(13)
          .backgroundColor(Theme.CARD)
          .border({ width: 1, color: Theme.LINE })
          .margin({ top: 12, bottom: 28 })
          .onClick(() => {
            this.backHome();
          })
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 48 })
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }

  @Builder
  StatCell(label: string, value: string) {
    Column() {
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT)
      Text(label)
        .fontSize(10)
        .fontColor(Theme.TEXT_DIM)
        .margin({ top: 6 })
    }
    .layoutWeight(1)
  }
}
