import { common } from '@kit.AbilityKit';
import { EventId } from '../model/GameEnums';
import { EventInfo } from '../model/ConfigModels';
import { CLUES, REASON_INTRO, clueHint, findEvent } from '../model/StoryConfig';
import { GameState } from '../model/GameState';
import { GameStore } from '../store/GameStore';
import { EndingJudgeService, KeyClueCheck } from '../service/EndingJudgeService';
import { EventService } from '../service/EventService';
import { FinalOptionVM, KeyClueRowVM } from '../viewmodel/PointVM';
import { Theme } from '../utils/Theme';
import { Nav } from '../utils/Nav';

/**
 * 推理校验与最终抉择模块（说明书 模块 5、3.1.5）：
 * 输入 GameState，自动校验线索条件，控制最终选项的解锁与置灰，提交后判定结局。
 */
@Entry
@Component
struct ReasonPage {
  @State private keyRows: KeyClueRowVM[] = [];
  @State private otherClues: string[] = [];
  @State private verdict: string = '';
  @State private options: FinalOptionVM[] = [];
  @State private selectedId: string = '';
  @State private humanEnabled: boolean = false;
  @State private canSubmit: boolean = false;
  private store: GameStore = GameStore.get();

  aboutToAppear(): void {
    const ctx: common.Context = getContext(this) as common.Context;
    this.store.ensureReady(ctx);
    if (this.store.state.isFinished) {
      Nav.replace(this.getUIContext(), 'pages/EndingPage');
      return;
    }
    EventService.enterReasoning(this.store.state);
    this.store.save();
    this.reload();
  }

  private reload(): void {
    const state: GameState = this.store.state;

    const checks: KeyClueCheck[] = EndingJudgeService.keyClueChecks(state);
    const rows: KeyClueRowVM[] = [];
    for (const check of checks) {
      const hint: string = check.collected ? '已核对' : ('到「' + clueHint(check.clueId) + '」找找看');
      rows.push(new KeyClueRowVM(check.label, check.name, check.collected, hint));
    }
    this.keyRows = rows;

    const others: string[] = [];
    for (const clue of CLUES) {
      if (!clue.isKey && state.collectedClues.has(clue.id)) {
        others.push(clue.name);
      }
    }
    this.otherClues = others;

    this.verdict = EndingJudgeService.verdictText(state);
    this.humanEnabled = EndingJudgeService.canUnlockTruth(state);

    const event: EventInfo | undefined = findEvent(EventId.FINAL_CHOOSE);
    const list: FinalOptionVM[] = [];
    if (event !== undefined && event.options !== undefined) {
      for (const rule of event.options) {
        const usable: boolean = EventService.optionUsable(state, rule);
        const tip: string = rule.lockedTip === undefined ? '条件不足，暂不可选' : rule.lockedTip;
        list.push(new FinalOptionVM(rule.id, rule.text, usable, tip, rule.id === this.selectedId));
      }
    }
    this.options = list;
    this.canSubmit = this.selectedId.length > 0;
  }

  private selectOption(id: string, enabled: boolean, tip: string): void {
    if (!enabled) {
      this.toast(tip);
      return;
    }
    this.selectedId = id;
    this.reload();
  }

