import { AppConfig } from '../common/Constants';
import { NavUtil } from '../common/NavUtil';
import { EmptyView } from '../components/EmptyView';
import { ErrorView } from '../components/ErrorView';
import { ListFooter } from '../components/ListFooter';
import { LoadingView } from '../components/LoadingView';
import { MyHouseRecord, PageResult, TagName } from '../models/ApiTypes';
import { HouseApi } from '../services/HouseApi';
import { router } from '@kit.ArkUI';

const PAGE_SIZE: number = 10;

@Entry
@Component
struct MyHousesPage {
  @State records: MyHouseRecord[] = [];
  @State loading: boolean = true;
  @State refreshing: boolean = false;
  @State loadingMore: boolean = false;
  @State hasMore: boolean = true;
  @State loadError: string = '';
  private page: number = 1;

  onPageShow(): void {
    this.load(true);
  }

  private finish(): void {
    this.loading = false;
    this.refreshing = false;
    this.loadingMore = false;
  }

  private load(reset: boolean): void {
    if (reset) {
      this.page = 1;
      this.hasMore = true;
    } else {
      this.loadingMore = true;
    }
    if (this.records.length === 0) {
      this.loading = true;
    }
    this.loadError = '';
    HouseApi.myHouses(this.page, PAGE_SIZE).then((res: PageResult<MyHouseRecord>) => {
      if (this.page === 1) {
        this.records = res.records;
      } else {
        this.records = this.records.concat(res.records);
      }
      this.hasMore = this.records.length < res.total && res.records.length > 0;
      this.finish();
    }).catch((e: Error) => {
      this.finish();
      if (this.records.length === 0) {
        this.loadError = e.message;
      } else {
        this.getUIContext().getPromptAction().showToast({ message: e.message });
      }
    });
  }

  private loadMore(): void {
    if (this.loading || this.refreshing || this.loadingMore || !this.hasMore) {
      return;
    }
    this.page += 1;
    this.load(false);
  }

  private onRefresh(): void {
    this.refreshing = true;
    this.load(true);
  }

  private edit(record: MyHouseRecord): void {
    router.pushUrl({
      url: 'pages/PublishHousePage',
      params: {
        houseId: record.id,
        houseTitle: record.houseTitle,
        address: record.address,
        rentArea: record.rentArea,
        areaValue: record.areaValue,
        rentPrice: record.rentPrice,
        paymentType: record.paymentType,
        tags: record.tags.map((t: TagName): string => t.name),
        housePicture: record.housePicture,
        provinceCode: record.provinceCode,
        cityCode: record.cityCode,
        districtCode: record.districtCode
      }
    });
  }

  private delist(record: MyHouseRecord): void {
    this.getUIContext().showAlertDialog({
      message: `确定下架「${record.houseTitle}」吗？`,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确定下架',
        fontColor: AppConfig.WARN,
        action: () => {
          HouseApi.delist(record.id).then(() => {
            this.getUIContext().getPromptAction().showToast({ message: '已下架' });
            this.load(true);
          }).catch((e: Error) => {
            this.getUIContext().getPromptAction().showToast({ message: e.message });
          });
        }
      }
    });
  }

  private statusText(status: string): string {
    if (status === 'onsale') {
      return '出租中';
    }
    if (status === 'off') {
      return '已下架';
    }
    return status;
  }

  build() {
    Column() {
      Row() {
        Row({ space: 8 }) {
          SymbolGlyph($r('sys.symbol.chevron_left'))
            .fontSize(22)
            .fontColor([AppConfig.TEXT_MAIN])
            .onClick(() => {
              this.getUIContext().getRouter().back();
            })
          Text('我的发布')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppConfig.TEXT_MAIN)
        }
        Blank()
        SymbolGlyph($r('sys.symbol.plus'))
          .fontSize(22)
          .fontColor([AppConfig.PRIMARY])
          .onClick(() => {
            NavUtil.go('pages/PublishHousePage');
          })
      }
      .width('100%')
      .height(52)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)

      if (this.loading && this.records.length === 0) {
        LoadingView()
      } else {
        Refresh({ refreshing: $$this.refreshing }) {
          List({ space: 10 }) {
            if (this.records.length === 0) {
              ListItem() {
                if (this.loadError !== '') {
                  ErrorView({
                    hint: this.loadError,
                    onRetry: () => {
                      this.load(true);
                    }
                  })
                } else {
                  EmptyView({ hint: '您还没有发布过房源' })
                }
              }
            } else {
              ForEach(this.records, (record: MyHouseRecord) => {
                ListItem() {
                  Column({ space: 10 }) {
                    Row({ space: 10 }) {
                      Image(AppConfig.asset(record.housePicture.length > 0 ? record.housePicture[0] : ''))
                        .width(90)
                        .height(66)
                        .borderRadius(8)
                        .objectFit(ImageFit.Cover)
                      Column({ space: 4 }) {
                        Text(record.houseTitle)
                          .fontSize(14)
                          .fontWeight(FontWeight.Medium)
                          .fontColor(AppConfig.TEXT_MAIN)
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                        Text(record.address)
                          .fontSize(12)
                          .fontColor(AppConfig.TEXT_SUB)
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                        Text(`${record.rentArea} · ${record.paymentType}`)
                          .fontSize(11)
                          .fontColor(AppConfig.TEXT_SUB)
                      }
                      .alignItems(HorizontalAlign.Start)
                      .layoutWeight(1)
                      Text(this.statusText(record.status))
                        .fontSize(11)
                        .fontColor(record.status === 'onsale' ? AppConfig.PRIMARY : AppConfig.TEXT_SUB)
                        .backgroundColor(record.status === 'onsale' ? AppConfig.PRIMARY_LIGHT : AppConfig.BG_PAGE)
                        .borderRadius(4)
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    }
                    .width('100%')

                    Row() {
                      Text(record.rentPriceListing)
                        .fontSize(15)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(AppConfig.PRIMARY)
                      Blank()
                      Text('编辑')
                        .fontSize(12)
                        .fontColor(AppConfig.PRIMARY)
                        .padding({ left: 12, right: 12, top: 5, bottom: 5 })
                        .border({ width: 1, color: AppConfig.PRIMARY })
                        .borderRadius(14)
                        .onClick(() => {
                          this.edit(record);
                        })
                      Text('下架')
                        .fontSize(12)
                        .fontColor(AppConfig.WARN)
                        .padding({ left: 12, right: 12, top: 5, bottom: 5 })
                        .border({ width: 1, color: AppConfig.WARN })
                        .borderRadius(14)
                        .margin({ left: 8 })
                        .onClick(() => {
                          this.delist(record);
                        })
                    }
                    .width('100%')
                  }
                  .padding(12)
                  .backgroundColor(Color.White)
                  .borderRadius(12)
                }
              }, (record: MyHouseRecord) => `${record.id}-${record.status}`)
              ListItem() {
                ListFooter({ loading: this.loadingMore, hasMore: this.hasMore })
              }
            }
          }
          .width('100%')
          .height('100%')
          .padding(12)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .onReachEnd(() => {
            this.loadMore();
          })
        }
        .layoutWeight(1)
        .onRefreshing(() => {
          this.onRefresh();
        })
      }
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
  }
}
