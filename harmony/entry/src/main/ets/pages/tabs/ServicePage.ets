import { AppConfig } from '../../common/Constants';
import { NavUtil } from '../../common/NavUtil';

interface ServiceEntry {
  label: string;
  icon: Resource;
  target: string;
  needLogin: boolean;
  toastMsg: string;
}

@Component
export struct ServicePage {
  private entries: ServiceEntry[] = [
    {
      label: '我的预约',
      icon: $r('sys.symbol.calendar'),
      target: 'pages/ReservationListPage',
      needLogin: true,
      toastMsg: ''
    },
    {
      label: '我的收藏',
      icon: $r('sys.symbol.heart'),
      target: 'pages/FavoritesPage',
      needLogin: true,
      toastMsg: ''
    },
    {
      label: '浏览历史',
      icon: $r('sys.symbol.doc_plaintext'),
      target: 'pages/BrowseHistoryPage',
      needLogin: true,
      toastMsg: ''
    },
    {
      label: '我的发布',
      icon: $r('sys.symbol.house'),
      target: 'pages/MyHousesPage',
      needLogin: true,
      toastMsg: ''
    },
    {
      label: '客服电话',
      icon: $r('sys.symbol.message'),
      target: '',
      needLogin: false,
      toastMsg: '客服热线: 400-800-9000'
    },
    {
      label: '关于我们',
      icon: $r('sys.symbol.person'),
      target: '',
      needLogin: false,
      toastMsg: '硅谷租房 v1.0.0'
    }
  ];

  private onEntry(entry: ServiceEntry): void {
    if (entry.needLogin && !NavUtil.requireLogin(this.getUIContext())) {
      return;
    }
    if (entry.target === '') {
      this.getUIContext().getPromptAction().showToast({ message: entry.toastMsg });
    } else {
      NavUtil.go(entry.target);
    }
  }

  build() {
    Column() {
      Text('服务')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppConfig.TEXT_MAIN)
        .width('100%')
        .padding({ left: 16, top: 16, bottom: 12 })

      Grid() {
        ForEach(this.entries, (entry: ServiceEntry) => {
          GridItem() {
            Column({ space: 10 }) {
              Column() {
                SymbolGlyph(entry.icon)
                  .fontSize(26)
                  .fontColor([AppConfig.PRIMARY])
              }
              .width(52)
              .height(52)
              .borderRadius(26)
              .backgroundColor(AppConfig.PRIMARY_LIGHT)
              .justifyContent(FlexAlign.Center)
              Text(entry.label)
                .fontSize(13)
                .fontColor(AppConfig.TEXT_MAIN)
            }
            .width('100%')
            .padding({ top: 18, bottom: 18 })
            .backgroundColor(Color.White)
            .borderRadius(12)
            .onClick(() => {
              this.onEntry(entry);
            })
          }
        }, (entry: ServiceEntry) => entry.label)
      }
      .columnsTemplate('1fr 1fr')
      .rowsGap(12)
      .columnsGap(12)
      .height(300)
      .padding({ left: 12, right: 12 })
      .width('100%')
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
    .alignItems(HorizontalAlign.Start)
  }
}
