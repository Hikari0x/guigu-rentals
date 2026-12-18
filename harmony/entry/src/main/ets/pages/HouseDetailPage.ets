import { AppConfig } from '../common/Constants';
import { NavUtil } from '../common/NavUtil';
import { LoadingView } from '../components/LoadingView';
import {
  RoomDetail, SpacePic, MetaItem, DiscountItem, HouseholdGroup, HouseholdItemEntry,
  SupportItem, RoommateItem, FavoriteStatus
} from '../models/ApiTypes';
import { HouseApi } from '../services/HouseApi';
import { FavoriteApi } from '../services/FavoriteApi';
import { FavoriteStore } from '../common/FavoriteStore';
import { router } from '@kit.ArkUI';

interface DetailParams {
  id: string;
}

const EMPTY_DETAIL: RoomDetail = {
  id: '',
  housePicture: [],
  rentPrice: ''
};

const RENT_TERM_LABELS: string[] = [
  'checkInTime', 'term', 'seeTime', 'year', 'renovation', 'grounding', 'heating', 'green', 'protection', 'house'
];

@Entry
@Component
struct HouseDetailPage {
  @State detail: RoomDetail = EMPTY_DETAIL;
  @State loading: boolean = true;
  @State favorited: boolean = false;
  private houseId: string = '';

  aboutToAppear(): void {
    const raw: Object | undefined = router.getParams();
    if (raw !== undefined && raw !== null) {
      const p = raw as DetailParams;
      this.houseId = p.id;
    }
    if (this.houseId === '') {
      this.loading = false;
      this.getUIContext().getPromptAction().showToast({ message: '缺少房源参数' });
      return;
    }
    this.loadDetail();
    if (NavUtil.isLoggedIn()) {
      FavoriteApi.recordBrowse(this.houseId).catch((e: Error) => {
      });
      this.favorited = FavoriteStore.isFavorited(this.houseId);
      FavoriteStore.ensureLoaded().then(() => {
        this.favorited = FavoriteStore.isFavorited(this.houseId);
      }).catch((e: Error) => {
      });
    }
  }

