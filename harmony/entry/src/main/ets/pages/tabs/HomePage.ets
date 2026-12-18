import { AppConfig } from '../../common/Constants';
import { NavUtil } from '../../common/NavUtil';
import { LoadingView } from '../../components/LoadingView';
import { HomeData, NavItem, TileItem, PlanItem, BannerItem } from '../../models/ApiTypes';
import { PagesApi } from '../../services/PagesApi';

@Component
export struct HomePage {
  @State homeData: HomeData = {
    bannerList: [],
    navList: [],
    tileList: [],
    planList: [],
    adPicture: ''
  };
  @State loading: boolean = true;
  onGoFind: () => void = () => {
  };

  aboutToAppear(): void {
    PagesApi.homeInfo().then((d: HomeData) => {
      this.homeData = d;
      this.loading = false;
    }).catch((e: Error) => {
      this.loading = false;
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private onNavTap(item: NavItem): void {
    if (item.title.includes('发布')) {
      if (NavUtil.requireLogin(this.getUIContext())) {
        NavUtil.go('pages/PublishHousePage');
      }
      return;
    }
    if (item.title.includes('预约')) {
      if (NavUtil.requireLogin(this.getUIContext())) {
        NavUtil.go('pages/ReservationListPage');
      }
      return;
    }
    this.onGoFind();
  }

  build() {
    Column() {
      Row() {
        Text('硅谷租房')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
        Blank()
        SymbolGlyph($r('sys.symbol.house_fill'))
          .fontSize(20)
          .fontColor([Color.White])
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 14 })
      .backgroundColor(AppConfig.PRIMARY)

      if (this.loading) {
        LoadingView()
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.homeData.bannerList.length > 0) {
              Swiper() {
                ForEach(this.homeData.bannerList, (b: BannerItem) => {
                  Image(AppConfig.asset(b.imageURL))
                    .width('100%')
                    .height('100%')
                    .objectFit(ImageFit.Cover)
                }, (b: BannerItem) => `${b.id}`)
              }
              .autoPlay(true)
              .interval(3500)
              .indicator(true)
              .height(150)
              .borderRadius(10)
            }

            if (this.homeData.navList.length > 0) {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.homeData.navList, (item: NavItem) => {
                  Column({ space: 6 }) {
                    Image(AppConfig.asset(item.imageURL))
                      .width(44)
                      .height(44)
                      .borderRadius(22)
                      .objectFit(ImageFit.Cover)
                    Text(item.title)
                      .fontSize(12)
                      .fontColor(AppConfig.TEXT_MAIN)
                  }
                  .width('25%')
                  .padding({ top: 8, bottom: 8 })
                  .onClick(() => {
                    this.onNavTap(item);
                  })
                }, (item: NavItem) => `${item.id}`)
              }
              .width('100%')
              .backgroundColor(Color.White)
              .borderRadius(10)
            }

            if (this.homeData.tileList.length > 0) {
              Row({ space: 10 }) {
                ForEach(this.homeData.tileList, (t: TileItem) => {
                  Column({ space: 6 }) {
                    Image(AppConfig.asset(t.imageURL))
                      .width('100%')
                      .aspectRatio(1.8)
                      .objectFit(ImageFit.Cover)
                      .borderRadius(8)
                    Text(t.title)
                      .fontSize(12)
                      .fontColor(AppConfig.TEXT_MAIN)
                      .maxLines(1)
                  }
                  .layoutWeight(1)
                  .backgroundColor(Color.White)
                  .borderRadius(10)
                  .padding(8)
                  .onClick(() => {
                    this.onGoFind();
                  })
                }, (t: TileItem) => `${t.id}`)
              }
              .width('100%')
            }

            if (this.homeData.planList.length > 0) {
              Scroll() {
                Row({ space: 10 }) {
                  ForEach(this.homeData.planList, (p: PlanItem) => {
                    Image(AppConfig.asset(p.imageURL))
                      .width(180)
                      .aspectRatio(1.6)
                      .objectFit(ImageFit.Cover)
                      .borderRadius(10)
                  }, (p: PlanItem) => `${p.id}`)
                }
              }
              .scrollable(ScrollDirection.Horizontal)
              .width('100%')
              .scrollBar(BarState.Off)
            }

            if (this.homeData.adPicture !== '') {
              Image(AppConfig.asset(this.homeData.adPicture))
                .width('100%')
                .aspectRatio(3.5)
                .objectFit(ImageFit.Cover)
                .borderRadius(10)
            }
          }
          .padding(12)
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
  }
}
