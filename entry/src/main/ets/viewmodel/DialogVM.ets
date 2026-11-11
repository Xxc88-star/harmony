/** 对话弹窗中的一个选项（@Observed：置灰状态变化可直接刷新） */
@Observed
export class DialogOptionVM {
  id: string;
  text: string;
  enabled: boolean;
  tip: string;

  constructor(id: string, text: string, enabled: boolean, tip: string) {
    this.id = id;
    this.text = text;
    this.enabled = enabled;
    this.tip = tip;
  }
}

/**
 * 对话弹窗视图模型。
 * 由场景页持有，弹窗组件通过 @ObjectLink 观察，实现「对话 -> 选项 -> 结算」的驱动。
 */
@Observed
export class DialogVM {
  active: boolean = false;
  title: string = '';
  speaker: string = '';
  text: string = '';
  tapHint: string = '轻触继续';
  showOptions: boolean = false;
  options: DialogOptionVM[] = [];

  open(title: string): void {
    this.title = title;
    this.speaker = '';
    this.text = '';
    this.options = [];
    this.showOptions = false;
    this.active = true;
  }

  close(): void {
    this.active = false;
    this.showOptions = false;
    this.options = [];
  }

  /** 设置当前显示的一句 */
  showLine(speaker: string, text: string): void {
    this.speaker = speaker;
    this.text = text;
  }
}
