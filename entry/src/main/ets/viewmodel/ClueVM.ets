import { ClueId } from '../model/GameEnums';

/**
 * 线索卡片视图模型。
 * 使用 @Observed：线索板通过 @ObjectLink 直接驱动单张卡片刷新（说明书 模块 3）。
 */
@Observed
export class ClueVM {
  id: ClueId;
  label: string;
  name: string;
  description: string;
  source: string;
  sceneName: string;
  isKey: boolean;
  collected: boolean;
  expanded: boolean;

  constructor(id: ClueId, label: string, name: string, description: string, source: string,
    sceneName: string, isKey: boolean, collected: boolean) {
    this.id = id;
    this.label = label;
    this.name = name;
    this.description = description;
    this.source = source;
    this.sceneName = sceneName;
    this.isKey = isKey;
    this.collected = collected;
    this.expanded = false;
  }

  /** 展开 / 收起详情 */
  toggle(): void {
    this.expanded = !this.expanded;
  }
}
