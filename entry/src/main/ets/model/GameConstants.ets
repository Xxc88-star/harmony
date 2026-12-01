import { ClueId } from './GameEnums';

/** 常量配置表（模块 8：公共组件与基础工具模块） */
export class GameConstants {
  /** Preferences 文件名 */
  static readonly STORE_NAME: string = 'mystery_archive_store';
  /** 存档键名 */
  static readonly SAVE_KEY: string = 'game_save_v1';
  static readonly APP_VERSION: string = 'V2.1';
  static readonly APP_SUBTITLE: string = '校园线索推理与多结局探索';
  static readonly TOTAL_CLUES: number = 6;
}

/** 选项 ID 常量：避免在业务代码里散写魔法字符串 */
export class OptionIds {
  /** 储物柜：先不急着问，慢慢套话 */
  static readonly LOCKER_PROBE: string = 'opt_probe';
  /** 储物柜：直接质问 */
  static readonly LOCKER_CONFRONT: string = 'opt_confront';
  /** 看台：请他再想想细节 */
  static readonly STEP_DETAIL: string = 'opt_detail';
  /** 看台：先自己去台阶下面看看 */
  static readonly STEP_ALONE: string = 'opt_alone';
  /** 最终抉择：人为破坏 */
  static readonly FINAL_HUMAN: string = 'opt_human';
  /** 最终抉择：设备意外损坏 */
  static readonly FINAL_ACCIDENT: string = 'opt_accident';
}

/** 真相结局所需的三条关键线索（说明书 3.1.5） */
export const KEY_CLUES: ClueId[] = [ClueId.CLUE_A, ClueId.CLUE_B, ClueId.CLUE_F];
