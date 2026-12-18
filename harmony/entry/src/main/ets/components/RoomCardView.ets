import { AppConfig } from '../common/Constants';
import { RoomCard, TagName } from '../models/ApiTypes';

@Component
export struct RoomCardView {
  card: RoomCard = {
    id: '',
    housePicture: [],
    tags: [],
    houseTitle: '',
    address: '',
    rentArea: '',
    rentPriceUnit: '',
    rentPriceListing: ''
  };
  showBadge: boolean = false;

  private mainPic(): string {
    if (this.card.housePicture.length > 0) {
      return this.card.housePicture[0];
    }
    return '';
  }

  private activityText(): string {
    if (this.card.activity !== undefined && this.card.activity['#text'] !== undefined) {
      return this.card.activity['#text'];
    }
    return '';
  }

  build() {
    Column() {
      Stack({ alignContent: Alignment.BottomStart }) {
        Image(this.mainPic())
          .width('100%')
          .aspectRatio(1.5)
          .objectFit(ImageFit.Cover)
          .borderRadius({ topLeft: 8, topRight: 8 })
        if (this.activityText() !== '') {
          Text(this.activityText())
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor('rgba(0,0,0,0.5)')
            .borderRadius(4)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .margin(6)
        }
      }
      Column({ space: 6 }) {
        Text(this.card.houseTitle)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppConfig.TEXT_MAIN)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.card.address)
          .fontSize(12)
          .fontColor(AppConfig.TEXT_SUB)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.card.tags.length > 0) {
          Row({ space: 6 }) {
            ForEach(this.card.tags, (t: TagName) => {
              Text(t.name)
                .fontSize(10)
                .fontColor(AppConfig.PRIMARY)
                .backgroundColor(AppConfig.PRIMARY_LIGHT)
                .borderRadius(4)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            }, (t: TagName) => `${this.card.id}-${t.name}`)
          }
        }
        Row() {
          Text(this.card.rentPriceListing)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppConfig.PRIMARY)
          Text(` ${this.card.rentPriceUnit}`)
            .fontSize(11)
            .fontColor(AppConfig.TEXT_SUB)
          Blank()
          if (this.showBadge) {
            Text(`${this.card.rentArea}`)
              .fontSize(11)
              .fontColor('#ffffff')
              .backgroundColor(AppConfig.PRIMARY)
              .borderRadius(4)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          } else {
            Text(`${this.card.rentArea}`)
              .fontSize(12)
              .fontColor(AppConfig.TEXT_SUB)
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Bottom)
      }
      .padding(10)
      .alignItems(HorizontalAlign.Start)
    }
    .borderRadius(8)
    .backgroundColor(Color.White)
    .clip(true)
  }
}
