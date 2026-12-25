# 硅谷租房后端（Python 技术栈）

依据 `02_资料/接口文档/租房项目.apifox.json` 实现并增强（对标自如/贝壳核心能力），
供鸿蒙 App「硅谷租房」使用。
技术栈：**FastAPI + Pydantic v2 + SQLAlchemy 2.0 + SQLite**。

## 一、快速启动

```bash
cd server-python
python3 -m venv .venv
pip install -r requirements.txt
python tools/extract_images.py   # 首次运行：从设计原型 HTML 提取静态图片
python run.py
```

服务监听 `http://0.0.0.0:6060`（与 Apifox baseUrl、鸿蒙前端 baseURL 一致）。
启动后自动建表并灌入种子数据（省市区、10 套房源、演示用户 17600000000）。

- 接口文档（Swagger UI）：`http://localhost:6060/docs`
- 健康检查：`http://localhost:6060/health` → `{"status":"ok"}`

## 生产部署安全基线

生产环境通过环境变量配置（模板见 `.env.example`），设置 `ZUFANG_ENV=production` 后自动生效：

```bash
ZUFANG_ENV=production \
ZUFANG_SECRET_KEY='<强随机密钥，缺失将直接启动失败>' \
ZUFANG_CORS_ORIGINS='https://web.your-domain.example' \
ZUFANG_DATABASE_URL='sqlite:////data/zufang.db' \
ZUFANG_ASSET_BASE_URL='https://api.your-domain.example/static' \
python run.py
```

| 环境变量 | 开发默认值 | 生产行为 |
|---|---|---|
| `ZUFANG_ENV` | `development` | 设为 `production` 开启全部安全校验 |
| `ZUFANG_SECRET_KEY` | 内置开发占位值 | **必填**，缺失则拒绝启动 |
| `ZUFANG_DEMO_MODE` | `true`（验证码接口返回明文） | **强制关闭**，忽略显式配置；`/sendSMSCode` 仅返回 `{"sent": true}`，需接入真实短信服务下发验证码 |
| `ZUFANG_CORS_ORIGINS` | `*`（允许全部） | 默认不开启跨域，需显式配置白名单（逗号分隔） |
| `/docs`、`/redoc`、`/openapi.json` | 开启 | 自动关闭 |
| `ZUFANG_TOKEN_TTL` / `ZUFANG_SMS_TTL` | `86400` / `300` | 同左，可按需覆盖 |

## 二、运行测试

```bash
.venv/bin/python -m pytest tests/ -q
```

96 个用例全部通过（真实内存 SQLite，零 mock）。

## 三、接口清单（24 个）

公共响应包装（成功与失败同构）：`{ "code": 200, "message": "success", "data": <T>, "ok": true }`
失败时 `ok=false`、`data=null`、`code` 为 HTTP 状态码。

