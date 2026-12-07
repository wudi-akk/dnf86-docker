#!/bin/bash
# DNF 86幻境 Docker 镜像构建脚本（在宿主机 192.168.200.131 上执行）
# 流程：停服务+停MySQL → 复制数据 → 构建镜像 → 重启服务
set -e

BUILD_DIR=/root/dnf86-build
IMAGE_NAME=dnf86
IMAGE_TAG=v1.1

echo "=== 0. 停服务 + 停 MySQL（保证数据一致）==="
cd /root && ./stop 2>/dev/null || true
sleep 2
mysqladmin -uroot -proot shutdown 2>/dev/null || \
  (pkill -9 -f mysqld_safe 2>/dev/null; sleep 1; MPID=$(pgrep -x mysqld|head -1); [ -n "$MPID" ] && kill -9 $MPID; sleep 3)
echo "服务已停止"

echo "=== 1. 准备构建目录 ==="
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "=== 2. 复制服务端 /home/neople（排除 PVF，约 500M）==="
cp -a /home/neople "$BUILD_DIR/neople"
# PVF 文件（Script.pvf）不进镜像，由用户自行挂载 volume 提供
rm -f "$BUILD_DIR/neople/game/Script.pvf"
echo "已排除 Script.pvf（用户自行挂载）"

echo "=== 3. 复制 /dp2 frida 环境（约 117M）==="
cp -a /dp2 "$BUILD_DIR/dp2"

echo "=== 4. 复制启停脚本 ==="
cp -a /root/run /root/stop "$BUILD_DIR/"

echo "=== 5. 复制 MySQL 数据（约 1.2G）==="
cp -a /var/lib/mysql "$BUILD_DIR/mysql-data"

echo "=== 6. 复制 MySQL 5.1.73 二进制 ==="
mkdir -p "$BUILD_DIR/mysql-bin"
cp -a /usr/sbin/mysqld /usr/bin/mysqld_safe /usr/bin/mysql /usr/bin/mysqladmin "$BUILD_DIR/mysql-bin/"
cp -a /usr/share/mysql "$BUILD_DIR/mysql-share" 2>/dev/null || true
cp -a /usr/lib64/mysql "$BUILD_DIR/mysql-lib64" 2>/dev/null || true

echo "=== 7. 复制 32 位库 + DNF 特有库 ==="
mkdir -p "$BUILD_DIR/lib32"
cp -a /lib/ld-linux.so.2 /lib/libstdc++.so.6 /lib/libgcc_s.so.1 /lib/libz.so.1 "$BUILD_DIR/lib32/"
# DNF 特有的 32 位库（game 依赖）
cp -a /lib/libGeoIP.so.1 /lib/libnxencryption.so "$BUILD_DIR/lib32/" 2>/dev/null || true

echo "=== 8. 复制 GeoIP 数据（game 需要，否则 Init GlobalData 失败）==="
mkdir -p "$BUILD_DIR/geoip"
cp -a /usr/local/share/GeoIP/GeoIP.dat "$BUILD_DIR/geoip/"

echo "=== 9. 复制 Dockerfile 和启动脚本 ==="
cp /root/dnf86-docker/Dockerfile "$BUILD_DIR/Dockerfile"
cp /root/dnf86-docker/entrypoint.sh "$BUILD_DIR/entrypoint.sh"

echo "=== 10. 构建镜像（耗时较长，约 5-10 分钟）==="
cd "$BUILD_DIR"
docker build -t "$IMAGE_NAME:$IMAGE_TAG" .

echo "=== 11. 构建完成，重启服务 ==="
cd /root
mkdir -p /var/run/mysqld && chown mysql:mysql /var/run/mysqld
mysqld_safe --datadir=/var/lib/mysql --pid-file=/var/lib/mysql/localhost.localdomain.pid > /tmp/ms.log 2>&1 &
sleep 10
cd /root && setsid bash /tmp/do_run.sh >/dev/null 2>&1 < /dev/null &
echo "服务已重启"

echo "=== 构建完成 ==="
docker images | grep "$IMAGE_NAME"
