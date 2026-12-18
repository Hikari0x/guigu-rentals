import { AppConfig } from '../../common/Constants';
import { LoadingView } from '../../components/LoadingView';
import { DiscoverData, DanmuItem, BenefitItem, ContentBlock } from '../../models/ApiTypes';
import { PagesApi } from '../../services/PagesApi';

@Component
export struct DiscoverPage {
  @State curSection: number = 0;
  @State loading: boolean = true;
  @State data: DiscoverData = {
    danMuList1: [],
    danMuList2: [],
    postZone: {
      mainPost: {
        followerNum: 0,
        title: '',
        userAvatar: '',
        userName: '',
        postContent: ''
      },
      contentBlockList: []
    },
    benefits: []
  };

  aboutToAppear(): void {
    PagesApi.discoverInfo().then((d: DiscoverData) => {
      this.data = d;
      this.loading = false;
    }).catch((e: Error) => {
      this.loading = false;
      this.getUIContext().getPromptAction().showToast({ message: e.message });
    });
  }

  @Builder
  sectionTab(idx: number, label: string) {
    Column({ space: 4 }) {
      Text(label)
        .fontSize(16)
        .fontWeight(idx === this.curSection ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(idx === this.curSection ? Color.White : 'rgba(255,255,255,0.7)')
      if (idx === this.curSection) {
        Divider()
          .color(Color.White)
          .width(24)
          .strokeWidth(2)
      }
    }
    .padding({ left: 20, right: 20, top: 12, bottom: 8 })
    .onClick(() => {
      this.curSection = idx;
    })
  }

  @Builder
  danmuRow(item: DanmuItem) {
    Row({ space: 10 }) {
      Image(AppConfig.asset(item.avatar))
        .width(36)
        .height(36)
        .borderRadius(18)
        .objectFit(ImageFit.Cover)
      Text(item.content)
        .fontSize(13)
        .fontColor(AppConfig.TEXT_MAIN)
        .layoutWeight(1)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(10)
  }

  build() {
    Column() {
      Row() {
        this.sectionTab(0, '弹幕')
        this.sectionTab(1, '帖子')
        this.sectionTab(2, '福利')
      }
      .width('100%')
      .backgroundColor(AppConfig.PRIMARY)

      if (this.loading) {
        LoadingView()
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.curSection === 0) {
              ForEach(this.data.danMuList1, (item: DanmuItem) => {
                this.danmuRow(item)
              }, (item: DanmuItem) => `1-${item.content}-${item.avatar}`)
              ForEach(this.data.danMuList2, (item: DanmuItem) => {
                this.danmuRow(item)
              }, (item: DanmuItem) => `2-${item.content}-${item.avatar}`)
            } else if (this.curSection === 1) {
              Column({ space: 10 }) {
                Row({ space: 10 }) {
                  Image(AppConfig.asset(this.data.postZone.mainPost.userAvatar))
                    .width(44)
                    .height(44)
                    .borderRadius(22)
                    .objectFit(ImageFit.Cover)
                  Column({ space: 2 }) {
                    Text(this.data.postZone.mainPost.userName)
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(AppConfig.TEXT_MAIN)
                    Text(`#${this.data.postZone.mainPost.title} · ${this.data.postZone.mainPost.followerNum}人关注`)
                      .fontSize(11)
                      .fontColor(AppConfig.TEXT_SUB)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                }
                .width('100%')
                Text(this.data.postZone.mainPost.postContent)
                  .fontSize(13)
                  .fontColor(AppConfig.TEXT_MAIN)
                  .lineHeight(20)
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.data.postZone.contentBlockList, (block: ContentBlock) => {
                    Image(AppConfig.asset(block.img))
                      .width('49%')
                      .aspectRatio(1.3)
                      .borderRadius(8)
                      .objectFit(ImageFit.Cover)
                      .margin({ right: '1%', bottom: 6 })
                  }, (block: ContentBlock) => block.img)
                }
                .width('100%')
              }
              .width('100%')
              .padding(12)
              .backgroundColor(Color.White)
              .borderRadius(10)
              .alignItems(HorizontalAlign.Start)
            } else {
              ForEach(this.data.benefits, (item: BenefitItem) => {
                Column({ space: 6 }) {
                  Image(AppConfig.asset(item.img))
                    .width('100%')
                    .aspectRatio(2.2)
                    .objectFit(ImageFit.Cover)
                    .borderRadius(10)
                  Text(item.title)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(AppConfig.TEXT_MAIN)
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }, (item: BenefitItem) => item.title)
            }
          }
          .padding(12)
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .height('100%')
    .backgroundColor(AppConfig.BG_PAGE)
  }
}
