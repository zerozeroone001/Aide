# Client 中文编码与文案约束

## 目标
避免 Flutter 客户端出现中文乱码、替换字符（`�`）和混乱文案。

## 强制约束
1. 所有文本源码文件必须是 UTF-8 编码。
2. 任何 `.dart/.yaml/.md` 文件中禁止出现 `�`（U+FFFD）。
3. 新增或修改中文文案时，必须在 Windows PowerShell 使用显式编码写文件：
   - `Set-Content -Encoding utf8`
4. 提交前必须执行编码检查脚本：
   - `powershell -ExecutionPolicy Bypass -File tools/check_client_utf8.ps1`

## 推荐做法
1. 优先在 IDE 中将文件编码固定为 UTF-8。
2. 尽量使用直接中文文案，避免手工写错误转义串。
3. 文案集中管理（后续可迁移到 i18n ARB），减少散落硬编码。

## 排查步骤
1. 运行编码脚本，先修复非 UTF-8 文件。
2. 使用全文检索定位疑似乱码模式：`�`、`锟`、异常连续生僻字。
3. 修复后执行热重载并检查关键页面（侧边栏、技能页、任务页）。
