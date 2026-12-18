import { AppConfig } from '../../common/Constants';
import { NavUtil } from '../../common/NavUtil';
import { Session } from '../../common/Session';
import { FavoriteStore } from '../../common/FavoriteStore';
import { UserInfo } from '../../models/ApiTypes';

@Component
export struct MinePage {
  @StorageProp('token') @Watch('onTokenChange') token: string = '';
  @StorageProp('userInfo') userInfo: UserInfo = { id: 0, nickname: '', avatar: '' };

  private onTokenChange(): void {
    if (this.token === '') {
      this.userInfo = { id: 0, nickname: '', avatar: '' };
    }
  }

  private displayName(): string {
    if (this.token === '') {
      return '未登录用户';
    }
    return this.userInfo.nickname !== '' ? this.userInfo.nickname : '用户';
  }

  private logout(): void {
    this.getUIContext().showAlertDialog({
      message: '确定要退出登录吗？',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '退出',
        fontColor: AppConfig.WARN,
        action: () => {
          Session.clear(false);
          FavoriteStore.clear();
          this.getUIContext().getPromptAction().showToast({ message: '已退出登录' });
        }
      }
    });
  }

  @Builder
  menuRow(label: string, icon: Resource, url: string) {
    Row({ space: 12 }) {
      SymbolGlyph(icon)
        .fontSize(20)
        .fontColor([AppConfig.PRIMARY])
      Text(label)
        .fontSize(14)
        .fontColor(AppConfig.TEXT_MAIN)
        .layoutWeight(1)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(14)
        .fontColor(['#cccccc'])
    }
    .height(52)
    .padding({ left: 16, right: 16 })
    .backgroundColor(Color.White)
    .borderRadius(12)
    .onClick(() => {
      if (!NavUtil.requireLogin(this.getUIContext())) {
        return;
      }
      NavUtil.go(url);
    })
  }

  build() {
    Scroll() {
      Column() {
        Column({ space: 10 }) {
          if (this.userInfo.avatar !== '') {
            Image(AppConfig.asset(this.userInfo.avatar))
              .width(68)
              .height(68)
              .borderRadius(34)
              .objectFit(ImageFit.Cover)
              .backgroundColor('#ffffff')
          } else {
            Column() {
              SymbolGlyph($r('sys.symbol.person'))
                .fontSize(38)
                .fontColor([AppConfig.PRIMARY])
            }
            .width(68)
            .height(68)
            .borderRadius(34)
            .backgroundColor(Color.White)
            .justifyContent(FlexAlign.Center)
          }
          Text(this.displayName())
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
        }
        .width('100%')
        .padding({ top: 40, bottom: 30 })
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(AppConfig.PRIMARY)

        Column({ space: 12 }) {
          if (this.token === '') {
            Button('登录 / 注册')
              .width('86%')
              .height(46)
              .fontSize(16)
              .backgroundColor(AppConfig.PRIMARY)
              .margin({ top: 20 })
              .onClick(() => {
                NavUtil.go('pages/LoginPage');
              })
            Text('登录后即可预约看房、发布房源')
              .fontSize(12)
              .fontColor(AppConfig.TEXT_SUB)
          } else {
            this.menuRow('我的预约', $r('sys.symbol.calendar'), 'pages/ReservationListPage')
            this.menuRow('我的收藏', $r('sys.symbol.heart'), 'pages/FavoritesPage')
            this.menuRow('浏览历史', $r('sys.symbol.doc_plaintext'), 'pages/BrowseHistoryPage')
            this.menuRow('我的发布', $r('sys.symbol.house'), 'pages/MyHousesPage')
            Button('退出登录')
              .width('100%')
              .height(44)
              .fontSize(15)
              .fontColor(AppConfig.WARN)
              .backgroundColor(Color.White)
              .borderRadius(12)
              .margin({ top: 12 })
              .onClick(() => {
                this.logout();
              })
          }
        }
        .width('86%')
        .margin({ top: 16 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
