import { AppConfig } from '../common/Constants';
import { ReservationApi } from '../services/ReservationApi';
import { router } from '@kit.ArkUI';

interface BookingParams {
  houseId: string;
  title: string;
  price: string;
}

@Entry
@Component
struct BookingPage {
  @State houseId: string = '';
  @State date: string = '';
  @State comment: string = '';
  @State submitting: boolean = false;

  aboutToAppear(): void {
    const raw: Object | undefined = router.getParams();
    if (raw !== undefined && raw !== null) {
      const p = raw as BookingParams;
      this.houseId = p.houseId;
    }
  }

  private pickDate(): void {
    this.getUIContext().showDatePickerDialog({
      onDateAccept: (value: Date) => {
        const m: number = value.getMonth() + 1;
        const d: number = value.getDate();
        this.date = `${value.getFullYear()}-${m < 10 ? '0' : ''}${m}-${d < 10 ? '0' : ''}${d}`;
      }
    });
  }

  private submit(): void {
    if (this.houseId === '') {
      this.getUIContext().getPromptAction().showToast({ message: '缺少房源参数' });
      return;
    }
    if (this.date === '') {
      this.getUIContext().getPromptAction().showToast({ message: '请选择看房日期' });
      return;
    }
    this.submitting = true;
    ReservationApi.book(this.houseId, this.date, this.comment).then(() => {
      this.submitting = false;
      this.getUIContext().getPromptAction().showToast({ message: '预约成功，等待房东确认' });
      router.back();
    }).catch((e: Error) => {
      this.submitting = false;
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
        Text('预约看房')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppConfig.TEXT_MAIN)
      }
      .width('100%')
      .height(52)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)

      Column({ space: 16 }) {
        Row() {
          Text('看房日期')
            .fontSize(14)
            .fontColor(AppConfig.TEXT_MAIN)
          Blank()
          Text(this.date === '' ? '请选择日期' : this.date)
            .fontSize(14)
            .fontColor(this.date === '' ? AppConfig.TEXT_SUB : AppConfig.PRIMARY)
            .onClick(() => {
              this.pickDate();
            })
        }
        .width('100%')
        .height(52)
        .padding({ left: 16, right: 16 })
        .backgroundColor(Color.White)
        .borderRadius(12)

        Column({ space: 8 }) {
          Text('备注')
            .fontSize(14)
            .fontColor(AppConfig.TEXT_MAIN)
          TextArea({ placeholder: '给房东留言，例如期望看房时间段（选填）' })
            .fontSize(13)
            .height(100)
            .backgroundColor(AppConfig.BG_PAGE)
            .borderRadius(8)
            .onChange((v: string) => {
              this.comment = v;
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(12)
        .alignItems(HorizontalAlign.Start)

        Button(this.submitting ? '提交中...' : '提交预约')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor(AppConfig.PRIMARY)
          .margin({ top: 8 })
          .onClick(() => {
            this.submit();
          })
      }
      .padding({ left: 16, right: 16 })
    }
    .height('100%')
    .width('100%')
    .backgroundColor(AppConfig.BG_PAGE)
    .alignItems(HorizontalAlign.Start)
  }
}
