import { AppConfig } from '../common/Constants';
import { EmptyView } from '../components/EmptyView';
import { LoadingView } from '../components/LoadingView';
import { StatusBadge } from '../components/StatusBadge';
import { ReservationItem } from '../models/ApiTypes';
import { ReservationApi } from '../services/ReservationApi';
import { NavUtil } from '../common/NavUtil';

@Entry
@Component
struct ReservationListPage {
  @State items: ReservationItem[] = [];
  @State loading: boolean = true;

  aboutToAppear(): void {
    this.load();
  }

  private load(): void {
    this.loading = true;
    ReservationApi.history().then((list: ReservationItem[]) => {
      this.items = list;
      this.loading = false;
    }).catch((e: Error) => {
      this.loading = false;
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private canCancel(status: string): boolean {
    return status === 'pending' || status === 'confirmed';
  }

  private cancel(item: ReservationItem): void {
    this.getUIContext().showAlertDialog({
      message: '确定要取消该预约吗？',
      primaryButton: {
        value: '再想想',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确定取消',
        fontColor: AppConfig.WARN,
        action: () => {
          ReservationApi.updateStatus(Number(item.id), 'cancelled').then(() => {
            this.getUIContext().getPromptAction().showToast({ message: '已取消预约' });
            this.load();
          }).catch((e: Error) => {
            this.getUIContext().getPromptAction().showToast({ message: e.message });
          });
        }
      }
    });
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
        Text('我的预约')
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
        if (this.items.length === 0) {
          EmptyView({ hint: '暂无预约记录' })
        } else {
          List({ space: 10 }) {
            ForEach(this.items, (item: ReservationItem) => {
              ListItem() {
                Column({ space: 10 }) {
                  Row({ space: 10 }) {
                    Image(AppConfig.asset(item.img))
                      .width(84)
                      .height(62)
                      .borderRadius(8)
                      .objectFit(ImageFit.Cover)
                    Column({ space: 4 }) {
                      Text(item.title)
                        .fontSize(14)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(AppConfig.TEXT_MAIN)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(item.subTitle)
                        .fontSize(12)
                        .fontColor(AppConfig.TEXT_SUB)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(`看房时间: ${item.date}`)
                        .fontSize(12)
                        .fontColor(AppConfig.TEXT_SUB)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)
                    StatusBadge({ status: item.status })
                  }
                  .width('100%')

                  Row() {
                    Text(item.rentPrice)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(AppConfig.PRIMARY)
                    Blank()
                    if (this.canCancel(item.status)) {
                      Text('取消预约')
                        .fontSize(12)
                        .fontColor(AppConfig.WARN)
                        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                        .border({ width: 1, color: AppConfig.WARN })
                        .borderRadius(14)
                        .onClick(() => {
                          this.cancel(item);
                        })
                    } else if (item.status === 'cancelled') {
                      Text('已取消')
                        .fontSize(12)
                        .fontColor(AppConfig.TEXT_SUB)
                    }
                  }
                  .width('100%')
                }
                .padding(12)
                .backgroundColor(Color.White)
                .borderRadius(12)
                .onClick(() => {
                  NavUtil.goDetail(item.houseId);
                })
              }
            }, (item: ReservationItem) => `${item.id}-${item.status}`)
          }
          .layoutWeight(1)
          .padding(12)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }
      }
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
  }
}
