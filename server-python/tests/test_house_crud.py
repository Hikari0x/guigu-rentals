"""房东端房源管理测试：发布 / 编辑 / 下架 / 我的发布 + 权限校验 + 搜索增强。"""
import pytest

from .conftest import TestClient, login_headers


def _publish_payload(title: str = "房东直租·近地铁精装开间", price: float = 2500) -> dict:
    return {
        "houseTitle": title,
        "address": "朝阳·青年路",
        "rentArea": "30㎡",
        "areaValue": 30,
        "rentPrice": price,
        "provinceCode": "11",
        "cityCode": "1101",
        "districtCode": "110105",
        "paymentType": "月付",
        "tags": ["近地铁", "新上架"],
        "housePicture": [],
    }


def _publish(client: TestClient, headers: dict, **overrides) -> dict:
    payload = {**_publish_payload(**overrides), **overrides}
    resp = client.post("/auth/house/publish", headers=headers, json=payload)
    assert resp.status_code == 200
    return resp.json()["data"]


def test_publish_and_searchable(client: TestClient) -> None:
    headers = login_headers(client)
    card = _publish(client, headers)
    assert card["id"].startswith("U")
    assert card["houseTitle"] == "房东直租·近地铁精装开间"
    assert card["rentPriceListing"] == "￥2500"
    assert [t["name"] for t in card["tags"]] == ["近地铁", "新上架"]
    assert card["housePicture"]  # 未传图时使用默认图

    # 发布后可被公开搜索到（total 10 -> 11），且可按关键字检索
    search = client.get("/house/search", params={"page": 1, "limit": 100, "keyword": "精装开间"})
    assert search.json()["data"]["total"] == 1
    assert search.json()["data"]["records"][0]["id"] == card["id"]
    assert client.get("/house/detail", params={"id": card["id"]}).status_code == 200


def test_my_houses_pagination_and_order(client: TestClient) -> None:
    headers = login_headers(client)
    first = _publish(client, headers, title="第一套")
    second = _publish(client, headers, title="第二套")
    resp = client.get("/auth/house/my", headers=headers, params={"page": 1, "limit": 10})
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert data["total"] == 2
    ids = [r["id"] for r in data["records"]]
    assert ids == [second["id"], first["id"]]  # 按发布时间倒序
    assert data["records"][0]["status"] == "onsale"
    # 分页
    p1 = client.get("/auth/house/my", headers=headers, params={"page": 1, "limit": 1}).json()["data"]
    assert len(p1["records"]) == 1 and p1["total"] == 2


def test_update_house(client: TestClient) -> None:
    headers = login_headers(client)
    card = _publish(client, headers)
    payload = {**_publish_payload(title="降价急租·业主直卖", price=2100), "houseId": card["id"]}
    resp = client.put("/auth/house/update", headers=headers, json=payload)
    assert resp.status_code == 200
    updated = resp.json()["data"]
    assert updated["houseTitle"] == "降价急租·业主直卖"
    assert updated["rentPriceListing"] == "￥2100"
    # 公开详情同步更新
    detail = client.get("/house/detail", params={"id": card["id"]}).json()["data"]
    assert detail["houseTitle"] == "降价急租·业主直卖"


def test_delist_then_search_excludes(client: TestClient) -> None:
    headers = login_headers(client)
    card = _publish(client, headers)
    before = client.get("/house/search", params={"page": 1, "limit": 100}).json()["data"]["total"]

    resp = client.delete("/auth/house/delist", headers=headers, params={"id": card["id"]})
    assert resp.status_code == 200
    assert resp.json()["data"]["status"] == "off"

    after = client.get("/house/search", params={"page": 1, "limit": 100}).json()["data"]
    assert after["total"] == before - 1
    assert card["id"] not in {r["id"] for r in after["records"]}
    # 我的发布仍可见（含下架状态）
    mine = client.get("/auth/house/my", headers=headers).json()["data"]["records"]
    assert mine[0]["status"] == "off"


def test_ownership_enforced(client: TestClient) -> None:
    """非本人房源不可编辑/下架；平台种子房源（ownerId 为空）同样拒绝。"""
    owner = login_headers(client, "13800000001")
    card = _publish(client, owner)

    stranger = login_headers(client, "13800000002")
    payload = {**_publish_payload(), "houseId": card["id"]}
    assert client.put("/auth/house/update", headers=stranger, json=payload).status_code == 403
    assert client.delete("/auth/house/delist", headers=stranger, params={"id": card["id"]}).status_code == 403
    # 种子房源 H003（ownerId 为空）
    seed_payload = {**_publish_payload(), "houseId": "H003"}
    assert client.put("/auth/house/update", headers=stranger, json=seed_payload).status_code == 403
    assert client.delete("/auth/house/delist", headers=stranger, params={"id": "H003"}).status_code == 403
    # 不存在的房源
    assert client.delete("/auth/house/delist", headers=owner, params={"id": "NOPE"}).status_code == 404


@pytest.mark.parametrize(
    "missing_field",
    ["houseTitle", "areaValue", "rentPrice", "districtCode"],
)
def test_publish_validation(client: TestClient, missing_field: str) -> None:
    headers = login_headers(client)
    payload = {k: v for k, v in _publish_payload().items() if k != missing_field}
    resp = client.post("/auth/house/publish", headers=headers, json=payload)
    assert resp.status_code == 422
    body = resp.json()
    assert body["ok"] is False and body["code"] == 422 and body["data"] is None  # 统一错误包装


@pytest.mark.parametrize(
    "path,method",
    [
        ("/auth/house/publish", "post"),
        ("/auth/house/update", "put"),
        ("/auth/house/delist", "delete"),
        ("/auth/house/my", "get"),
    ],
)
def test_house_crud_requires_token(client: TestClient, path: str, method: str) -> None:
    kwargs: dict = {}
    if method in ("post", "put"):
        kwargs["json"] = {"houseId": "H001"}
    if method == "delete":
        kwargs["params"] = {"id": "H001"}
    resp = getattr(client, method)(path, **kwargs)
    assert resp.status_code == 401


def test_error_response_unified_shape(client: TestClient) -> None:
    """404 错误也走统一包装：{code, message, data, ok}。"""
    resp = client.get("/house/detail", params={"id": "NOT_EXIST"})
    assert resp.status_code == 404
    body = resp.json()
    assert set(body) == {"code", "message", "data", "ok"}
    assert body["code"] == 404 and body["ok"] is False and body["data"] is None
    assert "不存在" in body["message"]
