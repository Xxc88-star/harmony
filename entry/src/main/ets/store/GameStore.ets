import { common } from '@kit.AbilityKit';
import { GameState } from '../model/GameState';
import { GameSaveManager } from '../service/GameSaveManager';
import { Logger } from '../utils/Logger';

/**
 * 全局状态单例（说明书 4.1 数据层）。
 * 所有页面共享同一份 GameState，并统一通过它读写存档，
 * 保证「页面即视图、状态只有一份」。
 */
export class GameStore {
  private static single: GameStore | undefined = undefined;

  /** 全局唯一实例 */
  static get(): GameStore {
    if (GameStore.single === undefined) {
      GameStore.single = new GameStore();
    }
    return GameStore.single;
  }

  /** 剧情状态机 */
  state: GameState = new GameState();
  /** 是否存在存档（首页按钮状态） */
  hasSave: boolean = false;
  private ready: boolean = false;

  /** 绑定上下文并初始化 Preferences（页面与 Ability 均可调用，重复调用无副作用） */
  ensureReady(context: common.Context): void {
    if (this.ready) {
      return;
    }
    this.ready = GameSaveManager.init(context);
    this.hasSave = GameSaveManager.hasSave();
  }

  /** 开始新游戏：清空全部状态 */
  newGame(): void {
    this.state.reset();
    this.save();
    Logger.info('new game started');
  }

  /** 读取存档；失败返回 false（首页据此提示） */
  load(): boolean {
    const loaded: GameState | undefined = GameSaveManager.load();
    if (loaded === undefined) {
      this.hasSave = false;
      return false;
    }
    this.state = loaded;
    this.hasSave = true;
    return true;
  }

  /** 自动存档 */
  save(): void {
    GameSaveManager.save(this.state);
    this.hasSave = GameSaveManager.hasSave();
  }

  /** 清空存档 */
  clearSave(): void {
    GameSaveManager.clear();
    this.hasSave = false;
  }

  /** 重新探测存档状态（首页 onPageShow 时调用） */
  refreshSaveFlag(): void {
    this.hasSave = GameSaveManager.hasSave();
  }
}
