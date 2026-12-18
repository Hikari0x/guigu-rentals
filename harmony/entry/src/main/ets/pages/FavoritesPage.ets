import { AppConfig } from '../common/Constants';
import { NavUtil } from '../common/NavUtil';
import { FavoriteStore } from '../common/FavoriteStore';
import { EmptyView } from '../components/EmptyView';
import { ErrorView } from '../components/ErrorView';
import { ListFooter } from '../components/ListFooter';
import { LoadingView } from '../components/LoadingView';
import { RoomCardView } from '../components/RoomCardView';
import { RoomCard, PageResult } from '../models/ApiTypes';
import { FavoriteApi } from '../services/FavoriteApi';

const PAGE_SIZE: number = 10;

@Entry
@Component
struct FavoritesPage {
  @State cards: RoomCard[] = [];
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
    if (this.cards.length === 0) {
      this.loading = true;
    }
    this.loadError = '';
    FavoriteApi.favorites(this.page, PAGE_SIZE).then((res: PageResult<RoomCard>) => {
      if (this.page === 1) {
        this.cards = res.records;
      } else {
        this.cards = this.cards.concat(res.records);
      }
      this.hasMore = this.cards.length < res.total && res.records.length > 0;
      this.finish();
    }).catch((e: Error) => {
      this.finish();
      if (this.cards.length === 0) {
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

  private remove(card: RoomCard): void {
    FavoriteApi.remove(card.id).then(() => {
      FavoriteStore.markRemoved(card.id);
      this.cards = this.cards.filter((item: RoomCard): boolean => item.id !== card.id);
      this.getUIContext().getPromptAction().showToast({ message: '已取消收藏' });
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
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
        Text('我的收藏')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppConfig.TEXT_MAIN)
      }
      .width('100%')
      .height(52)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)

      if (this.loading && this.cards.length === 0) {
        LoadingView()
      } else {
        Refresh({ refreshing: $$this.refreshing }) {
          List({ space: 10 }) {
            if (this.cards.length === 0) {
              ListItem() {
                if (this.loadError !== '') {
                  ErrorView({
                    hint: this.loadError,
                    onRetry: () => {
                      this.load(true);
                    }
                  })
                } else {
                  EmptyView({ hint: '暂无收藏房源' })
                }
              }
            } else {
              ForEach(this.cards, (card: RoomCard) => {
                ListItem() {
                  Column({ space: 8 }) {
                    RoomCardView({ card: card })
                      .onClick(() => {
                        NavUtil.goDetail(card.id);
                      })
                    Text('取消收藏')
                      .fontSize(12)
                      .fontColor(AppConfig.TEXT_SUB)
                      .alignSelf(ItemAlign.End)
                      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                      .border({ width: 1, color: '#dddddd' })
                      .borderRadius(12)
                      .onClick(() => {
                        this.remove(card);
                      })
                  }
                  .padding(2)
                }
              }, (card: RoomCard) => card.id)
              ListItem() {
                ListFooter({ loading: this.loadingMore, hasMore: this.hasMore })
              }
            }
          }
          .width('100%')
          .height('100%')
          .padding({ left: 12, right: 12, top: 12 })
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
