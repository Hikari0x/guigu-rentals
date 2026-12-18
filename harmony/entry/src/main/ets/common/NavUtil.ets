import { router } from '@kit.ArkUI';
import { Session } from './Session';

export class NavUtil {
  static token(): string {
    return Session.token();
  }

  static isLoggedIn(): boolean {
    return Session.isLoggedIn();
  }

  static requireLogin(context: UIContext): boolean {
    if (NavUtil.isLoggedIn()) {
      return true;
    }
    context.getPromptAction().showToast({ message: '请先登录' });
    context.getRouter().pushUrl({ url: 'pages/LoginPage' });
    return false;
  }

  static go(url: string): void {
    router.pushUrl({ url: url });
  }

  static goDetail(houseId: string): void {
    router.pushUrl({ url: 'pages/HouseDetailPage', params: { id: houseId } });
  }
}
