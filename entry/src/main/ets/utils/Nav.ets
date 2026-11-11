import { router, UIContext } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { Logger } from './Logger';

/** 页面跳转封装：集中处理失败日志，避免各页面重复写 catch */
export class Nav {
  static push(ui: UIContext, url: string): void {
    ui.getRouter().pushUrl({ url: url }).catch((err: BusinessError) => {
      Logger.error('pushUrl ' + url + ' failed: ' + err.message);
    });
  }

  static replace(ui: UIContext, url: string): void {
    ui.getRouter().replaceUrl({ url: url }).catch((err: BusinessError) => {
      Logger.error('replaceUrl ' + url + ' failed: ' + err.message);
    });
  }

  static back(ui: UIContext): void {
    ui.getRouter().back();
  }

  /** 清空页面栈后进入目标页（重新开局 / 回到首页用） */
  static reset(ui: UIContext, url: string): void {
    ui.getRouter().clear();
    Nav.replace(ui, url);
  }
}
