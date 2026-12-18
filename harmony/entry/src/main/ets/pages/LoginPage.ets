import { AppConfig } from '../common/Constants';
import { Session } from '../common/Session';
import { UserInfo, TokenResult } from '../models/ApiTypes';
import { UserApi } from '../services/UserApi';
import { router } from '@kit.ArkUI';

@Entry
@Component
struct LoginPage {
  @State phone: string = '';
  @State code: string = '';
  @State seconds: number = 0;
  @State submitting: boolean = false;
  private timer: number = -1;

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private startCountdown(): void {
    this.seconds = 60;
    this.timer = setInterval(() => {
      this.seconds -= 1;
      if (this.seconds <= 0) {
        clearInterval(this.timer);
        this.timer = -1;
        this.seconds = 0;
      }
    }, 1000);
  }

  private sendCode(): void {
    if (this.phone.length !== 11) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入11位手机号' });
      return;
    }
    UserApi.sendSmsCode(this.phone).then((code: string) => {
      this.getUIContext().getPromptAction().showToast({ message: `验证码已发送: ${code}` });
      this.startCountdown();
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private doLogin(): void {
    if (this.phone.length !== 11) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入11位手机号' });
      return;
    }
    if (this.code.length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入验证码' });
      return;
    }
    this.submitting = true;
    UserApi.login(this.phone, this.code).then((res: TokenResult): Promise<UserInfo> => {
      Session.setToken(res.token);
      return UserApi.getUserInfo();
    }).then((user: UserInfo) => {
      Session.setUser(user);
      this.submitting = false;
      this.getUIContext().getPromptAction().showToast({ message: '登录成功' });
      router.back();
    }).catch((e: Error) => {
      Session.clear(false);
      this.submitting = false;
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  build() {
    Column({ space: 24 }) {
      Row() {
        SymbolGlyph($r('sys.symbol.chevron_left'))
          .fontSize(22)
          .fontColor([AppConfig.TEXT_MAIN])
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
        Blank()
      }
      .width('100%')
      .height(44)

      Text('硅谷租房')
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppConfig.PRIMARY)
        .margin({ top: 40 })

      TextInput({ placeholder: '请输入手机号' })
        .type(InputType.PhoneNumber)
        .maxLength(11)
        .height(48)
        .fontSize(15)
        .backgroundColor(Color.White)
        .borderRadius(10)
        .onChange((v: string) => {
          this.phone = v;
        })

      Row({ space: 10 }) {
        TextInput({ placeholder: '请输入验证码' })
          .type(InputType.Number)
          .maxLength(6)
          .height(48)
          .fontSize(15)
          .backgroundColor(Color.White)
          .borderRadius(10)
          .layoutWeight(1)
          .onChange((v: string) => {
            this.code = v;
          })
        Text(this.seconds > 0 ? `${this.seconds}s后重发` : '获取验证码')
          .fontSize(13)
          .fontColor(this.seconds > 0 ? AppConfig.TEXT_SUB : AppConfig.PRIMARY)
          .height(48)
          .padding({ left: 14, right: 14 })
          .backgroundColor(Color.White)
          .borderRadius(10)
          .onClick(() => {
            if (this.seconds === 0) {
              this.sendCode();
            }
          })
      }
      .width('100%')

      Button(this.submitting ? '登录中...' : '登录 / 注册')
        .width('100%')
        .height(48)
        .fontSize(16)
        .backgroundColor(AppConfig.PRIMARY)
        .margin({ top: 12 })
        .onClick(() => {
          this.doLogin();
        })
    }
    .padding({ left: 24, right: 24 })
    .width('100%')
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
  }
}
