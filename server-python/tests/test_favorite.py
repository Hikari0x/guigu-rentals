"""收藏与浏览历史测试：toggle / 列表分页 / 幂等移除 / 去重 / 鉴权。"""
import pytest

from .conftest import TestClient, login_headers


def test_favorite_toggle(client: TestClient) -> None:
    headers = login_headers(client)
    on = client.post("/auth/house/favorite", headers=headers, json={"houseId": "H001"})
    assert on.status_code == 200 and on.json()["data"]["favorited"] is True

    listing = client.get("/auth/house/favorites", headers=headers)
    assert listing.status_code == 200
    data = listing.json()["data"]
    assert data["total"] == 1
    assert data["records"][0]["id"] == "H001"
    assert data["records"][0]["favoritedAt"] > 0

    off = client.post("/auth/house/favorite", headers=headers, json={"houseId": "H001"})
    assert off.json()["data"]["favorited"] is False
    assert client.get("/auth/house/favorites", headers=headers).json()["data"]["total"] == 0


def test_favorite_remove_idempotent(client: TestClient) -> None:
    headers = login_headers(client)
    client.post("/auth/house/favorite", headers=headers, json={"houseId": "H002"})
    first = client.delete("/auth/house/favorite/H002", headers=headers)
    assert first.json()["data"]["removed"] is True
    second = client.delete("/auth/house/favorite/H002", headers=headers)
    assert second.json()["data"]["removed"] is False  # 幂等


def test_favorite_isolation_and_pagination(client: TestClient) -> None:
    """收藏按用户隔离；分页正确。"""
    h1 = login_headers(client, "13800000001")
    h2 = login_headers(client, "13800000002")
    for hid in ("H001", "H002", "H003"):
        assert client.post("/auth/house/favorite", headers=h1, json={"houseId": hid}).status_code == 200
    assert client.get("/auth/house/favorites", headers=h2).json()["data"]["total"] == 0

    page1 = client.get("/auth/house/favorites", headers=h1, params={"page": 1, "limit": 2}).json()["data"]
    page2 = client.get("/auth/house/favorites", headers=h1, params={"page": 2, "limit": 2}).json()["data"]
    assert page1["total"] == 3 and len(page1["records"]) == 2 and len(page2["records"]) == 1
    ids1 = {r["id"] for r in page1["records"]}
    ids2 = {r["id"] for r in page2["records"]}
    assert not ids1 & ids2 and ids1 | ids2 == {"H001", "H002", "H003"}


def test_favorite_unknown_house_rejected(client: TestClient) -> None:
    headers = login_headers(client)
    assert client.post("/auth/house/favorite", headers=headers, json={"houseId": "UNKNOWN"}).status_code == 404


@pytest.mark.parametrize(
    "path,method",
    [
        ("/auth/house/favorite", "post"),
        ("/auth/house/favorites", "get"),
        ("/auth/house/browseHistory", "post"),
        ("/auth/house/browseHistory", "get"),
    ],
)
def test_favorite_requires_token(client: TestClient, path: str, method: str) -> None:
    kwargs = {"json": {"houseId": "H001"}} if method == "post" else {}
    assert getattr(client, method)(path, **kwargs).status_code == 401


def test_browse_history_dedup_and_order(client: TestClient) -> None:
    """重复浏览同一房源去重；浏览顺序按时间倒序。"""
    headers = login_headers(client)
    client.post("/auth/house/browseHistory", headers=headers, json={"houseId": "H001"})
    client.post("/auth/house/browseHistory", headers=headers, json={"houseId": "H002"})
    again = client.post("/auth/house/browseHistory", headers=headers, json={"houseId": "H001"})
    assert again.status_code == 200

    data = client.get("/auth/house/browseHistory", headers=headers).json()["data"]
    assert data["total"] == 2  # H001 去重
    assert [r["id"] for r in data["records"]] == ["H001", "H002"]  # 最近浏览在前


def test_browse_history_pagination(client: TestClient) -> None:
    headers = login_headers(client)
    for n in range(1, 6):
        client.post("/auth/house/browseHistory", headers=headers, json={"houseId": f"H{n:03d}"})
    page = client.get("/auth/house/browseHistory", headers=headers, params={"page": 2, "limit": 2}).json()["data"]
    assert page["total"] == 5 and len(page["records"]) == 2
    assert page["records"][0]["id"] == "H003"  # 浏览顺序 H005..H001 倒序，第二页从 H003 开始


def test_browse_history_unknown_house_rejected(client: TestClient) -> None:
    headers = login_headers(client)
    assert client.post("/auth/house/browseHistory", headers=headers, json={"houseId": "NOPE"}).status_code == 404


def test_favorite_excludes_delisted(client: TestClient) -> None:
    """下架房源不再出现在收藏列表（演示用户名下 H001 下架后）。"""
    demo = login_headers(client, "17600000000")  # H001 的房东
    user = login_headers(client, "13800000001")
    client.post("/auth/house/favorite", headers=user, json={"houseId": "H001"})
    assert client.get("/auth/house/favorites", headers=user).json()["data"]["total"] == 1
    assert client.delete("/auth/house/delist", headers=demo, params={"id": "H001"}).status_code == 200
    assert client.get("/auth/house/favorites", headers=user).json()["data"]["total"] == 0