  private loadDetail(): void {
    HouseApi.detail(this.houseId).then((d: RoomDetail) => {
      this.detail = d;
      this.loading = false;
    }).catch((e: Error) => {
      this.loading = false;
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private allPics(): string[] {
    const pics: string[] = [];
    this.detail.housePicture.forEach((sp: SpacePic) => {
      sp.picList.forEach((pic: string) => {
        pics.push(pic);
      });
    });
    return pics;
  }

  private termValue(key: string): string {
    if (this.detail.rentTerm === undefined) {
      return '';
    }
    const v: string | undefined = this.detail.rentTerm[key];
    return v ?? '';
  }

  private toggleFavorite(): void {
    if (!NavUtil.requireLogin(this.getUIContext())) {
      return;
    }
    FavoriteApi.toggle(this.houseId).then((res: FavoriteStatus) => {
      this.favorited = res.favorited;
      FavoriteStore.mark(this.houseId, res.favorited);
      this.getUIContext().getPromptAction()
        .showToast({ message: res.favorited ? '已加入收藏' : '已取消收藏' });
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private goBooking(): void {
    if (!NavUtil.requireLogin(this.getUIContext())) {
      return;
    }
    router.pushUrl({
      url: 'pages/BookingPage',
      params: { houseId: this.houseId, title: this.detail.id, price: this.detail.rentPrice ?? '' }
    });
  }

  @Builder
  sectionTitle(label: string) {
    Text(label)
      .fontSize(16)
      .fontWeight(FontWeight.Bold)
      .fontColor(AppConfig.TEXT_MAIN)
      .padding({ top: 16, bottom: 8 })
  }

  @Builder
  metaItem(item: MetaItem) {
    Row() {
      Text(item.name)
        .fontSize(12)
        .fontColor(AppConfig.TEXT_SUB)
      Blank()
      Text(item.desc)
        .fontSize(12)
        .fontColor(AppConfig.TEXT_MAIN)
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  discountItem(item: DiscountItem) {
    Row({ space: 8 }) {
      Image(AppConfig.asset(item.image))
        .width(56)
        .height(56)
        .borderRadius(8)
        .objectFit(ImageFit.Cover)
      Column({ space: 4 }) {
        Text(item.txt)
          .fontSize(13)
          .fontColor(AppConfig.TEXT_MAIN)
          .layoutWeight(1)
        if (item.tagTxt !== '') {
          Text(item.tagTxt)
            .fontSize(10)
            .fontColor('#d15a74')
            .backgroundColor('#ffe8ec')
            .borderRadius(4)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  householdGroup(group: HouseholdGroup) {
    Column({ space: 6 }) {
      Text(group.name)
        .fontSize(13)
        .fontColor(AppConfig.TEXT_SUB)
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(group.itemList, (item: HouseholdItemEntry) => {
          Column({ space: 4 }) {
            Image(AppConfig.asset(item.icon))
              .width(34)
              .height(34)
              .objectFit(ImageFit.Cover)
            Text(item.value)
              .fontSize(11)
              .fontColor(AppConfig.TEXT_MAIN)
          }
          .width('25%')
          .padding({ top: 6, bottom: 6 })
        }, (item: HouseholdItemEntry) => `${group.name}-${item.value}`)
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  supportItem(item: SupportItem) {
    Column({ space: 4 }) {
      Image(AppConfig.asset(item.image))
        .width(40)
        .height(40)
        .objectFit(ImageFit.Cover)
      Text(item.title)
        .fontSize(12)
        .fontColor(AppConfig.TEXT_MAIN)
        .maxLines(1)
      Text(item.subTitle)
        .fontSize(10)
        .fontColor(AppConfig.TEXT_SUB)
        .maxLines(1)
    }
    .width('25%')
  }

  @Builder
  roommateItem(item: RoommateItem) {
    Row({ space: 8 }) {
      Image(AppConfig.asset(item.image))
        .width(40)
        .height(40)
        .borderRadius(20)
        .objectFit(ImageFit.Cover)
      Column({ space: 2 }) {
        Text(item.title)
          .fontSize(13)
          .fontColor(AppConfig.TEXT_MAIN)
        Text(item.userTag)
          .fontSize(11)
          .fontColor(AppConfig.TEXT_SUB)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        SymbolGlyph($r('sys.symbol.chevron_left'))
          .fontSize(22)
          .fontColor([AppConfig.TEXT_MAIN])
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
        Text('房源详情')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppConfig.TEXT_MAIN)
      }
      .width('100%')
      .height(52)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)

      if (this.loading) {
        LoadingView()
      } else {
        Scroll() {
          Column() {
            Swiper() {
              ForEach(this.allPics(), (pic: string) => {
                Image(AppConfig.asset(pic))
                  .width('100%')
                  .height('100%')
                  .objectFit(ImageFit.Cover)
              }, (pic: string) => pic)
            }
            .height(240)
            .indicator(true)

            Column({ space: 6 }) {
              Row({ space: 6 }) {
                Text(this.detail.rentPrice ?? '')
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppConfig.PRIMARY)
                Text(this.termValue('term'))
                  .fontSize(12)
                  .fontColor(AppConfig.TEXT_SUB)
                  .padding({ top: 4 })
              }
              .alignItems(VerticalAlign.Bottom)
              if (this.detail.distance_info !== undefined) {
                Text(`${this.detail.distance_info.name} · ${this.detail.distance_info.line} · ${this.detail.distance_info.distance}`)
                  .fontSize(12)
                  .fontColor(AppConfig.TEXT_SUB)
              }
            }
            .width('100%')
            .padding(16)
            .alignItems(HorizontalAlign.Start)
            .backgroundColor(Color.White)

            Column() {
              this.sectionTitle('房源信息')
              ForEach(this.detail.metaInfo ?? [], (item: MetaItem) => {
                this.metaItem(item)
              }, (item: MetaItem) => item.name)
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
            .backgroundColor(Color.White)
            .alignItems(HorizontalAlign.Start)

            Column() {
              this.sectionTitle('租约说明')
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(RENT_TERM_LABELS, (key: string) => {
                  if (this.termValue(key) !== '') {
                    Text(this.termValue(key))
                      .fontSize(11)
                      .fontColor(AppConfig.TEXT_MAIN)
                      .backgroundColor(AppConfig.BG_PAGE)
                      .borderRadius(6)
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                      .margin(4)
                  }
                }, (key: string) => key)
              }
              .width('100%')
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
            .backgroundColor(Color.White)
            .alignItems(HorizontalAlign.Start)

            if (this.detail.discounts !== undefined && this.detail.discounts.length > 0) {
              Column() {
                this.sectionTitle('费用优惠')
                ForEach(this.detail.discounts, (item: DiscountItem) => {
                  this.discountItem(item)
                }, (item: DiscountItem) => item.txt)
              }
              .width('100%')
              .padding({ left: 16, right: 16 })
              .backgroundColor(Color.White)
              .alignItems(HorizontalAlign.Start)
            }

            if (this.detail.householdItem !== undefined && this.detail.householdItem.length > 0) {
              Column() {
                this.sectionTitle('房屋配套')
                ForEach(this.detail.householdItem, (group: HouseholdGroup) => {
                  this.householdGroup(group)
                }, (group: HouseholdGroup) => group.name)
              }
              .width('100%')
              .padding({ left: 16, right: 16 })
              .backgroundColor(Color.White)
              .alignItems(HorizontalAlign.Start)
            }

            if (this.detail.support !== undefined && this.detail.support.length > 0) {
              Column() {
                this.sectionTitle('服务支持')
                Row() {
                  ForEach(this.detail.support, (item: SupportItem) => {
                    this.supportItem(item)
                  }, (item: SupportItem) => item.title)
                }
                .width('100%')
              }
              .width('100%')
              .padding({ left: 16, right: 16 })
              .backgroundColor(Color.White)
              .alignItems(HorizontalAlign.Start)
            }

            if (this.detail.rentInfo !== undefined && this.detail.rentInfo.length > 0) {
              Column() {
                this.sectionTitle('室友信息')
                ForEach(this.detail.rentInfo, (item: RoommateItem) => {
                  this.roommateItem(item)
                }, (item: RoommateItem) => item.title)
              }
              .width('100%')
              .padding({ left: 16, right: 16, bottom: 16 })
              .backgroundColor(Color.White)
              .alignItems(HorizontalAlign.Start)
            }
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        Row({ space: 12 }) {
          Column({ space: 2 }) {
            SymbolGlyph(this.favorited ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'))
              .fontSize(22)
              .fontColor([this.favorited ? AppConfig.WARN : AppConfig.TEXT_SUB])
            Text(this.favorited ? '已收藏' : '收藏')
              .fontSize(10)
              .fontColor(AppConfig.TEXT_SUB)
          }
          .onClick(() => {
            this.toggleFavorite();
          })

          Button('立即预约')
            .layoutWeight(1)
            .height(44)
            .fontSize(16)
            .backgroundColor(AppConfig.PRIMARY)
            .onClick(() => {
              this.goBooking();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 10, bottom: 10 })
        .backgroundColor(Color.White)
      }
    }
    .height('100%')
    .backgroundColor(Color.White)
  }
}
