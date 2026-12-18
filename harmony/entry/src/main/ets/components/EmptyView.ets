@Component
export struct EmptyView {
  hint: string = '暂无数据';

  build() {
    Column({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.doc_plaintext'))
        .fontSize(52)
        .fontColor(['#cccccc'])
      Text(this.hint)
        .fontSize(14)
        .fontColor('#999999')
    }
    .width('100%')
    .padding({ top: 100, bottom: 100 })
    .justifyContent(FlexAlign.Center)
  }
}
