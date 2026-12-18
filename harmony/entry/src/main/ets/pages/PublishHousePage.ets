import { AppConfig } from '../common/Constants';
import { Province, City, District, RoomCard } from '../models/ApiTypes';
import { HouseApi, PublishHouseForm } from '../services/HouseApi';
import { RegionApi } from '../services/RegionApi';
import { router } from '@kit.ArkUI';

interface PublishParams {
  houseId?: string;
  houseTitle?: string;
  address?: string;
  rentArea?: string;
  areaValue?: number;
  rentPrice?: number;
  paymentType?: string;
  tags?: string[];
  housePicture?: string[];
  provinceCode?: string;
  cityCode?: string;
  districtCode?: string;
}

const PAY_LABELS: string[] = ['月付', '季付', '半年付', '年付'];

@Entry
@Component
struct PublishHousePage {
  @State editing: boolean = false;
  @State houseId: string = '';
  @State title: string = '';
  @State address: string = '';
  @State rentArea: string = '';
  @State areaValue: string = '';
  @State rentPrice: string = '';
  @State paymentType: string = '月付';
  @State tagsText: string = '';
  @State picturesText: string = '';
  @State submitting: boolean = false;
  @State provinces: Province[] = [];
  @State cities: City[] = [];
  @State districts: District[] = [];
  @State provNames: string[] = [];
  @State cityNames: string[] = [];
  @State distNames: string[] = [];
  @State provIdx: number = 0;
  @State cityIdx: number = 0;
  @State distIdx: number = 0;
  private provinceCode: string = '';
  private cityCode: string = '';
  private districtCode: string = '';

  aboutToAppear(): void {
    const raw: Object | undefined = router.getParams();
    if (raw !== undefined && raw !== null) {
      const p = raw as PublishParams;
      this.houseId = p.houseId ?? '';
      this.editing = this.houseId !== '';
      this.title = p.houseTitle ?? '';
      this.address = p.address ?? '';
      this.rentArea = p.rentArea ?? '';
      this.areaValue = p.areaValue !== undefined ? `${p.areaValue}` : '';
      this.rentPrice = p.rentPrice !== undefined ? `${p.rentPrice}` : '';
      this.paymentType = p.paymentType !== undefined && p.paymentType !== '' ? p.paymentType : '月付';
      this.tagsText = p.tags !== undefined ? p.tags.join(',') : '';
      this.picturesText = p.housePicture !== undefined ? p.housePicture.join(',') : '';
      this.provinceCode = p.provinceCode ?? '';
      this.cityCode = p.cityCode ?? '';
      this.districtCode = p.districtCode ?? '';
    }
    this.loadRegions();
  }

