# DNF 86幻境 服务端 Docker 镜像

86幻境（DNF 86 版私服）服务端的一键部署 Docker 镜像。打包了完整的服务端程序（16 个服务）、MySQL 5.1.73 数据库（30 个库）、frida 邮件推送补丁，以及所有已知问题的修复。

> **镜像地址**：`ghcr.io/wudi-akk/dnf86-docker:v1.0`
>
> **重要**：PVF 文件（`Script.pvf`，约 598M）**不打包进镜像**，需自行准备并挂载（见下文「PVF 挂载」）。

---

## 一、快速启动

### 准备 PVF 文件（必须先做）

镜像不含 `Script.pvf`，需自行准备一份放到服务器，启动时挂载进容器。

```bash
# 把 Script.pvf 放到服务器（例如 /root/Script.pvf），后面挂载用
```

### 方式 A：docker run（推荐，一条命令）

```bash
docker run -d \
  --name dnf86 \
  --restart=unless-stopped \
  --shm-size=1g \
  -e PUBLIC_IP=你的服务器公网IP \
  -v /root/Script.pvf:/home/neople/game/Script.pvf \
  -p 3306:3306 \
  -p 7000:7000 \
  -p 7001:7001 \
  -p 7200:7200 \
  -p 10011:10011 \
  -p 11011:11011/udp \
  -p 30603:30603 \
  -p 30803:30803 \
  -p 30303:30303 \
  -p 30403:30403 \
  -p 20011:20011 \
  -p 2311:2311/udp \
  -p 2312:2312/udp \
  -p 2313:2313/udp \
  ghcr.io/wudi-akk/dnf86-docker:v1.0
```

> `-v /root/Script.pvf:/home/neople/game/Script.pvf` 就是把你的 PVF 挂载进容器。路径换成你的实际路径。

### 方式 B：docker-compose（推荐用于持久化部署）

先下载本仓库的 `docker-compose.yml`，把其中的 `PUBLIC_IP` 改成你的服务器 IP，把 `./Script.pvf` 改成你的 PVF 实际路径，然后：

```bash
docker compose up -d
```

---

## 二、端口清单

> 客户端只需连接下列 TCP/UDP 端口；其余为服务端内部端口，容器内自动打通，无需映射。

| 端口 | 服务 | 协议 | 用途 |
|---|---|---|---|
| 3306 | MySQL | TCP | 数据库（账号 root/root，game/uu5!^%jg） |
| 7000 | df_bridge_r | TCP/UDP | 登录网关 |
| 7001 | df_channel_r | TCP/UDP | 频道列表 / 选服 |
| 7200 | df_relay_r | TCP/UDP | 决斗场 / PVP 中继 |
| 10011 | df_game_r ch.11 | TCP | 游戏频道数据 |
| 11011 | df_game_r ch.11 | UDP | 频道战斗与房间同步 |
| 30603 | df_point_r | TCP | 点券拍卖 |
| 30803 | df_auction_r | TCP | 金币拍卖 |
| 30303 | df_monitor_r | TCP | 监控 |
| 30403 | df_guild_r | TCP | 公会 |
| 20011 | exchange | TCP | 金币寄售 |
| 2311–2313 | df_stun_r | UDP | STUN · NAT 打洞（组队/决斗） |

> 内部端口（无需映射，容器内已打通）：`20203` / `20303` / `20403`（df_dbmw_r ×3 数据库中间件）。

---

## 三、环境变量

| 变量 | 说明 | 默认值 |
|---|---|---|
| `PUBLIC_IP` | 服务端对外 IP，客户端连接地址（写入 cain01.cfg） | `127.0.0.1` |

> 内网测试用 `127.0.0.1` 即可；对外开服必须填公网 IP，否则客户端连不上。

---

## 四、启动后验证

服务启动后需等待约 **4 分钟**（game 加载 598 MB 的 PVF），然后用以下方式确认全部就绪：

```bash
# 1. 查看容器日志（看到 16 个服务启动、无报错）
docker logs -f dnf86

# 2. 进入容器确认 16 个服务都在运行
docker exec dnf86 ps -eo args | grep -c '[d]f_'
# 应输出 16

# 3. 确认 game 已加载完成并监听游戏端口
docker exec dnf86 bash -c 'ss -lnt | grep :10011'
```

`10011` 出现监听，即表示服务端完全就绪，可登录客户端。

---

## 五、常用运维命令

```bash
# 查看实时日志
docker logs -f dnf86

# 进入容器
docker exec -it dnf86 bash

# 手动启动 / 停止全部服务
docker exec dnf86 /root/run     # 启动
docker exec dnf86 /root/stop    # 停止

# 重启容器
docker restart dnf86

# 停止并删除容器（数据在镜像内，重启即恢复）
docker stop dnf86 && docker rm dnf86
```

---

## 六、客户端连接

1. 下载 86幻境客户端；
2. 用客户端目录下的 `WELX配置工具.exe`，把「数据库 IP / 端口」指向服务端地址；
3. 登录游戏（内置测试账号：`123456` / `123456`）。

---

## 七、镜像已包含的修复

- **邮件即时加载**：postal/letter 表自增 ID 已抬升至哨兵游标之上，邮件附件可正常显示与领取；
- **邮件即时推送**：frida 补丁（`/dp2/df_game_r.js`），每 15 秒检测新邮件并通知在线玩家；
- **拍卖行月表补齐**：2026–2027 年 `auction_history` 月表，拍卖行服务可正常启动；
- **DB 连接自动修正**：`d_taiwan.db_connect` 表的 `db_ip` 启动时自动改为 `127.0.0.1`（容器化必需）；
- **金币寄售 / 拍卖行服务**：正常启动。

---

## 八、镜像目录结构

```
/home/neople/     # 服务端全套程序（16 个服务）
/dp2/             # frida 注入环境 + 邮件推送补丁
/var/lib/mysql/   # MySQL 5.1.73 数据（30 个库）
/root/run         # 启动脚本
/root/stop        # 停止脚本
/entrypoint.sh    # 容器启动入口（初始化 MySQL + 修复 db_connect + 全量启动）
```

---

## 九、从源码重新构建

若需从一台已部署好的宿主机重新打包镜像：

```bash
# 把本仓库的 Dockerfile、entrypoint.sh、build.sh 放到宿主机
bash build.sh
```

`build.sh` 会自动：停止服务 → 复制 `/home/neople`、`/dp2`、MySQL 数据 → `docker build` → 重启服务。

---

## 十、故障排查

| 现象 | 原因 | 处理 |
|---|---|---|
| game 起不来，日志 `Init ChannelType Fail` | channel_info.etc 未正确生成 | 确认等待满 4 分钟；重启容器 `docker restart dnf86` |
| 日志 `Can't connect db` | db_connect 表 IP 未修正 | 重启容器（entrypoint 会自动修正） |
| 客户端连不上 | PUBLIC_IP 未设为公网 IP | 重建容器并正确设置 `-e PUBLIC_IP=...` |
| 邮件不显示 | 数据库未含修复 | 本镜像已内置修复，无需额外操作 |
