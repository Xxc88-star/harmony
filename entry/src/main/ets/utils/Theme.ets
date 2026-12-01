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
  /** 强调色上的文字（深色） */
  static readonly TEXT_ON_ACCENT: string = '#15110A';
  /** 卡片底色的深色文字 */
  static readonly TEXT_ON_LIGHT: string = '#12161F';
  /** 置灰 / 锁定的卡片底色 */
  static readonly CARD_LOCKED: string = '#10151D';
  /** 已完成卡片的底色 */
  static readonly CARD_DONE: string = '#11161F';
  /** 不可用控件的底色 */
  static readonly CONTROL_OFF: string = '#1B2431';
  /** 弱底色的圆形标记 */
  static readonly BADGE_SOFT: string = '#1B232F';
  /** 遮罩层 */
  static readonly OVERLAY: string = '#D9060910';
  /** 阴影 */
  static readonly SHADOW: string = '#80000000';
  /** 全透明（用于隐藏分隔线） */
  static readonly TRANSPARENT: string = '#00000000';
  /** 舞台上方暗角（压住亮部，给状态条让出对比） */
  static readonly SCRIM_TOP: string = '#CC04060A';
  /** 舞台下方暗角（道具条区域） */
  static readonly SCRIM_BOTTOM: string = '#E604060A';
  /** 热点呼吸光晕 */
  static readonly GLOW: string = '#3DE4B45C';
  /** 悬浮 HUD 的底色（半透明） */
  static readonly HUD: string = '#B3101520';
}
