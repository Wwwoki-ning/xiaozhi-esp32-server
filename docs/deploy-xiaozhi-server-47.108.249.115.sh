#!/bin/bash
# 在阿里云 ECS (Ubuntu) 上一键部署小智服务端（使用本仓库 mianhuatang 的配置）
# 服务器 IP 请修改下面 SERVER_IP，然后 SSH 连接服务器后运行: bash deploy-xiaozhi-server-47.108.249.115.sh
# 本脚本会从 GitHub Wwwoki-ning/mianhuatang 拉取 docker-compose 和 data/.config.yaml 模板

set -e
SERVER_IP="${SERVER_IP:-47.108.249.115}"
REPO_RAW="https://raw.githubusercontent.com/Wwwoki-ning/mianhuatang/main"
INSTALL_DIR="${INSTALL_DIR:-/opt/xiaozhi-server}"

echo "===== 1. 安装 Docker（若已安装会跳过）====="
if ! command -v docker &> /dev/null; then
  curl -fsSL https://get.docker.com | sh
  systemctl enable docker
  systemctl start docker
else
  echo "Docker 已安装"
fi

echo "===== 2. 创建目录 ====="
mkdir -p "$INSTALL_DIR/data" "$INSTALL_DIR/music" "$INSTALL_DIR/models/SenseVoiceSmall"
cd "$INSTALL_DIR"

echo "===== 3. 下载 docker-compose.yml（来自 mianhuatang 仓库）====="
wget -q -O docker-compose.yml "${REPO_RAW}/docker-compose.yml" || {
  echo "若 GitHub 较慢，请从本仓库手动下载 docker-compose.yml 放到 $INSTALL_DIR"
  exit 1
}

echo "===== 4. 下载配置模板到 data/.config.yaml（阿里云 ASR + 智谱 LLM + 棉花糖人设）====="
wget -q -O data/.config.yaml "${REPO_RAW}/docs/data-config-aliyun-asr.yaml" || {
  echo "若下载失败，请将仓库中 docs/data-config-aliyun-asr.yaml 复制为 $INSTALL_DIR/data/.config.yaml"
  exit 1
}

echo "===== 5. 将配置中的服务器地址改为本机公网 IP: $SERVER_IP ====="
sed -i "s|YOUR_SERVER_IP|${SERVER_IP}|g" data/.config.yaml

echo "===== 6. 下载语音识别模型 SenseVoiceSmall（约 200MB，请耐心等待）====="
if [ ! -f "models/SenseVoiceSmall/model.pt" ]; then
  wget -O models/SenseVoiceSmall/model.pt "https://modelscope.cn/models/iic/SenseVoiceSmall/resolve/master/model.pt" || {
    echo "模型下载失败可稍后手动下载并放到 $INSTALL_DIR/models/SenseVoiceSmall/model.pt"
    echo "下载地址: https://modelscope.cn/models/iic/SenseVoiceSmall"
    exit 1
  }
else
  echo "model.pt 已存在，跳过下载"
fi

echo "===== 7. 使用官方镜像启动（未 clone 代码时无法 build :local，故此处用官方镜像）====="
sed -i 's|xiaozhi-esp32-server:local|ghcr.nju.edu.cn/xinnan-tech/xiaozhi-esp32-server:server_latest|g' docker-compose.yml
docker compose up -d

echo ""
echo "===== 部署完成 ====="
echo "请确认阿里云安全组已放行 8000、8003 端口。"
echo "在浏览器访问: http://${SERVER_IP}:8003/xiaozhi/ota/"
echo "查看日志: docker logs -f xiaozhi-esp32-server"
echo "固件 CONFIG_OTA_URL 请改为: http://${SERVER_IP}:8003/xiaozhi/ota/"
