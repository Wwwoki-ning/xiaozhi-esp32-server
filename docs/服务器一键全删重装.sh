#!/bin/bash
# 服务器上一键：删光旧容器/镜像/项目目录，重新 clone 并部署
# 用法：nohup bash 服务器一键全删重装.sh > /opt/redeploy.log 2>&1 &
# 然后可以关 SSH，过几分钟看 docker ps 或 tail -f /opt/redeploy.log

set -e
DEPLOY_DIR="/opt/mianhuatang"
REPO="https://github.com/Wwwoki-ning/mianhuatang.git"
BRANCH="1.1"

echo "===== 1. 停容器、删镜像 ====="
if [ -d "$DEPLOY_DIR" ]; then
  (cd "$DEPLOY_DIR" && docker compose down --remove-orphans) || true
fi
docker rmi xiaozhi-esp32-server:local 2>/dev/null || true

echo "===== 2. 删掉整个项目目录 ====="
rm -rf "$DEPLOY_DIR"

echo "===== 3. 重新 clone 代码 ====="
cd /opt
git clone -b "$BRANCH" "$REPO"
cd "$DEPLOY_DIR"

echo "===== 4. 建 data/bin、构建并启动 ====="
mkdir -p data/bin
docker build -f Dockerfile-server -t xiaozhi-esp32-server:local .
docker compose up -d

echo "===== 完成。看日志: docker logs xiaozhi-esp32-server --tail 30 ====="
