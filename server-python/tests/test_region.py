"""省市区联动接口测试：/province、/city、/area。"""
import pytest

from .conftest import TestClient


def test_get_provinces(client: TestClient) -> None:
    resp = client.get("/province")
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert data == [
        {"code": "11", "name": "北京市"},
        {"code": "31", "name": "上海市"},
        {"code": "33", "name": "浙江省"},
        {"code": "44", "name": "广东省"},
    ]


@pytest.mark.parametrize(
    "province_code,expected_codes",
    [
        ("11", ["1101"]),
        ("31", ["3101"]),
        ("44", ["4401", "4403"]),
        ("33", ["3301"]),
        ("99", []),  # 不存在的省份返回空列表
    ],
)
def test_get_cities(client: TestClient, province_code: str, expected_codes: list[str]) -> None:
    resp = client.get("/city", params={"provinceCode": province_code})
    assert resp.status_code == 200
    codes = [item["code"] for item in resp.json()["data"]]
    assert codes == expected_codes
    for item in resp.json()["data"]:
        assert set(item) == {"code", "name", "provinceCode"}
        assert item["provinceCode"] == province_code


@pytest.mark.parametrize(
    "city_code,expected_count",
    [("1101", 3), ("4403", 1), ("3301", 1), ("9999", 0)],
)
def test_get_districts(client: TestClient, city_code: str, expected_count: int) -> None:
    resp = client.get("/area", params={"cityCode": city_code})
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert len(data) == expected_count
    for item in data:
        assert item["cityCode"] == city_code
        assert set(item) == {"code", "name", "cityCode", "provinceCode"}


def test_city_requires_param(client: TestClient) -> None:
    """缺少 provinceCode 时校验失败（422）。"""
    assert client.get("/city").status_code == 422
    assert client.get("/area").status_code == 422
