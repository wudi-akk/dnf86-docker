# DNF 86幻境 服务端 Docker 镜像

86幻境（DNF 86 版私服）服务端的一键部署 Docker 镜像。打包了完整的服务端程序、MySQL 数据库、以及所有已知问题的修复。

## 快速开始

```bash
# 拉取镜像
docker pull ghcr.io/wudi-akk/dnf86-docker:v1.0

# 启动
docker run -d \
  --name dnf86 \
  -p 3306:3306 \
  -p 7000:7000 \
  -p 7001:7001 \
  -p 7200:7200 \
  -p 10011:10011 \
  -p 30603:30603 \
  -p 30803:30803 \
  -p 30303:30303 \
  -p 30403:30403 \
  -p 20011:20011 \
  -p 2311:2311/udp \
  -p 2312:2312/udp \
  -p 2313:2313/udp \
  --shm-size=1g \
  --restart=unless-stopped \
  ghcr.io/wudi-akk/dnf86-docker:v1.0
```

## 端口说明

| 端口 | 服务 | 协议 |
|---|---|---|
| 3306 | MySQL（账号 root/root，game/uu5!^%jg） | TCP |
| 7000 | df_bridge_r 登录网关 | TCP/UDP |
| 7001 | df_channel_r 频道/选服 | TCP/UDP |
| 7200 | df_relay_r 决斗场中继 | TCP/UDP |
| 10011 | df_game_r ch.11 游戏频道 | TCP |
| 11011 | df_game_r ch.11 UDP | UDP |
| 30603 | df_point_r 点券拍卖 | TCP |
| 30803 | df_auction_r 金币拍卖 | TCP |
| 30303 | df_monitor_r 监控 | TCP |
| 30403 | df_guild_r 公会 | TCP |
| 20011 | exchange 金币寄售 | TCP |
| 2311-2313 | df_stun_r STUN 打洞 | UDP |

## 环境变量

| 变量 | 说明 | 默认 |
|---|---|---|
| PUBLIC_IP | 服务端对外 IP（客户端连接地址） | 容器内网 IP |

## 客户端连接

1. 下载 86幻境客户端
2. 用 WELX 配置工具，把数据库 IP/端口指向服务端地址
3. 登录游戏

## 已包含的修复

- 邮件即时加载（哨兵游标修复：postal/letter 表自增 ID 已抬升）
- 邮件即时推送（frida 补丁，每 15 秒检测新邮件并通知在线玩家）
- 拍卖行月表补齐（2026-2027 年 auction_history 月表）
- 金币寄售/拍卖行服务正常启动

## 从源码构建

```bash
# 需要一台已部署好 86幻境服务端的宿主机
# 把 Dockerfile、entrypoint.sh、build.sh 放到宿主机
bash build.sh
```

## 目录结构

```
/home/neople/     # 服务端全套程序（16 个服务）
/dp2/             # frida 注入环境 + 邮件补丁
/var/lib/mysql/   # MySQL 5.1.73 数据（30 个库）
/root/run         # 启动脚本
/root/stop        # 停止脚本
```