  private submit(): void {
    if (this.selectedId.length === 0) {
      this.toast('请先做出最终判断');
      return;
    }
    EventService.submitFinalChoice(this.store.state, this.selectedId);
    this.store.save();
    Nav.push(this.getUIContext(), 'pages/EndingPage');
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2200 });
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
          Text('推理归纳')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT)
          Text('核对线索，给出结论')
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
          Text(REASON_INTRO)
            .fontSize(13)
            .lineHeight(23)
            .fontColor(Theme.TEXT_SUB)
            .width('100%')
            .margin({ bottom: 20 })

          this.SectionTitle('关键线索核对')
          ForEach(this.keyRows, (row: KeyClueRowVM) => {
            Row() {
              Text(row.collected ? '✓' : '✕')
                .fontSize(13)
                .fontColor(row.collected ? Theme.OK : Theme.DANGER)
                .width(22)
              Column() {
                Text(row.label + ' · ' + row.name)
                  .fontSize(14)
                  .fontColor(row.collected ? Theme.TEXT : Theme.TEXT_DIM)
                  .width('100%')
                Text(row.hint)
                  .fontSize(11)
                  .fontColor(row.collected ? Theme.TEXT_DIM : Theme.ACCENT)
                  .margin({ top: 5 })
                  .width('100%')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding(14)
            .borderRadius(12)
            .backgroundColor(row.collected ? Theme.CARD : Theme.CARD_LOCKED)
            .border({ width: 1, color: row.collected ? Theme.LINE : Theme.LINE_SOFT })
            .margin({ bottom: 10 })
          }, (row: KeyClueRowVM) => row.label + '_' + row.collected)

          this.SectionTitle('其他线索')
          if (this.otherClues.length === 0) {
            Text('暂时没有额外的旁证。')
              .fontSize(12)
              .fontColor(Theme.TEXT_DIM)
              .width('100%')
              .margin({ bottom: 10 })
          } else {
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.otherClues, (name: string) => {
                Text(name)
                  .fontSize(11)
                  .fontColor(Theme.TEXT_SUB)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .borderRadius(8)
                  .backgroundColor(Theme.CARD)
                  .border({ width: 1, color: Theme.LINE_SOFT })
                  .margin({ right: 8, bottom: 8 })
              }, (name: string) => name)
            }
            .width('100%')
          }

          this.SectionTitle('校验结论')
          Column() {
            Text(this.verdict)
              .fontSize(13)
              .lineHeight(23)
              .fontColor(this.humanEnabled ? Theme.TEXT : Theme.TEXT_SUB)
              .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(12)
          .backgroundColor(this.humanEnabled ? Theme.ACCENT_DEEP : Theme.BG_SOFT)
          .border({ width: 1, color: this.humanEnabled ? Theme.ACCENT : Theme.LINE_SOFT })
          .margin({ bottom: 6 })

          this.SectionTitle('最终抉择')
          ForEach(this.options, (option: FinalOptionVM) => {
            Column() {
              Row() {
                Text(option.selected ? '●' : '○')
                  .fontSize(13)
                  .fontColor(option.enabled ? Theme.ACCENT : Theme.TEXT_DIM)
                  .width(22)
                Text(option.text)
                  .fontSize(14)
                  .lineHeight(21)
                  .fontColor(option.enabled ? Theme.TEXT : Theme.TEXT_DIM)
                  .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)

              if (!option.enabled && option.tip.length > 0) {
                Text(option.tip)
                  .fontSize(11)
                  .fontColor(Theme.DANGER)
                  .margin({ top: 8, left: 22 })
                  .width('100%')
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(15)
            .borderRadius(12)
            .backgroundColor(option.selected ? Theme.CARD_ACTIVE : Theme.CARD)
            .border({ width: 1, color: option.selected ? Theme.ACCENT : (option.enabled ? Theme.LINE : Theme.LINE_SOFT) })
            .margin({ bottom: 10 })
            .onClick(() => {
              this.selectOption(option.id, option.enabled, option.tip);
            })
          }, (option: FinalOptionVM) => option.id + '_' + option.selected + '_' + option.enabled)

          Row() {
            Text('提交推理')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.canSubmit ? Theme.TEXT_ON_ACCENT : Theme.TEXT_DIM)
          }
          .width('100%')
          .height(50)
          .justifyContent(FlexAlign.Center)
          .borderRadius(13)
          .backgroundColor(this.canSubmit ? Theme.ACCENT : Theme.CONTROL_OFF)
          .margin({ top: 12, bottom: 24 })
          .onClick(() => {
            this.submit();
          })

          Text('提示：结论一旦提交即归档，但你可以重新开局，走另一条路线。')
            .fontSize(10)
            .lineHeight(18)
            .fontColor(Theme.TEXT_DIM)
            .width('100%')
            .margin({ bottom: 24 })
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

  @Builder
  SectionTitle(title: string) {
    Row() {
      Text(title)
        .fontSize(11)
        .letterSpacing(2)
        .fontColor(Theme.TEXT_DIM)
    }
    .width('100%')
    .margin({ top: 18, bottom: 12 })
  }
}
