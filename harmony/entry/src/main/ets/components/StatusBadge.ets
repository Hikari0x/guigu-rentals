import { AppConfig } from '../common/Constants';

const STATUS_MAP: Record<string, string> = {
  'pending': '待确认',
  'confirmed': '已确认',
  'completed': '已完成',
  'cancelled': '已取消'
};

const STATUS_COLOR: Record<string, string> = {
  'pending': AppConfig.WARN,
  'confirmed': AppConfig.PRIMARY,
  'completed': '#666666',
  'cancelled': '#bbbbbb'
};

@Component
export struct StatusBadge {
  status: string = 'pending';

  build() {
    Text(STATUS_MAP[this.status] ?? this.status)
      .fontSize(11)
      .fontColor(Color.White)
      .backgroundColor(STATUS_COLOR[this.status] ?? '#999999')
      .borderRadius(4)
      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
  }
}
