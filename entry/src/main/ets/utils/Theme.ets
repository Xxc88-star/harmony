/**
 * 主题色板：全应用统一的暗色悬疑风格。
 * 统一从常量取值，避免各页面散写色值。
 */
export class Theme {
  /** 页面底色 */
  static readonly BG: string = '#0B0E13';
  /** 次级背景 */
  static readonly BG_SOFT: string = '#121722';
  /** 卡片底色 */
  static readonly CARD: string = '#171E2A';
  /** 已完成 / 高亮的卡片底色 */
  static readonly CARD_ACTIVE: string = '#1E2734';
  /** 描边 */
  static readonly LINE: string = '#26313F';
  /** 描边（弱） */
  static readonly LINE_SOFT: string = '#1A222E';
  /** 主文字 */
  static readonly TEXT: string = '#E8EDF6';
  /** 次要文字 */
  static readonly TEXT_SUB: string = '#93A1B5';
  /** 弱化文字 */
  static readonly TEXT_DIM: string = '#5C6A7D';
  /** 强调色（暖金） */
  static readonly ACCENT: string = '#E4B45C';
  /** 强调色（深） */
  static readonly ACCENT_DEEP: string = '#3A2E18';
  /** 警示 / 缺失 */
  static readonly DANGER: string = '#D8705F';
  /** 通过 / 已解锁 */
  static readonly OK: string = '#5FC9A0';
}
