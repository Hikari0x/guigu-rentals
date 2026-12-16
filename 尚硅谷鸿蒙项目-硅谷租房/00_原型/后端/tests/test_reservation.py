"""预约接口测试：预约看房、查询预约记录（均需 token）。"""
import pytest

from .conftest import TestClient, login_headers


def _book_payload(house_id: str = "H002", comment: str = "晚上看房") -> dict:
    return {
        "name": "张三",
        "date": "11/22",
        "houseId": house_id,
        "phone": "13800138000",
        "comment": comment,
    }


def test_book_and_history(client: TestClient) -> None:
    headers = login_headers(client)
    resp = client.post("/auth/house/reservation", headers=headers, json=_book_payload())
    assert resp.status_code == 200
    assert isinstance(resp.json()["data"]["id"], int)

    history = client.get("/auth/house/history", headers=headers)
    assert history.status_code == 200
    records = history.json()["data"]
    assert len(records) == 1
    record = records[0]
    assert record["houseId"] == "H002"
    assert record["title"] == "朝阳·福瑞公寓-主卧独卫带阳台"
    assert record["rentPrice"] == "￥3990"
    assert record["comment"] == "晚上看房"
    assert record["img"].startswith("http")


@pytest.mark.parametrize(
    "comments",
    [["第一次", "第二次"], ["a", "b", "c"]],
)
def test_history_order_and_isolation(client: TestClient, comments: list[str]) -> None:
    """多次预约按 id 倒序返回；不同用户之间数据隔离。"""
    h1 = login_headers(client, "13800000001")
    for c in comments:
        assert client.post(
            "/auth/house/reservation", headers=h1, json=_book_payload(comment=c)
        ).status_code == 200
    records = client.get("/auth/house/history", headers=h1).json()["data"]
    assert [r["comment"] for r in records] == list(reversed(comments))

    h2 = login_headers(client, "13800000002")
    other = client.get("/auth/house/history", headers=h2).json()["data"]
    assert other == []


def test_book_requires_token(client: TestClient) -> None:
    assert client.post("/auth/house/reservation", json=_book_payload()).status_code == 401
    assert client.get("/auth/house/history").status_code == 401


def test_book_invalid_house(client: TestClient) -> None:
    """房源 id 不存在时仍可预约（houseId 为字符串外键业务校验），history 中标题为空。"""
    headers = login_headers(client)
    assert client.post(
        "/auth/house/reservation", headers=headers, json=_book_payload(house_id="UNKNOWN")
    ).status_code == 200
    record = client.get("/auth/house/history", headers=headers).json()["data"][0]
    assert record["title"] == "" and record["img"] == ""


@pytest.mark.parametrize(
    "payload_override",
    [
        {"houseId": ""},
        {"name": "", "phone": ""},  # 空字段允许，field 有默认值
        {"comment": "带备注"},
    ],
)
def test_book_payload_variants(client: TestClient, payload_override: dict) -> None:
    headers = login_headers(client)
    payload = {**_book_payload(), **payload_override}
    resp = client.post("/auth/house/reservation", headers=headers, json=payload)
    if payload_override.get("houseId") == "":
        assert resp.status_code == 422  # houseId 有 min_length=1 约束
    else:
        assert resp.status_code == 200
