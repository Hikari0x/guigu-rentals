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
    """房源 id 不存在时预约被拒绝（404，houseId 强校验）。"""
    headers = login_headers(client)
    assert client.post(
        "/auth/house/reservation", headers=headers, json=_book_payload(house_id="UNKNOWN")
    ).status_code == 404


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


# ---------- 状态机测试 ----------


def _book(client: TestClient, headers: dict, house_id: str = "H002") -> int:
    resp = client.post("/auth/house/reservation", headers=headers, json=_book_payload(house_id=house_id))
    assert resp.status_code == 200
    return resp.json()["data"]["id"]


def _status(client: TestClient, headers: dict, rid: int, target: str):
    return client.put(
        "/auth/house/reservation/status", headers=headers, json={"id": rid, "status": target}
    )


def test_history_contains_status(client: TestClient) -> None:
    headers = login_headers(client)
    _book(client, headers)
    record = client.get("/auth/house/history", headers=headers).json()["data"][0]
    assert record["status"] == "pending"


def test_cancel_by_booker(client: TestClient) -> None:
    """预约人可取消 pending 预约；取消后房东不能再确认。"""
    owner = login_headers(client, "17600000000")  # H002 归演示用户
    booker = login_headers(client)
    rid = _book(client, booker, house_id="H002")
    resp = _status(client, booker, rid, "cancelled")
    assert resp.status_code == 200 and resp.json()["data"]["status"] == "cancelled"
    history = client.get("/auth/house/history", headers=booker).json()["data"]
    assert history[0]["status"] == "cancelled"
    # cancelled -> confirmed 非法流转（房东操作返回 400）
    assert _status(client, owner, rid, "confirmed").status_code == 400
    # 预约人无权确认（403，权限先于流转校验）
    assert _status(client, booker, rid, "confirmed").status_code == 403


def test_owner_confirm_then_complete(client: TestClient) -> None:
    """房东确认 → 完成的正向链路；预约人不能确认。"""
    owner = login_headers(client, "17600000000")  # H001 归演示用户
    booker = login_headers(client)
    rid = _book(client, booker, house_id="H001")

    assert _status(client, booker, rid, "confirmed").status_code == 403  # 预约人不能确认
    assert _status(client, owner, rid, "confirmed").status_code == 200
    assert _status(client, owner, rid, "completed").status_code == 200
    assert _status(client, owner, rid, "completed").status_code == 400  # 重复完成非法


def test_status_permission_enforced(client: TestClient) -> None:
    """第三方既非预约人也非房东，任何流转都被拒绝。"""
    owner = login_headers(client, "17600000000")  # H001 房东
    booker = login_headers(client, "13800000001")
    stranger = login_headers(client, "13800000002")
    rid = _book(client, booker, house_id="H001")

    assert _status(client, stranger, rid, "confirmed").status_code == 403
    assert _status(client, stranger, rid, "cancelled").status_code == 403
    assert _status(client, booker, rid, "confirmed").status_code == 403
    # 平台房源（ownerId 为空）无人能确认
    rid2 = _book(client, booker, house_id="H003")
    assert _status(client, stranger, rid2, "confirmed").status_code == 403


def test_status_not_found_and_invalid_target(client: TestClient) -> None:
    headers = login_headers(client)
    assert _status(client, headers, 99999, "cancelled").status_code == 404
    rid = _book(client, headers)
    assert _status(client, headers, rid, "pending").status_code == 400  # 非法目标状态


def test_cancel_confirmed_allowed(client: TestClient) -> None:
    """已确认的预约仍可被预约人取消。"""
    owner = login_headers(client, "17600000000")
    booker = login_headers(client)
    rid = _book(client, booker, house_id="H001")
    assert _status(client, owner, rid, "confirmed").status_code == 200
    assert _status(client, booker, rid, "cancelled").status_code == 200


def test_reservation_status_requires_token(client: TestClient) -> None:
    resp = client.put("/auth/house/reservation/status", json={"id": 1, "status": "cancelled"})
    assert resp.status_code == 401
