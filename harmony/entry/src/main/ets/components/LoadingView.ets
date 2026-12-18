import { AppConfig } from '../common/Constants';

@Component
export struct LoadingView {
  build() {
    Column({ space: 10 }) {
      LoadingProgress()
        .width(36)
        .height(36)
        .color(AppConfig.PRIMARY)
      Text('加载中...')
        .fontSize(13)
        .fontColor(AppConfig.TEXT_SUB)
    }
    .width('100%')
    .padding({ top: 60, bottom: 60 })
    .justifyContent(FlexAlign.Center)
  }
}
