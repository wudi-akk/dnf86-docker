# DNF 86幻境 服务端 Docker 镜像
# 基于 CentOS 7，打包 86幻境全套服务端 + MySQL 5.1.73 + 所有修复
# 构建方式：build.sh 会准备 build context（含 neople/dp2/mysql-data 等），再 docker build

FROM centos:7

MAINTAINER dnf86

# 换阿里云 CentOS 7 vault 源（官方 mirrorlist 已下线）
RUN rm -f /etc/yum.repos.d/*.repo && \
    printf '[base]\nname=CentOS-7-Base\nbaseurl=https://mirrors.aliyun.com/centos-vault/7.9.2009/os/x86_64/\ngpgcheck=0\nenabled=1\n[updates]\nname=CentOS-7-Updates\nbaseurl=https://mirrors.aliyun.com/centos-vault/7.9.2009/updates/x86_64/\ngpgcheck=0\nenabled=1\n[extras]\nname=CentOS-7-Extras\nbaseurl=https://mirrors.aliyun.com/centos-vault/7.9.2009/extras/x86_64/\ngpgcheck=0\nenabled=1\n' > /etc/yum.repos.d/CentOS-Vault.repo

# 安装 32 位运行库（86幻境服务端是 32 位老二进制）+ 基础工具 + MySQL 依赖
# 注意：libnsl/libcrypt 在 CentOS7 不是独立包（随 glibc 提供）；zlib.i686 有 multilib 冲突，改由 COPY lib32 提供
RUN yum install -y \
        glibc.i686 libstdc++.i686 libgcc.i686 \
        file procps-ng net-tools which psmisc \
        libaio \
    && yum clean all

# ---- 复制服务端 ----
COPY neople /home/neople
COPY dp2 /dp2
COPY run stop /root/

# ---- 复制 MySQL 二进制与数据 ----
COPY mysql-bin/* /usr/bin/
COPY mysql-share /usr/share/mysql
COPY mysql-lib64 /usr/lib64/mysql
COPY mysql-data /var/lib/mysql

# ---- 复制 32 位库 + DNF 特有库（真实文件，避开软链接） ----
# libz 32位（multilib 冲突装不了）、libGeoIP、libnxencryption（DNF 特有）
COPY lib32/libz.so.1 /lib/libz.so.1
COPY lib32/libGeoIP.so.1 /lib/libGeoIP.so.1
COPY lib32/libnxencryption.so /lib/libnxencryption.so

# ---- 复制 GeoIP 数据（game Init GlobalData 需要，否则崩溃） ----
COPY geoip/GeoIP.dat /usr/local/share/GeoIP/GeoIP.dat

# ---- 设置权限 ----
# 先创建 mysql 用户，再 chown（否则 chown mysql:mysql 会因用户不存在而失败）
RUN useradd -r mysql 2>/dev/null || true && \
    chmod +x /usr/bin/mysqld /usr/bin/mysqld_safe /usr/bin/mysql /usr/bin/mysqladmin && \
    chmod 777 /root/run /root/stop && \
    chmod 777 -R /home/neople /dp2 && \
    mkdir -p /var/run/mysqld && \
    chown -R mysql:mysql /var/lib/mysql /var/run/mysqld

# ---- 启动脚本 ----
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# 暴露端口
EXPOSE 3306 7000 7001 7200 10011 30603 30803 30303 30403 20011

ENTRYPOINT ["/entrypoint.sh"]
