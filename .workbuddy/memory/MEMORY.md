# 项目长期约定 · guigu-rentals

## 技术决策

- 单仓多工程，文档即契约：`contracts/openapi.yaml`（OpenAPI 3.1）是唯一事实源；Apifox 只是调试视图，不反向导出覆盖。
- 三端：`web`（Vue3 + Vite + TS）、`server`（Python / FastAPI）、`harmony`（ArkTS / ArkUI）。后端用 Python 是用户明确选定。
- 后端采用**可替换实现**：`server/`（Python，基线）与 `server-java/`（Java 占位）二选一启动，都监听 `:6060`，都过 `make contract-test`。**不是双服务协同**，不并行、不互调、不共享 DB、不加网关。
- 生成物禁止手改：`web/src/generated/`、`harmony/entry/src/main/ets/generated/`、`contracts/generated/manifest.json`。改契约的顺序：openapi.yaml → `make codegen` → 改实现。
- 响应包装 `{code,message,data,ok}`，错误体 `{"detail"}`；鉴权 header 名是 `token`（非 Bearer）。字段例外见 `contracts/field-mapping.md`。

## 协作偏好（重要）

用户对积分/token 消耗敏感，2026-12-02 明确表达过不满。必须遵守：

1. **只回答问题就只回答**，不自动开工；建文件、装依赖、跑测试前先说一声或得到明确指令。
2. **一次只做一个阶段**，做完就停，等确认再继续；不要把选型回答当成「全部开工」的授权。
3. 子代理、大文件解析、批量验证这类重活，先说明代价再动手；能一次 Grep 解决就不要扫全库。
4. 纯方案讨论用快速问答模式，不动文件、不跑命令。
5. 未拍板的决策不要擅自替用户定（例如 `server` → `backend` 改名）。
