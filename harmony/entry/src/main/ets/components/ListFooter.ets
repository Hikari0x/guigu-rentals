import { AppConfig } from '../common/Constants';

@Component
export struct ListFooter {
  loading: boolean = false;
  hasMore: boolean = true;

  build() {
    Row({ space: 8 }) {
      if (this.loading) {
        LoadingProgress()
          .width(18)
          .height(18)
          .color(AppConfig.PRIMARY)
        Text('加载中...')
          .fontSize(12)
          .fontColor(AppConfig.TEXT_SUB)
      } else if (!this.hasMore) {
        Text('没有更多了')
          .fontSize(12)
          .fontColor(AppConfig.TEXT_SUB)
      }
    }
    .width('100%')
    .height(44)
    .justifyContent(FlexAlign.Center)
  }
}
