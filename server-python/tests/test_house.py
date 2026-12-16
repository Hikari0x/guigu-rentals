"""房源接口测试：搜索筛选/排序/分页、详情、附近房源。"""
import pytest

from .conftest import TestClient


def test_search_default(client: TestClient) -> None:
    resp = client.get("/house/search", params={"page": 1, "limit": 10})
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert data["total"] == 10
    assert len(data["records"]) == 10
    assert set(data["records"][0]) == {
        "id", "housePicture", "tags", "houseTitle", "address",
        "rentArea", "rentPriceUnit", "rentPriceListing",
    }


@pytest.mark.parametrize(
    "limit,expected_len",
    [(1, 1), (3, 3), (5, 5), (100, 10)],
)
def test_search_pagination(client: TestClient, limit: int, expected_len: int) -> None:
    resp = client.get("/house/search", params={"page": 1, "limit": limit})
    assert resp.status_code == 200
    assert len(resp.json()["data"]["records"]) == expected_len


def test_search_page_offset(client: TestClient) -> None:
    """默认按租金升序分页，两页无重叠且合计覆盖全部 10 条。"""
    params = {"limit": 4, "orderBy": "price", "orderType": "asc"}
    p1 = client.get("/house/search", params={**params, "page": 1}).json()["data"]["records"]
    p2 = client.get("/house/search", params={**params, "page": 2}).json()["data"]["records"]
    p3 = client.get("/house/search", params={**params, "page": 3}).json()["data"]["records"]
    ids1 = [r["id"] for r in p1]
    ids2 = [r["id"] for r in p2]
    ids3 = [r["id"] for r in p3]
    assert len(ids1) == 4 and len(ids2) == 4 and len(ids3) == 2
    assert not set(ids1) & set(ids2) and not set(ids2) & set(ids3)
    assert set(ids1 + ids2 + ids3) == set(f"H{i:03d}" for i in range(1, 11))
    # 升序校验：第一页价格 <= 第二页价格
    price = lambda r: int(r["rentPriceListing"].replace("￥", ""))
    assert max(map(price, p1)) <= min(map(price, p2))


@pytest.mark.parametrize(
    "params,expected_ids",
    [
        ({"districtCode": "110105"}, {"H001", "H002", "H004", "H005", "H007", "H008", "H009", "H010"}),
        ({"districtCode": "110108"}, {"H003"}),
        ({"paymentType": "年付"}, {"H002"}),
        ({"cityCode": "1101"}, set(f"H{i:03d}" for i in range(1, 11))),
    ],
)
def test_search_filter(client: TestClient, params: dict, expected_ids: set[str]) -> None:
    """按地区/付款方式筛选。"""
    resp = client.get("/house/search", params={"page": 1, "limit": 100, **params})
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert set(r["id"] for r in data["records"]) == expected_ids
    assert data["total"] == len(expected_ids)


@pytest.mark.parametrize(
    "min_rent,max_rent,expected_total",
    [
        (None, 2000, 3),      # 1900/1800/1950
        (3000, None, 4),      # 3990/5200/4300/3200
        (2000, 3000, 3),      # 2600/2100/2400
        (10000, None, 0),
    ],
)
def test_search_rent_range(client: TestClient, min_rent: int | None, max_rent: int | None, expected_total: int) -> None:
    params: dict = {"page": 1, "limit": 100}
    if min_rent is not None:
        params["minRent"] = min_rent
    if max_rent is not None:
        params["maxRent"] = max_rent
    resp = client.get("/house/search", params=params)
    assert resp.status_code == 200
    assert resp.json()["data"]["total"] == expected_total


def _prices(client: TestClient, order_by: str, order_type: str) -> list[int]:
    resp = client.get(
        "/house/search",
        params={"page": 1, "limit": 100, "orderBy": order_by, "orderType": order_type},
    )
    assert resp.status_code == 200
    return [int(r["rentPriceListing"].replace("￥", "")) for r in resp.json()["data"]["records"]]


def test_search_sort_price(client: TestClient) -> None:
    asc_prices = _prices(client, "price", "asc")
    desc_prices = _prices(client, "price", "desc")
    assert asc_prices == sorted(asc_prices)
    assert desc_prices == sorted(desc_prices, reverse=True)


@pytest.mark.parametrize(
    "order_by,invalid",
    [("area", False), ("price", False), ("garbage", False)],  # 非法值回退默认升序
)
def test_search_sort_area_and_invalid(client: TestClient, order_by: str, invalid: bool) -> None:
    resp = client.get(
        "/house/search",
        params={"page": 1, "limit": 100, "orderBy": order_by, "orderType": "desc"},
    )
    assert resp.status_code == 200
    ids = [r["id"] for r in resp.json()["data"]["records"]]
    assert len(ids) == 10
    if order_by == "area":
        # 面积降序：78 > 55 > 42 > 40 ...
        assert ids[0] == "H004"


@pytest.mark.parametrize(
    "house_id,expected_title",
    [("H001", "房东直租，巴拉巴拉卡…"), ("H002", "朝阳·福瑞公寓-主卧独卫带阳台")],
)
def test_detail(client: TestClient, house_id: str, expected_title: str) -> None:
    resp = client.get("/house/detail", params={"id": house_id})
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert data["houseTitle"] == expected_title
    # 详情扩展字段（对齐 IRentRoomDetail）
    assert set(data) >= {
        "housePicture", "distance_info", "rentTerm", "metaInfo",
        "discounts", "householdItem", "support", "rentInfo",
    }
    assert isinstance(data["housePicture"], list)


def test_detail_not_found(client: TestClient) -> None:
    assert client.get("/house/detail", params={"id": "NOT_EXIST"}).status_code == 404


def test_nearby_houses(client: TestClient) -> None:
    resp = client.get("/house/nearbyHouses")
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert len(data) == 8
    assert [item["id"] for item in data] == [f"H{i:03d}" for i in range(1, 9)]
