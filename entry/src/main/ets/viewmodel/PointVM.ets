/** 调查点位卡片视图模型（场景页点位列表用） */
export class PointVM {
  id: string;
  name: string;
  brief: string;
  /** 待调查 / 可继续调查 / 已调查 */
  status: string;
  done: boolean;
  /** 是否还有可触发的事件 */
  actionable: boolean;

  constructor(id: string, name: string, brief: string, status: string, done: boolean, actionable: boolean) {
    this.id = id;
    this.name = name;
    this.brief = brief;
    this.status = status;
    this.done = done;
    this.actionable = actionable;
  }
}

/** 场景页顶部场景切换标签 */
export class SceneTabVM {
  id: string;
  name: string;
  active: boolean;
  touched: boolean;
  progress: string;

  constructor(id: string, name: string, active: boolean, touched: boolean, progress: string) {
    this.id = id;
    this.name = name;
    this.active = active;
    this.touched = touched;
    this.progress = progress;
  }
}

/** 推理页关键线索核对行 */
export class KeyClueRowVM {
  label: string;
  name: string;
  collected: boolean;
  hint: string;

  constructor(label: string, name: string, collected: boolean, hint: string) {
    this.label = label;
    this.name = name;
    this.collected = collected;
    this.hint = hint;
  }
}

/** 推理页最终抉择选项 */
export class FinalOptionVM {
  id: string;
  text: string;
  enabled: boolean;
  tip: string;
  selected: boolean;

  constructor(id: string, text: string, enabled: boolean, tip: string, selected: boolean) {
    this.id = id;
    this.text = text;
    this.enabled = enabled;
    this.tip = tip;
    this.selected = selected;
  }
}

