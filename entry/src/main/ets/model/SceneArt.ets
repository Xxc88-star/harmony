import { ClueId } from './GameEnums';

/**
 * 场景美术层（V2.0 画面化改造）。
 *
 * 坐标系约定：所有热点坐标都写成相对 1080×1920 虚拟画布的百分比（0–100），
 * 由舞台容器换算成 vp。图换、屏幕换，坐标都不用重算。
 */

/** 热点：相对 1080×1920 画布的百分比坐标 */
export interface HotspotSpec {
  /** 左上角 x（0–100） */
  x: number;
  /** 左上角 y（0–100） */
  y: number;
  /** 宽度百分比 */
  w: number;
  /** 高度百分比 */
  h: number;
  /** 最小命中边长（vp），默认 44 */
  minVp?: number;
}

/** 场景美术：底图 + 可选中景叠加层 */
export interface SceneArt {
  /** L0 背景，固定 1080×1920 */
  bg: ResourceStr;
  /** L1 中景，透明叠加层（与背景同画布同坐标） */
  mid?: ResourceStr;
  /** L2 氛围：'dust' 尘埃 / 'none' */
  ambient?: string;
  /** 上下余量取样中心（0–1） */
  focusY?: number;
}

/** 点位 id -> 热点剪影图标（96×96 白色单色剪影） */
export function hotspotIcon(pointId: string): Resource {
  if (pointId === 'p_hall_door') {
    return $r('app.media.icon_hs_door');
  }
  if (pointId === 'p_hall_window') {
    return $r('app.media.icon_hs_window');
  }
  if (pointId === 'p_hall_locker') {
    return $r('app.media.icon_hs_locker');
  }
  if (pointId === 'p_lib_table') {
    return $r('app.media.icon_hs_table');
  }
  if (pointId === 'p_lib_counter') {
    return $r('app.media.icon_hs_counter');
  }
  if (pointId === 'p_play_step') {
    return $r('app.media.icon_hs_step');
  }
  if (pointId === 'p_play_box') {
    return $r('app.media.icon_hs_box');
  }
  return $r('app.media.icon_hs_door');
}

/** 线索下标（CLUES 顺序 A–F，0–5）-> 线索缩略图 */
export function clueArtByIndex(index: number): Resource {
  if (index === 1) {
    return $r('app.media.clue_b');
  }
  if (index === 2) {
    return $r('app.media.clue_c');
  }
  if (index === 3) {
    return $r('app.media.clue_d');
  }
  if (index === 4) {
    return $r('app.media.clue_e');
  }
  if (index === 5) {
    return $r('app.media.clue_f');
  }
  return $r('app.media.clue_a');
}

/** 线索 id -> 线索缩略图 */
export function clueArt(id: ClueId): Resource {
  if (id === ClueId.CLUE_B) {
    return $r('app.media.clue_b');
  }
  if (id === ClueId.CLUE_C) {
    return $r('app.media.clue_c');
  }
  if (id === ClueId.CLUE_D) {
    return $r('app.media.clue_d');
  }
  if (id === ClueId.CLUE_E) {
    return $r('app.media.clue_e');
  }
  if (id === ClueId.CLUE_F) {
    return $r('app.media.clue_f');
  }
  return $r('app.media.clue_a');
}
