#!/bin/bash
# DNF 86幻境 服务端启动入口
set -m

# 关键：设置库搜索路径（game 依赖 libnxencryption.so 等在 game 目录下）
export LD_LIBRARY_PATH=/home/neople/game:/lib:/usr/lib:/usr/local/lib

echo "=========================================="
echo "  DNF 86幻境 服务端启动中..."
echo "=========================================="

# 1. 初始化 MySQL 运行目录
mkdir -p /var/run/mysqld /var/lib/mysql
chown -R mysql:mysql /var/lib/mysql /var/run/mysqld

# 2. 启动 MySQL 5.1.73
echo "[1/3] 启动 MySQL..."
if [ ! -d /var/lib/mysql/mysql ]; then
    echo "首次启动，初始化数据库..."
    mysql_install_db --user=mysql --datadir=/var/lib/mysql >/dev/null 2>&1
fi
mysqld_safe --datadir=/var/lib/mysql \
            --pid-file=/var/run/mysqld/mysqld.pid \
            > /var/log/mysqld.log 2>&1 &

# 等待 MySQL 就绪
for i in $(seq 1 30); do
    if mysqladmin -uroot ping >/dev/null 2>&1; then
        echo "MySQL 已就绪"
        break
    fi
    sleep 1
done

# 设置 root 密码（若无密码）
mysql -uroot -e "SET PASSWORD FOR 'root'@'localhost' = PASSWORD('root');" 2>/dev/null
mysql -uroot -proot -e "GRANT ALL PRIVILEGES ON *.* TO 'game'@'localhost' IDENTIFIED BY 'uu5!^%jg'; FLUSH PRIVILEGES;" 2>/dev/null

# 关键修复：把 db_connect 表的 db_ip 改成 127.0.0.1（容器内 MySQL 在本地）
# 原始数据里 db_ip 写死为宿主机 IP 192.168.200.131，容器化后必须改回 127.0.0.1
echo "[1.5/3] 修复 db_connect 表 db_ip -> 127.0.0.1 ..."
mysql -uroot -proot -e "UPDATE d_taiwan.db_connect SET db_ip='127.0.0.1';" 2>/dev/null

# 对外 IP 处理：cain01.cfg 里的所有对外 IP 字段都用 PUBLIC_IP（客户端连接地址）
# 关键：不止 ip=，还有 stun_ip / relay_ip / udp_ip_of_hades / ipg_ip / nxj_ipg_ip
# 这些字段写死内网 IP 会导致客户端选角色后连 STUN/relay 失败（报 46346）
PUBLIC_IP=${PUBLIC_IP:-127.0.0.1}
echo "[1.6/3] 设置对外 IP = $PUBLIC_IP ..."
if [ -f /home/neople/game/cfg/cain01.cfg ]; then
    sed -i "s/^ip = .*/ip = $PUBLIC_IP/" /home/neople/game/cfg/cain01.cfg
    sed -i "s/^stun_ip= .*/stun_ip= $PUBLIC_IP/" /home/neople/game/cfg/cain01.cfg
    sed -i "s/^relay_ip = .*/relay_ip = $PUBLIC_IP/" /home/neople/game/cfg/cain01.cfg
    sed -i "s/^udp_ip_of_hades = .*/udp_ip_of_hades = $PUBLIC_IP/" /home/neople/game/cfg/cain01.cfg
    sed -i "s/^ipg_ip = .*/ipg_ip = $PUBLIC_IP/" /home/neople/game/cfg/cain01.cfg
    sed -i "s/^nxj_ipg_ip = .*/nxj_ipg_ip = $PUBLIC_IP/" /home/neople/game/cfg/cain01.cfg
fi

# 关键：确保 channel_info.etc 三个副本都是非空（bridge/game 依赖它，否则 Init ChannelType 失败）
echo "[1.7/3] 初始化 channel_info.etc ..."
CHINFO_SRC=/home/neople/bridge/cfg/channel_info.etc
if [ -s "$CHINFO_SRC" ]; then
    cp -f "$CHINFO_SRC" /home/neople/channel/channel_info/channel_info.etc
    cp -f "$CHINFO_SRC" /home/neople/game/channel_info/channel_info.etc
    echo "channel_info.etc 已初始化（$(wc -c < "$CHINFO_SRC") 字节）"
fi

# 检查 PVF 文件（Script.pvf 不进镜像，由用户挂载 volume 提供）
echo "[1.8/3] 检查 PVF 文件 ..."
if [ ! -f /home/neople/game/Script.pvf ]; then
    echo "=========================================="
    echo "  错误：缺少 PVF 文件！"
    echo "  Script.pvf 不进镜像，需要你挂载到容器："
    echo "  -v /你的路径/Script.pvf:/home/neople/game/Script.pvf"
    echo "=========================================="
    exit 1
fi
echo "PVF 已就绪（$(du -h /home/neople/game/Script.pvf | cut -f1)）"

# 3. 启动所有 DNF 服务
echo "[2/3] 启动 DNF 服务..."
cd /root
./run

# 4. 前台保持运行（防止容器退出）
echo "[3/3] 服务启动完成，容器保持运行"
echo "=========================================="
echo "  DNF 86幻境 服务端已启动"
echo "  MySQL: 端口 3306 (root/root, game/uu5!^%jg)"
echo "  游戏端口: 7000/7001/10011/30603/30803"
echo "=========================================="

# 等待任意子进程（保持容器存活）
while true; do
    sleep 60
done
