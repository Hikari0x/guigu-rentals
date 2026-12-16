# 硅谷租房后端（Python 技术栈）

依据 `02_资料/接口文档/租房项目.apifox.json` 实现，供鸿蒙 App「硅谷租房」使用。
技术栈：**FastAPI + Pydantic v2 + SQLAlchemy 2.0 + SQLite**。

## 一、快速启动

```bash
cd 00_原型/后端
pip install -r requirements.txt
python run.py
```

服务监听 `http://0.0.0.0:6060`（与 Apifox baseUrl、鸿蒙前端 baseURL 一致）。
启动后自动建表并灌入种子数据（省市区、10 套房源、演示用户）。

- 接口文档（Swagger UI）：`http://localhost:6060/docs`
- 健康检查：`http://localhost:6060/health` → `{"status":"ok"}`

## 二、配置（环境变量）

| 变量 | 默认值 | 说明 |
|---|---|---|
| `ZUFANG_DATABASE_URL` | `sqlite:///<项目>/zufang.db` | 数据库连接串，可换 PostgreSQL 等 |
| `ZUFANG_SECRET_KEY` | `atguigu-zufang-dev-secret` | token 签名密钥，生产必须覆盖 |
| `ZUFANG_TOKEN_TTL` | `86400` | token 有效期（秒） |
| `ZUFANG_SMS_TTL` | `300` | 验证码有效期（秒） |
| `ZUFANG_ASSET_BASE_URL` | `http://localhost:6060/static` | 图片 URL 前缀 |

## 三、接口清单（14 个，全部按 Apifox 路径实现）

公共响应包装：`{ "code": 200, "message": "success", "data": <T>, "ok": true }`

| 分组 | 方法 | 路径 | 说明 | 鉴权 |
|---|---|---|---|---|
| 展示页 | GET | `/home/info` | 首页 Banner/导航/磁贴/计划/广告 | 否 |
| 展示页 | GET | `/service/info` | 服务页 VIP/家庭服务/活动/保洁 | 否 |
| 展示页 | GET | `/discover/info` | 发现页弹幕/帖子/福利 | 否 |
| 地区联动 | GET | `/province` | 所有省份 | 否 |
| 地区联动 | GET | `/city?provinceCode=` | 省份下城市 | 否 |
| 地区联动 | GET | `/area?cityCode=` | 城市下区县 | 否 |
| 房源 | GET | `/house/search` | 搜索/筛选/排序/分页 | 否 |
| 房源 | GET | `/house/detail?id=` | 房源详情 | 否 |
| 房源 | GET | `/house/nearbyHouses` | 附近 8 个房源 | 否 |
| 用户 | POST | `/sendSMSCode` | 发送验证码（body: `{phone}`） | 否 |
| 用户 | POST | `/login` | 登录（body: `{phone, code}`）→ token | 否 |
| 用户 | GET | `/auth/user/userInfo` | 用户信息 | 是（header `token`） |
| 预约 | POST | `/auth/house/reservation` | 预约看房（body: IBookInfo） | 是 |
| 预约 | GET | `/auth/house/history` | 我的预约记录 | 是 |

### `/house/search` 参数

`page`、`limit`、`provinceCode`、`cityCode`、`districtCode`、`minRent`、`maxRent`、`paymentType`、`orderBy`、`orderType`

- `orderBy` 支持 `area` / `price`，非法值回退默认（租金升序）；
- `orderType=desc` 降序，其余升序；
- 返回 `{ records: IRentRoomItem[], total: number }`。

### 鉴权约定

登录成功后返回 `data.token`；后续需鉴权接口在 **Header** 传 `token: <值>`。
token 为 HMAC-SHA256 签名（标准库实现，无第三方 JWT 依赖），含 `uid` 与 `exp`。

## 四、测试

```bash
pytest tests/ -q
coverage run -m pytest tests/ -q && coverage report --include='app/*'
```

- 使用**真实内存 SQLite + TestClient**，每个测试独立建表、灌种子；
- **不使用任何 mock**；
- 表驱动（`pytest.mark.parametrize`）覆盖筛选/排序/分页/鉴权/验证码过期/预约隔离等；
- 当前：61 个测试通过，代码覆盖率约 95%。

## 五、数据说明

- 首页/服务/发现页为只读展示数据，结构严格对齐鸿蒙前端 TS 接口
  （`IHomeData`/`IServiceData`/`IDiscoverData`），见 `app/data.py`。
- 需要状态与查询的实体（房源、省市区、用户、验证码、预约）使用真实数据库表，见 `app/models.py`。
- 房源详情结构对齐 `IRentRoomDetail`（housePicture/distance_info/rentTerm/metaInfo/discounts/householdItem/support/rentInfo）。
- 图片字段为完整 URL（前缀 `ZUFANG_ASSET_BASE_URL`）；如需真实图片，把设计稿切图放到静态目录并配置前缀即可。

## 六、目录结构

```
后端/
├── app/
│   ├── main.py          # 应用入口、 lifespan 建表种子、路由注册、CORS
│   ├── config.py        # 环境变量配置
│   ├── database.py      # 引擎/会话/依赖注入（内存库用 StaticPool）
│   ├── models.py        # ORM 模型
│   ├── schemas.py       # Pydantic 请求体与响应包装
│   ├── auth.py          # token 签发/校验
│   ├── data.py          # 三个展示页静态数据
│   ├── seed.py          # 种子数据（幂等）
│   └── routers/         # pages / region / house / user / reservation
├── tests/               # pytest 集成测试（真实库，无 mock）
├── run.py               # 启动脚本（6060 端口）
├── requirements.txt
└── README.md
```
