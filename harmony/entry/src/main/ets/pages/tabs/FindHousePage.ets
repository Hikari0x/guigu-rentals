import { AppConfig } from '../../common/Constants';
import { NavUtil } from '../../common/NavUtil';
import { EmptyView } from '../../components/EmptyView';
import { ErrorView } from '../../components/ErrorView';
import { ListFooter } from '../../components/ListFooter';
import { LoadingView } from '../../components/LoadingView';
import { RoomCardView } from '../../components/RoomCardView';
import { Province, City, District, RoomCard, PageResult } from '../../models/ApiTypes';
import { HouseApi, HouseFilter } from '../../services/HouseApi';
import { RegionApi } from '../../services/RegionApi';

const PAGE_LIMIT: number = 10;

const PRICE_LABELS: string[] = ['价格不限', '1000元以下', '1000-2000元', '2000-3000元', '3000-5000元', '5000元以上'];
const PRICE_MIN: (number | undefined)[] = [undefined, undefined, 1000, 2000, 3000, 5000];
const PRICE_MAX: (number | undefined)[] = [undefined, 1000, 2000, 3000, 5000, undefined];

const PAY_LABELS: string[] = ['付款不限', '月付', '季付', '半年付', '年付'];

const SORT_LABELS: string[] = ['综合排序', '租金最低', '租金最高', '面积最大'];
const SORT_FIELDS: string[] = ['', 'price', 'price', 'area'];
const SORT_TYPES: string[] = ['', 'asc', 'desc', 'desc'];

class HouseDataSource implements IDataSource {
  private items: RoomCard[] = [];
  private listener: DataChangeListener | null = null;

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): RoomCard {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    this.listener = listener;
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.listener = null;
  }

  setData(items: RoomCard[]): void {
    this.items = items;
    this.notifyChange();
  }

  appendData(items: RoomCard[]): void {
    this.items = this.items.concat(items);
    this.notifyChange();
  }

  private notifyChange(): void {
    if (this.listener !== null) {
      this.listener.onDataReloaded();
    }
  }
}

