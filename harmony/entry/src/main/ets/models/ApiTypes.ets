export interface ApiResponse<T> {
  code: number;
  message: string;
  data: T;
  ok: boolean;
}

export interface ApiErrorBody {
  code: number;
  message: string;
  ok: boolean;
}

export interface TagName {
  name: string;
}

export interface RoomCard {
  id: string;
  housePicture: string[];
  tags: TagName[];
  houseTitle: string;
  address: string;
  rentArea: string;
  rentPriceUnit: string;
  rentPriceListing: string;
  activity?: Record<string, string>;
}

export interface MyHouseRecord {
  id: string;
  housePicture: string[];
  tags: TagName[];
  houseTitle: string;
  address: string;
  rentArea: string;
  rentPriceUnit: string;
  rentPriceListing: string;
  status: string;
  paymentType: string;
  createdAt: number;
  provinceCode: string;
  cityCode: string;
  districtCode: string;
  areaValue: number;
  rentPrice: number;
}

export interface Province {
  code: string;
  name: string;
}

export interface City {
  code: string;
  name: string;
  provinceCode: string;
}

export interface District {
  code: string;
  name: string;
  cityCode: string;
  provinceCode: string;
}

export interface SpacePic {
  spaceName: string;
  picList: string[];
}

export interface DistanceInfo {
  distance: string;
  line: string;
  name: string;
}

export interface MetaItem {
  name: string;
  desc: string;
}

export interface DiscountItem {
  image: string;
  txt: string;
  tagTxt: string;
}

export interface HouseholdItemEntry {
  icon: string;
  value: string;
}

export interface HouseholdGroup {
  name: string;
  itemList: HouseholdItemEntry[];
}

export interface SupportItem {
  image: string;
  title: string;
  subTitle: string;
}

export interface RoommateItem {
  image: string;
  title: string;
  userTag: string;
}

export interface RoomDetail {
  id: string;
  housePicture: SpacePic[];
  distance_info?: DistanceInfo;
  rentTerm?: Record<string, string>;
  metaInfo?: MetaItem[];
  discounts?: DiscountItem[];
  householdItem?: HouseholdGroup[];
  support?: SupportItem[];
  rentInfo?: RoommateItem[];
  rentPrice?: string;
}

export interface BannerItem {
  id: number;
  name: string;
  imageURL: string;
}

export interface NavItem {
  id: number;
  title: string;
  imageURL: string;
}

export interface TileItem {
  id: number;
  title: string;
  sub_title?: string;
  imageURL: string;
}

export interface PlanItem {
  id: number;
  imageURL: string;
}

export interface HomeData {
  bannerList: BannerItem[];
  navList: NavItem[];
  tileList: TileItem[];
  planList: PlanItem[];
  adPicture: string;
}

export interface VipServiceItem {
  name: string;
  content: number;
}

export interface HomeServiceItem {
  icon: string;
  title: string;
}

export interface ServiceActivity {
  name: string;
  img: string;
  title: string;
  subTitle: string;
}

export interface ServiceData {
  vipServiceList: VipServiceItem[];
  homeServiceList: HomeServiceItem[];
  serviceActivity: ServiceActivity;
}

export interface DanmuItem {
  avatar: string;
  content: string;
}

export interface MainPost {
  followerNum: number;
  title: string;
  userAvatar: string;
  userName: string;
  postContent: string;
}

export interface ContentBlock {
  img: string;
}

export interface PostZone {
  mainPost: MainPost;
  contentBlockList: ContentBlock[];
}

export interface BenefitItem {
  title: string;
  img: string;
}

export interface DiscoverData {
  danMuList1: DanmuItem[];
  danMuList2: DanmuItem[];
  postZone: PostZone;
  benefits: BenefitItem[];
}

export interface PageResult<T> {
  records: T[];
  total: number;
}

export interface TokenResult {
  token: string;
}

export interface UserInfo {
  id: number;
  nickname: string;
  avatar: string;
}

export interface ReservationItem {
  id: string;
  date: string;
  houseId: string;
  img: string;
  title: string;
  subTitle: string;
  distanceInfo: string | null;
  rentPrice: string;
  comment: string;
  status: string;
}

export interface FavoriteStatus {
  houseId: string;
  favorited: boolean;
}

export interface FavoriteIdsResult {
  ids: string[];
}

export interface RemoveResult {
  houseId: string;
  removed: boolean;
}

export interface BrowseRecordResult {
  houseId: string;
  viewedAt: number;
}

export interface DelistResult {
  id: string;
  status: string;
}

export interface BookResult {
  id: number;
}

export interface ReservationStatusResult {
  id: number;
  status: string;
}
