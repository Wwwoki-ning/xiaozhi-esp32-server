#!/bin/bash
# 在服务器上运行此脚本：修复中文编码错误后重新构建并启动
# 用法：bash fix-encoding-on-server.sh
# 请在 /opt/mianhuatang 目录下执行，或先 cd /opt/mianhuatang

set -e
BASE="${1:-/opt/mianhuatang}"
if [ ! -f "$BASE/main/xiaozhi-server/app.py" ]; then
  echo "错误：未找到 $BASE/main/xiaozhi-server/app.py，请确认路径或传入正确目录"
  exit 1
fi

echo "===== 1. 修复 auth.py 编码 ====="
sed -i 's/secret_key\.encode()/secret_key.encode("utf-8")/g' "$BASE/main/xiaozhi-server/core/utils/auth.py"

echo "===== 2. 修复 app.py 启动时 UTF-8 环境 ====="
# 在 "import sys" 后插入 os 和 LANG 兜底（若尚未存在）
if ! grep -q 'os.environ.setdefault("LANG"' "$BASE/main/xiaozhi-server/app.py"; then
  sed -i '1a\
import os\
\
# 容器内若 LANG 未设为 UTF-8，可能导致中文编码错误，此处兜底\
if os.environ.get("LANG", "").upper() in ("C", "POSIX", ""):\
    os.environ.setdefault("LANG", "C.UTF-8")\
if os.environ.get("LC_ALL", "").upper() in ("C", "POSIX", ""):\
    os.environ.setdefault("LC_ALL", "C.UTF-8")\
' "$BASE/main/xiaozhi-server/app.py"
fi

echo "===== 3. 重新构建并启动 ====="
cd "$BASE"
docker build -f Dockerfile-server -t xiaozhi-esp32-server:local .
docker compose up -d

echo "===== 完成。查看日志: docker logs xiaozhi-esp32-server --tail 20 ====="
