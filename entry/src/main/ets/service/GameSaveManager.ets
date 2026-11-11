import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { GameState, SaveSnapshot } from '../model/GameState';
import { GameConstants } from '../model/GameConstants';
import { Logger } from '../utils/Logger';

/**
 * 存档持久化模块（说明书 模块 6）：Preferences 封装。
 * 存储内容：当前场景、剧情阶段、已收集线索、已触发事件、玩家选择记录、通关标记与结局类型。
 * 容错：存档 JSON 损坏时按空存档处理，应用不崩溃（说明书 3.2）。
 */
export class GameSaveManager {
  private static pref: preferences.Preferences | undefined = undefined;

  /** 初始化 Preferences 实例（进程内只需一次） */
  static init(context: common.Context): boolean {
    if (GameSaveManager.pref !== undefined) {
      return true;
    }
    try {
      const options: preferences.Options = { name: GameConstants.STORE_NAME };
      GameSaveManager.pref = preferences.getPreferencesSync(context, options);
      Logger.info('preferences ready');
      return true;
    } catch (err) {
      Logger.error('init preferences failed: ' + JSON.stringify(err));
      return false;
    }
  }

  /** 是否存在可读取的存档 */
  static hasSave(): boolean {
    const pref: preferences.Preferences | undefined = GameSaveManager.pref;
    if (pref === undefined) {
      return false;
    }
    try {
      const raw: string = pref.getSync(GameConstants.SAVE_KEY, '') as string;
      return raw !== undefined && raw.length > 2;
    } catch (err) {
      Logger.error('read save flag failed: ' + JSON.stringify(err));
      return false;
    }
  }

  /** 写入存档（每次拾取线索 / 做出选择 / 触发事件后调用） */
  static save(state: GameState): void {
    const pref: preferences.Preferences | undefined = GameSaveManager.pref;
    if (pref === undefined) {
      return;
    }
    try {
      const snapshot: SaveSnapshot = state.toSnapshot();
      const json: string = JSON.stringify(snapshot);
      pref.putSync(GameConstants.SAVE_KEY, json);
      pref.flushSync();
    } catch (err) {
      Logger.error('save failed: ' + JSON.stringify(err));
    }
  }

  /** 读取存档，失败或损坏时返回 undefined */
  static load(): GameState | undefined {
    const pref: preferences.Preferences | undefined = GameSaveManager.pref;
    if (pref === undefined) {
      return undefined;
    }
    try {
      const raw: string = pref.getSync(GameConstants.SAVE_KEY, '') as string;
      if (raw === undefined || raw.length < 2) {
        return undefined;
      }
      const snapshot: SaveSnapshot = JSON.parse(raw) as SaveSnapshot;
      if (snapshot === undefined || snapshot === null) {
        return undefined;
      }
      return GameState.fromSnapshot(snapshot);
    } catch (err) {
      Logger.error('save corrupted, fallback to empty save: ' + JSON.stringify(err));
      return undefined;
    }
  }

  /** 清空存档（重新开局） */
  static clear(): void {
    const pref: preferences.Preferences | undefined = GameSaveManager.pref;
    if (pref === undefined) {
      return;
    }
    try {
      pref.deleteSync(GameConstants.SAVE_KEY);
      pref.flushSync();
    } catch (err) {
      Logger.error('clear save failed: ' + JSON.stringify(err));
    }
  }
}