@Component
export struct FindHousePage {
  @State keyword: string = '';
  @State loading: boolean = true;
  @State refreshing: boolean = false;
  @State loadingMore: boolean = false;
  @State loadError: string = '';
  @State total: number = 0;
  @State showFilter: boolean = false;
  @State priceIdx: number = 0;
  @State payIdx: number = 0;
  @State sortIdx: number = 0;
  @State provinces: Province[] = [];
  @State cities: City[] = [];
  @State districts: District[] = [];
  @State provNames: string[] = [];
  @State cityNames: string[] = [];
  @State distNames: string[] = [];
  @State provIdx: number = 0;
  @State cityIdx: number = 0;
  @State distIdx: number = 0;
  @State provinceName: string = '';
  @State cityName: string = '';
  @State districtName: string = '';
  dataSource: HouseDataSource = new HouseDataSource();
  private page: number = 1;
  private provinceCode: string = '';
  private cityCode: string = '';
  private districtCode: string = '';

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    this.page = 1;
    this.search(true);
  }

  private loadMore(): void {
    if (this.loading || this.refreshing || this.loadingMore) {
      return;
    }
    if (this.dataSource.totalCount() >= this.total) {
      return;
    }
    this.page += 1;
    this.search(false);
  }

  private onRefresh(): void {
    this.refreshing = true;
    this.search(true);
  }

  private search(reset: boolean): void {
    if (reset) {
      this.page = 1;
      this.loading = this.dataSource.totalCount() === 0;
    } else {
      this.loadingMore = true;
    }
    this.loadError = '';
    const filter: HouseFilter = {
      page: this.page,
      limit: PAGE_LIMIT,
      keyword: this.keyword,
      provinceCode: this.provinceCode,
      cityCode: this.cityCode,
      districtCode: this.districtCode,
      minRent: PRICE_MIN[this.priceIdx],
      maxRent: PRICE_MAX[this.priceIdx],
      paymentType: this.payIdx > 0 ? PAY_LABELS[this.payIdx] : '',
      orderBy: SORT_FIELDS[this.sortIdx],
      orderType: SORT_TYPES[this.sortIdx]
    };
    HouseApi.search(filter).then((res: PageResult<RoomCard>) => {
      if (reset) {
        this.dataSource.setData(res.records);
      } else {
        this.dataSource.appendData(res.records);
      }
      this.total = res.total;
      this.loading = false;
      this.loadingMore = false;
      this.refreshing = false;
    }).catch((e: Error) => {
      if (!reset) {
        this.page -= 1;
      }
      this.loading = false;
      this.loadingMore = false;
      this.refreshing = false;
      if (this.dataSource.totalCount() === 0) {
        this.loadError = e.message;
      } else {
        this.getUIContext().getPromptAction().showToast({ message: e.message });
      }
    });
  }

  private hasFilter(): boolean {
    return this.provinceName !== '' || this.priceIdx > 0 || this.payIdx > 0 || this.sortIdx > 0;
  }

  private filterSummary(): string {
    const parts: string[] = [];
    if (this.districtName !== '') {
      parts.push(this.districtName);
    } else if (this.cityName !== '') {
      parts.push(this.cityName);
    } else if (this.provinceName !== '') {
      parts.push(this.provinceName);
    }
    if (this.priceIdx > 0) {
      parts.push(PRICE_LABELS[this.priceIdx]);
    }
    if (this.payIdx > 0) {
      parts.push(PAY_LABELS[this.payIdx]);
    }
    if (this.sortIdx > 0) {
      parts.push(SORT_LABELS[this.sortIdx]);
    }
    if (parts.length === 0) {
      return '暂无筛选';
    }
    return parts.join(' · ');
  }

  private clearFilter(): void {
    this.priceIdx = 0;
    this.payIdx = 0;
    this.sortIdx = 0;
    this.provinceName = '';
    this.cityName = '';
    this.districtName = '';
    this.provinceCode = '';
    this.cityCode = '';
    this.districtCode = '';
    this.provIdx = 0;
    this.cityIdx = 0;
    this.distIdx = 0;
    this.reload();
  }

  private openFilter(): void {
    this.showFilter = true;
    if (this.provinces.length > 0) {
      return;
    }
    RegionApi.provinces().then((list: Province[]) => {
      this.provinces = list;
      this.provNames = list.map((p: Province): string => p.name);
      if (this.provinceCode !== '') {
        const idx: number = list.findIndex((p: Province): boolean => p.code === this.provinceCode);
        if (idx >= 0) {
          this.provIdx = idx;
        }
      }
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
    if (this.provinceCode !== '') {
      RegionApi.cities(this.provinceCode).then((list: City[]) => {
        this.cities = list;
        this.cityNames = list.map((c: City): string => c.name);
      }).catch((e: Error) => {
        this.getUIContext().getPromptAction().showToast({ message: e.message });
      });
    }
    if (this.cityCode !== '') {
      RegionApi.districts(this.cityCode).then((list: District[]) => {
        this.districts = list;
        this.distNames = list.map((d: District): string => d.name);
      }).catch((e: Error) => {
        this.getUIContext().getPromptAction().showToast({ message: e.message });
      });
    }
  }

  private onProvinceChange(index: number): void {
    if (index >= this.provinces.length) {
      return;
    }
    this.provIdx = index;
    this.provinceCode = this.provinces[index].code;
    this.provinceName = this.provinces[index].name;
    this.cityIdx = 0;
    this.cityCode = '';
    this.cityName = '';
    this.cities = [];
    this.cityNames = [];
    this.distIdx = 0;
    this.districtCode = '';
    this.districtName = '';
    this.districts = [];
    this.distNames = [];
    RegionApi.cities(this.provinceCode).then((list: City[]) => {
      this.cities = list;
      this.cityNames = list.map((c: City): string => c.name);
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
    this.reload();
  }

  private onCityChange(index: number): void {
    if (index >= this.cities.length) {
      return;
    }
    this.cityIdx = index;
    this.cityCode = this.cities[index].code;
    this.cityName = this.cities[index].name;
    this.distIdx = 0;
    this.districtCode = '';
    this.districtName = '';
    this.districts = [];
    this.distNames = [];
    RegionApi.districts(this.cityCode).then((list: District[]) => {
      this.districts = list;
      this.distNames = list.map((d: District): string => d.name);
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
    this.reload();
  }

  private onDistrictChange(index: number): void {
    if (index >= this.districts.length) {
      return;
    }
    this.distIdx = index;
    this.districtCode = this.districts[index].code;
    this.districtName = this.districts[index].name;
    this.reload();
  }

  private onChip(kind: number, idx: number): void {
    if (kind === 0) {
      this.priceIdx = idx;
    } else if (kind === 1) {
      this.payIdx = idx;
    } else {
      this.sortIdx = idx;
    }
    this.reload();
  }

  @Builder
  chipRow(labels: string[], kind: number, selectedIdx: number) {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(labels, (label: string, index?: number) => {
        Text(label)
          .fontSize(12)
          .fontColor(selectedIdx === index ? Color.White : AppConfig.TEXT_MAIN)
          .backgroundColor(selectedIdx === index ? AppConfig.PRIMARY : '#f2f3f5')
          .borderRadius(14)
          .padding({ left: 14, right: 14, top: 6, bottom: 6 })
          .margin(4)
          .onClick(() => {
            this.onChip(kind, index ?? 0);
          })
      }, (label: string) => label)
    }
    .width('100%')
  }

  @Builder
  filterPanel() {
    Column({ space: 12 }) {
      Text('区域')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppConfig.TEXT_MAIN)
      if (this.provNames.length > 0) {
        Row({ space: 4 }) {
          TextPicker({ range: this.provNames, selected: this.provIdx })
            .canLoop(false)
            .layoutWeight(1)
            .height(110)
            .onChange((value: string | string[], index: number | number[]) => {
              if (typeof index === 'number') {
                this.onProvinceChange(index);
              }
            })
          TextPicker({ range: this.cityNames, selected: this.cityIdx })
            .canLoop(false)
            .layoutWeight(1)
            .height(110)
            .onChange((value: string | string[], index: number | number[]) => {
              if (typeof index === 'number') {
                this.onCityChange(index);
              }
            })
          TextPicker({ range: this.distNames, selected: this.distIdx })
            .canLoop(false)
            .layoutWeight(1)
            .height(110)
            .onChange((value: string | string[], index: number | number[]) => {
              if (typeof index === 'number') {
                this.onDistrictChange(index);
              }
            })
        }
        .width('100%')
      } else {
        LoadingProgress()
          .width(28)
          .height(28)
          .color(AppConfig.PRIMARY)
          .margin({ top: 20, bottom: 20 })
      }
      Text('价格')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppConfig.TEXT_MAIN)
      this.chipRow(PRICE_LABELS, 0, this.priceIdx)
      Text('付款方式')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppConfig.TEXT_MAIN)
      this.chipRow(PAY_LABELS, 1, this.payIdx)
      Text('排序')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppConfig.TEXT_MAIN)
      this.chipRow(SORT_LABELS, 2, this.sortIdx)
      Button('完成')
        .width('100%')
        .height(44)
        .fontSize(15)
        .backgroundColor(AppConfig.PRIMARY)
        .margin({ top: 8 })
        .onClick(() => {
          this.showFilter = false;
        })
    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 16, topRight: 16 })
    .padding(16)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        Row({ space: 8 }) {
          Row({ space: 6 }) {
            SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(16)
              .fontColor(['#999999'])
            TextInput({ placeholder: '请输入小区/地址/关键词', text: this.keyword })
              .placeholderFont({ size: 13 })
              .fontSize(13)
              .backgroundColor(Color.Transparent)
              .padding({ left: 0, right: 0 })
              .onChange((v: string) => {
                this.keyword = v;
              })
              .onSubmit(() => {
                this.reload();
              })
          }
          .layoutWeight(1)
          .height(36)
          .padding({ left: 10, right: 10 })
          .borderRadius(18)
          .backgroundColor(Color.White)

          Text('筛选')
            .fontSize(13)
            .fontColor(Color.White)
            .height(36)
            .padding({ left: 14, right: 14 })
            .borderRadius(18)
            .backgroundColor(AppConfig.PRIMARY)
            .onClick(() => {
              this.openFilter();
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })

        if (this.hasFilter()) {
          Row({ space: 8 }) {
            Text(this.filterSummary())
              .fontSize(12)
              .fontColor(AppConfig.PRIMARY)
              .backgroundColor(AppConfig.PRIMARY_LIGHT)
              .borderRadius(12)
              .padding({ left: 10, right: 10, top: 4, bottom: 4 })
              .layoutWeight(1)
            Text('清空')
              .fontSize(12)
              .fontColor(AppConfig.TEXT_SUB)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .onClick(() => {
                this.clearFilter();
              })
          }
          .width('100%')
          .padding({ left: 12, right: 12, bottom: 4 })
        }

        if (this.loading && this.page === 1) {
          LoadingView()
        } else {
          if (this.total === 0) {
            if (this.loadError !== '') {
              ErrorView({
                hint: this.loadError,
                onRetry: () => {
                  this.search(true);
                }
              })
            } else {
              EmptyView({ hint: '没有找到符合条件的房源' })
            }
          } else {
            Refresh({ refreshing: $$this.refreshing }) {
              List({ space: 10 }) {
                LazyForEach(this.dataSource, (item: RoomCard) => {
                  ListItem() {
                    RoomCardView({ card: item })
                      .onClick(() => {
                        NavUtil.goDetail(item.id);
                      })
                  }
                }, (item: RoomCard) => item.id)
                ListItem() {
                  ListFooter({
                    loading: this.loadingMore,
                    hasMore: this.dataSource.totalCount() < this.total
                  })
                }
              }
              .width('100%')
              .height('100%')
              .padding({ left: 12, right: 12, top: 4, bottom: 12 })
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
      }
      .height('100%')

      if (this.showFilter) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0,0,0,0.4)')
          .onClick(() => {
            this.showFilter = false;
          })
      }
      if (this.showFilter) {
        this.filterPanel()
      }
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
  }
}
