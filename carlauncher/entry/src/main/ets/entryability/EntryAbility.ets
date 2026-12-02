import UIAbility from '@ohos.app.ability.UIAbility';
import Want from '@ohos.app.ability.Want';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import hilog from '@ohos.hilog';
import window from '@ohos.window';
import { BusinessError } from '@kit.BasicServicesKit';
import { VirtualScreenManager } from '../virtualscreen/VirtualScreenManager';

const DOMAIN = 0x4856;
const TAG = 'HVS-CarLauncher';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'onCreate');
    // 说明：默认工程跑 Track A（应用级虚拟屏），无需注入适配器。
    // 取得 ACCESS_VIRTUAL_SCREEN ACL 权限且 compileSdk ≥ 16 后，
    // 启用 RealSystemVScreenAdapter.ets.template 并在此注入：
    //   VirtualScreenManager.getInstance().setSystemAdapter(new RealSystemVScreenAdapter());
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err: BusinessError) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      // 车机横屏：设置全屏 + 横屏方向 + 隐藏状态栏导航条
      windowStage.getMainWindow().then((win: window.Window) => {
        try {
          win.setWindowLayoutFullScreen(true);
          // 横屏方向已由 module.json5 的 orientation: landscape 固定；
          // 部分新 API 移除了 setWindowOrientation，这里仅做可选调用以免编译/运行失败。
          try {
            (win as ESObject).setWindowOrientation(window.Orientation.LANDSCAPE);
          } catch (e) {
            hilog.warn(DOMAIN, TAG, 'setWindowOrientation skipped: %{public}s', JSON.stringify(e));
          }
          const sysBarProps: window.SystemBarProperties = {
            statusBarColor: '#00000000',
            navigationBarColor: '#00000000',
            statusBarContentColor: '#FFFFFF',
            navigationBarContentColor: '#FFFFFF'
          };
          win.setWindowSystemBarProperties(sysBarProps);
        } catch (e) {
          hilog.warn(DOMAIN, TAG, 'window config skipped: %{public}s', JSON.stringify(e));
        }
      });
    });
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'onBackground');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'onDestroy');
    VirtualScreenManager.getInstance().stop();
  }
}