| 分组 | 方法 | 路径 | 说明 | 鉴权 |
|---|---|---|---|---|
| 展示页 | GET | `/home/info` | 首页 Banner/导航/磁贴/计划/广告 | 否 |
| 展示页 | GET | `/service/info` | 服务页 VIP/家庭服务/活动/保洁 | 否 |
| 展示页 | GET | `/discover/info` | 发现页弹幕/帖子/福利 | 否 |
| 地区联动 | GET | `/province` | 所有省份 | 否 |
| 地区联动 | GET | `/city?provinceCode=` | 省份下城市 | 否 |
| 地区联动 | GET | `/area?cityCode=` | 城市下区县 | 否 |
| 房源 | GET | `/house/search` | 搜索/筛选/关键字/排序/分页 | 否 |
| 房源 | GET | `/house/detail?id=` | 房源详情 | 否 |
| 房源 | GET | `/house/nearbyHouses` | 附近 8 个在架房源 | 否 |
| 房源 | POST | `/auth/house/publish` | 发布房源 | 是 |
| 房源 | PUT | `/auth/house/update` | 编辑房源（仅限本人发布） | 是 |
| 房源 | DELETE | `/auth/house/delist?id=` | 下架房源（软删除，仅限本人） | 是 |
| 房源 | GET | `/auth/house/my` | 我发布的房源（含已下架，分页） | 是 |
| 用户 | POST | `/sendSMSCode` | 发送验证码（body: `{phone}`；仅演示模式返回明文，生产模式返回 `{sent:true}`） | 否 |
| 用户 | POST | `/login` | 登录（body: `{phone, code}`）→ token | 否 |
| 用户 | GET | `/auth/user/userInfo` | 用户信息 | 是 |
| 用户 | PUT | `/auth/user/userInfo` | 更新昵称/头像 | 是 |
| 预约 | POST | `/auth/house/reservation` | 预约看房（校验房源存在，初始 pending） | 是 |
| 预约 | GET | `/auth/house/history` | 我的预约记录（含状态） | 是 |
| 预约 | PUT | `/auth/house/reservation/status` | 预约状态流转（见下方状态机） | 是 |
| 收藏 | POST | `/auth/house/favorite` | 收藏/取消收藏（toggle） | 是 |
| 收藏 | GET | `/auth/house/favorites` | 我的收藏（在架房源，分页） | 是 |
| 收藏 | DELETE | `/auth/house/favorite/{houseId}` | 移除收藏（幂等） | 是 |
| 历史 | POST/GET | `/auth/house/browseHistory` | 记录浏览（同房去重）/ 浏览历史（分页） | 是 |

### `/house/search` 参数

`page`、`limit`、`provinceCode`、`cityCode`、`districtCode`、`minRent`、`maxRent`、
`paymentType`、`keyword`（标题模糊匹配）、`orderBy`（`area`/`price`）、`orderType`（`desc` 降序）
只返回在架（`status=onsale`）房源；返回 `{ records: IRentRoomItem[], total }`。

### 预约状态机

```
pending（待确认）──房东确认──> confirmed（已确认）──房东完成──> completed（已完成）
   │  └────────── 预约人取消 ──────────┘
   └────────────── 预约人取消 ──────────────────> cancelled（已取消）
```

- `cancelled`：预约人本人可把 `pending`/`confirmed` 的预约取消；
- `confirmed`/`completed`：仅房源房东（发布者）可操作；
- 非法流转返回 400，越权返回 403，统一错误包装。

### 房源权限模型

- 登录即可发布（无需独立房东角色）；
- 发布生成 `U` 前缀、毫秒时间戳可排序的新 id；
- 编辑/下架仅限 `ownerId` 为本人的房源（403 拒绝他人与平台房源）；
- 下架为软删除：搜索/收藏/浏览历史自动排除，房东在「我的发布」仍可见。

### 鉴权约定

- header 名为 `token`；HMAC-SHA256 签名的两段式令牌（标准库实现，无第三方依赖）；
- 验证码 6 位、5 分钟有效、登录成功即作废（防重放）。

## 四、配置（环境变量）

| 变量 | 默认值 | 说明 |
|---|---|---|
| `ZUFANG_DATABASE_URL` | `sqlite:///<项目>/zufang.db` | 数据库连接串，可换 PostgreSQL 等 |
| `ZUFANG_SECRET_KEY` | `atguigu-zufang-dev-secret` | token 签名密钥，生产必须覆盖 |
| `ZUFANG_TOKEN_TTL` | `86400` | token 有效期（秒） |
| `ZUFANG_SMS_TTL` | `300` | 验证码有效期（秒） |
| `ZUFANG_ASSET_BASE_URL` | `http://localhost:6060/static` | 图片 URL 前缀 |

## 五、静态资源

`static/` 目录由 `tools/extract_images.py` 从
`尚硅谷鸿蒙项目-硅谷租房/00_原型/硅谷租房-App交互原型.html` 中提取的 28 张设计图
确定性映射生成（共 123 个文件），与种子数据引用的 URL 一一对应。
