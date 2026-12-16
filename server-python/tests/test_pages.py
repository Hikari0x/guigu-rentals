"""展示页接口测试：/home/info、/service/info、/discover/info、/health。"""
import pytest

from .conftest import TestClient


def test_health(client: TestClient) -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ok"}


@pytest.mark.parametrize(
    "path,expected_keys",
    [
        ("/home/info", {"bannerList", "navList", "tileList", "planList", "adPicture"}),
        (
            "/service/info",
            {
                "vipServiceList",
                "homeServiceList",
                "serviceActivity",
                "newcomerZone",
                "cleaningServiceInfo",
            },
        ),
        ("/discover/info", {"danMuList1", "danMuList2", "postZone", "benefits"}),
    ],
)
def test_page_info_success(client: TestClient, path: str, expected_keys: set[str]) -> None:
    """三个展示页均返回公共包装且与前端 TS 接口字段一致。"""
    resp = client.get(path)
    assert resp.status_code == 200
    body = resp.json()
    assert body["code"] == 200 and body["ok"] is True
    assert set(body["data"].keys()) == expected_keys


def test_home_list_shapes(client: TestClient) -> None:
    """首页各列表条目的字段结构与 IBannerItem/INavItem 等一致。"""
    data = client.get("/home/info").json()["data"]
    assert set(data["bannerList"][0]) == {"id", "name", "imageURL"}
    assert set(data["navList"][0]) == {"id", "title", "imageURL"}
    assert set(data["tileList"][0]) == {"id", "imageURL", "title", "sub_title"}
    assert set(data["planList"][0]) == {"id", "imageURL"}
    assert len(data["navList"]) == 8
