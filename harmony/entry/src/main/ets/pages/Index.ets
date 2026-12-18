import { AppConfig } from '../common/Constants';
import { Session } from '../common/Session';
import { FavoriteStore } from '../common/FavoriteStore';
import { HomePage } from './tabs/HomePage';
import { FindHousePage } from './tabs/FindHousePage';
import { DiscoverPage } from './tabs/DiscoverPage';
import { ServicePage } from './tabs/ServicePage';
import { MinePage } from './tabs/MinePage';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  @StorageProp('token') @Watch('onTokenChange') token: string = '';
  @StorageProp('authExpiredAt') @Watch('onAuthExpired') expiredAt: number = 0;
  private lastExpiredAt: number = 0;

  aboutToAppear(): void {
    Session.init();
    this.lastExpiredAt = this.expiredAt;
    if (this.token !== '') {
      FavoriteStore.reload();
    }
  }

  private onTokenChange(): void {
    if (this.token === '') {
      FavoriteStore.clear();
    } else {
      FavoriteStore.reload();
    }
  }

  private onAuthExpired(): void {
    if (this.expiredAt === this.lastExpiredAt) {
      return;
    }
    this.lastExpiredAt = this.expiredAt;
    const state = this.getUIContext().getRouter().getState();
    if (state.name === 'LoginPage') {
      return;
    }
    this.getUIContext().getPromptAction().showToast({ message: '登录已过期，请重新登录' });
    this.getUIContext().getRouter().pushUrl({ url: 'pages/LoginPage' });
  }

  @Builder
  tabItem(index: number, icon: Resource, iconActive: Resource, label: string) {
    Column({ space: 3 }) {
      SymbolGlyph(this.currentIndex === index ? iconActive : icon)
        .fontSize(23)
        .fontColor([this.currentIndex === index ? AppConfig.PRIMARY : '#999999'])
      Text(label)
        .fontSize(11)
        .fontColor(this.currentIndex === index ? AppConfig.PRIMARY : '#999999')
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.currentIndex = index;
    })
  }

  build() {
    Column() {
      Tabs({ index: this.currentIndex, barPosition: BarPosition.End }) {
        TabContent() {
          HomePage({
            onGoFind: () => {
              this.currentIndex = 1;
            }
          })
        }
        TabContent() {
          FindHousePage()
        }
        TabContent() {
          DiscoverPage()
        }
        TabContent() {
          ServicePage()
        }
        TabContent() {
          MinePage()
        }
      }
      .barHeight(0)
      .scrollable(false)
      .layoutWeight(1)
      .onChange((index: number) => {
        this.currentIndex = index;
      })

      Divider()
        .color('#eeeeee')

      Row() {
        this.tabItem(0, $r('sys.symbol.house'), $r('sys.symbol.house_fill'), '首页')
        this.tabItem(1, $r('sys.symbol.magnifyingglass'), $r('sys.symbol.magnifyingglass'), '找房')
        this.tabItem(2, $r('sys.symbol.message'), $r('sys.symbol.message_fill'), '发现')
        this.tabItem(3, $r('sys.symbol.square_grid_2x2'), $r('sys.symbol.square_grid_2x2'), '服务')
        this.tabItem(4, $r('sys.symbol.person'), $r('sys.symbol.person_fill'), '我的')
      }
      .width('100%')
      .height(56)
      .backgroundColor(Color.White)
    }
    .height('100%')
  }
}
