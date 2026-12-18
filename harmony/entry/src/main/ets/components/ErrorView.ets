import { AppConfig } from '../common/Constants';

@Component
export struct ErrorView {
  hint: string = '加载失败';
  onRetry: () => void = () => {
  };

  build() {
    Column({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.doc_plaintext'))
        .fontSize(48)
        .fontColor(['#cccccc'])
      Text(this.hint)
        .fontSize(14)
        .fontColor(AppConfig.TEXT_SUB)
        .textAlign(TextAlign.Center)
      Button('重新加载')
        .height(34)
        .fontSize(13)
        .backgroundColor(AppConfig.PRIMARY)
        .padding({ left: 18, right: 18 })
        .onClick(() => {
          this.onRetry();
        })
    }
    .width('100%')
    .padding({ top: 100, bottom: 100 })
    .justifyContent(FlexAlign.Center)
  }
}
