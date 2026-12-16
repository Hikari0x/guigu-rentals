"""启动脚本：python run.py 即可在 6060 端口启动服务。

端口 6060 与 Apifox 文档、鸿蒙前端 request 配置的 baseURL 保持一致。
"""
from __future__ import annotations

import uvicorn

if __name__ == "__main__":
    uvicorn.run("app.main:app", host="0.0.0.0", port=6060, reload=False)