  private loadRegions(): void {
    RegionApi.provinces().then((list: Province[]) => {
      this.provinces = list;
      this.provNames = list.map((p: Province): string => p.name);
      let idx: number = 0;
      if (this.provinceCode !== '') {
        const found: number = list.findIndex((p: Province): boolean => p.code === this.provinceCode);
        if (found >= 0) {
          idx = found;
        }
      }
      this.provIdx = idx;
      if (list.length > 0) {
        this.provinceCode = list[idx].code;
        this.loadCities(list[idx].code, true);
      }
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private loadCities(provinceCode: string, selectSaved: boolean): void {
    RegionApi.cities(provinceCode).then((list: City[]) => {
      this.cities = list;
      this.cityNames = list.map((c: City): string => c.name);
      let idx: number = 0;
      if (selectSaved && this.cityCode !== '') {
        const found: number = list.findIndex((c: City): boolean => c.code === this.cityCode);
        if (found >= 0) {
          idx = found;
        }
      }
      this.cityIdx = idx;
      if (list.length > 0) {
        this.cityCode = list[idx].code;
        this.loadDistricts(list[idx].code, selectSaved);
      } else {
        this.cityCode = '';
        this.districts = [];
        this.distNames = [];
        this.districtCode = '';
      }
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private loadDistricts(cityCode: string, selectSaved: boolean): void {
    RegionApi.districts(cityCode).then((list: District[]) => {
      this.districts = list;
      this.distNames = list.map((d: District): string => d.name);
      let idx: number = 0;
      if (selectSaved && this.districtCode !== '') {
        const found: number = list.findIndex((d: District): boolean => d.code === this.districtCode);
        if (found >= 0) {
          idx = found;
        }
      }
      this.distIdx = idx;
      this.districtCode = list.length > 0 ? list[idx].code : '';
    }).catch((e: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  private onProvinceChange(index: number): void {
    if (index >= this.provinces.length) {
      return;
    }
    this.provIdx = index;
    this.provinceCode = this.provinces[index].code;
    this.cityIdx = 0;
    this.distIdx = 0;
    this.cityCode = '';
    this.districtCode = '';
    this.cities = [];
    this.cityNames = [];
    this.districts = [];
    this.distNames = [];
    this.loadCities(this.provinceCode, false);
  }

  private onCityChange(index: number): void {
    if (index >= this.cities.length) {
      return;
    }
    this.cityIdx = index;
    this.cityCode = this.cities[index].code;
    this.distIdx = 0;
    this.districtCode = '';
    this.districts = [];
    this.distNames = [];
    this.loadDistricts(this.cityCode, false);
  }

  private onDistrictChange(index: number): void {
    if (index >= this.districts.length) {
      return;
    }
    this.distIdx = index;
    this.districtCode = this.districts[index].code;
  }

  private splitText(text: string): string[] {
    const result: string[] = [];
    text.split(',').forEach((part: string) => {
      const t: string = part.trim();
      if (t !== '') {
        result.push(t);
      }
    });
    return result;
  }

  private validate(): string {
    if (this.title.trim() === '') {
      return '请输入房源标题';
    }
    if (this.address.trim() === '') {
      return '请输入小区/地址';
    }
    if (Number(this.areaValue) <= 0) {
      return '请输入正确的面积';
    }
    if (Number(this.rentPrice) <= 0) {
      return '请输入正确的租金';
    }
    if (this.provinceCode === '' || this.cityCode === '' || this.districtCode === '') {
      return '请选择省市区';
    }
    return '';
  }

  private submit(): void {
    const error: string = this.validate();
    if (error !== '') {
      this.getUIContext().getPromptAction().showToast({ message: error });
      return;
    }
    const areaNum: number = Number(this.areaValue);
    const form: PublishHouseForm = {
      houseTitle: this.title.trim(),
      address: this.address.trim(),
      rentArea: this.rentArea.trim() !== '' ? this.rentArea.trim() : `${areaNum}㎡`,
      areaValue: areaNum,
      rentPrice: Number(this.rentPrice),
      provinceCode: this.provinceCode,
      cityCode: this.cityCode,
      districtCode: this.districtCode,
      paymentType: this.paymentType,
      tags: this.splitText(this.tagsText),
      housePicture: this.splitText(this.picturesText)
    };
    this.submitting = true;
    const task: Promise<RoomCard> = this.editing
      ? HouseApi.update(this.houseId, form)
      : HouseApi.publish(form);
    task.then(() => {
      this.submitting = false;
      this.getUIContext().getPromptAction()
        .showToast({ message: this.editing ? '房源已更新' : '房源发布成功' });
      this.getUIContext().getRouter().back();
    }).catch((e: Error) => {
      this.submitting = false;
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  @Builder
  fieldLabel(label: string) {
    Text(label)
      .fontSize(13)
      .fontColor(AppConfig.TEXT_SUB)
      .padding({ bottom: 6 })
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
        Text(this.editing ? '编辑房源' : '发布房源')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppConfig.TEXT_MAIN)
      }
      .width('100%')
      .height(52)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 4 }) {
            this.fieldLabel('房源标题')
            TextInput({ placeholder: '例如：朝阳·福瑞公寓-主卧独卫', text: this.title })
              .height(46)
              .fontSize(14)
              .backgroundColor(AppConfig.BG_PAGE)
              .borderRadius(8)
              .onChange((v: string) => {
                this.title = v;
              })
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Column({ space: 4 }) {
            this.fieldLabel('小区 / 地址')
            TextInput({ placeholder: '例如：朝阳·福瑞公寓', text: this.address })
              .height(46)
              .fontSize(14)
              .backgroundColor(AppConfig.BG_PAGE)
              .borderRadius(8)
              .onChange((v: string) => {
                this.address = v;
              })
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Row({ space: 10 }) {
            Column({ space: 4 }) {
              this.fieldLabel('面积（㎡）')
              TextInput({ placeholder: '42', text: this.areaValue })
                .type(InputType.NUMBER_DECIMAL)
                .height(46)
                .fontSize(14)
                .backgroundColor(AppConfig.BG_PAGE)
                .borderRadius(8)
                .onChange((v: string) => {
                  this.areaValue = v;
                })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 4 }) {
              this.fieldLabel('租金（元/月）')
              TextInput({ placeholder: '1900', text: this.rentPrice })
                .type(InputType.Number)
                .height(46)
                .fontSize(14)
                .backgroundColor(AppConfig.BG_PAGE)
                .borderRadius(8)
                .onChange((v: string) => {
                  this.rentPrice = v;
                })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')

          Column({ space: 4 }) {
            this.fieldLabel('付款方式')
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(PAY_LABELS, (label: string) => {
                Text(label)
                  .fontSize(12)
                  .fontColor(this.paymentType === label ? Color.White : AppConfig.TEXT_MAIN)
                  .backgroundColor(this.paymentType === label ? AppConfig.PRIMARY : AppConfig.BG_PAGE)
                  .borderRadius(14)
                  .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                  .margin(4)
                  .onClick(() => {
                    this.paymentType = label;
                  })
              }, (label: string) => label)
            }
            .width('100%')
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Column({ space: 4 }) {
            this.fieldLabel('省 / 市 / 区')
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
            .backgroundColor(AppConfig.BG_PAGE)
            .borderRadius(8)
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Column({ space: 4 }) {
            this.fieldLabel('标签（用英文逗号分隔）')
            TextInput({ placeholder: '近地铁,随时入住', text: this.tagsText })
              .height(46)
              .fontSize(14)
              .backgroundColor(AppConfig.BG_PAGE)
              .borderRadius(8)
              .onChange((v: string) => {
                this.tagsText = v;
              })
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Column({ space: 4 }) {
            this.fieldLabel('图片地址（用英文逗号分隔，选填）')
            TextArea({ placeholder: '留空将自动使用默认房源图片', text: this.picturesText })
              .height(80)
              .fontSize(13)
              .backgroundColor(AppConfig.BG_PAGE)
              .borderRadius(8)
              .onChange((v: string) => {
                this.picturesText = v;
              })
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Button(this.submitting ? '提交中...' : (this.editing ? '保存修改' : '发布房源'))
            .width('100%')
            .height(46)
            .fontSize(16)
            .backgroundColor(AppConfig.PRIMARY)
            .margin({ top: 8, bottom: 20 })
            .onClick(() => {
              this.submit();
            })
        }
        .padding(16)
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
  }
}
