# BiSheng JDK 21 on Debian 13

双架构运维基础镜像：Debian 13（trixie）+ 毕昇JDK 21，面向`linux/amd64`（x86_64）和`linux/arm64`（aarch64）。上游发行包通过华为云镜像下载并校验SHA-256。

- GitHub仓库：<https://github.com/tffinder/jdk21-base>
- 容器镜像：`ghcr.io/tffinder/jdk21-base`
- 毕昇JDK上游代码：<https://github.com/openeuler-mirror/bishengjdk-21>
- 上游二进制与SHA-256：<https://mirrors.huaweicloud.com/kunpeng/archive/compiler/bisheng_jdk/>
- Debian 13发行信息：<https://www.debian.org/releases/trixie/index.zh-cn.html>

## 内容

| 命令 | Debian软件包 / 来源 |
| --- | --- |
| `java`、`javac`、`jar`、`jcmd` | 毕昇JDK 21 |
| `vim` | `vim` |
| `fping` | `fping` |
| `snmpwalk` | `snmp` |
| `tcpdump` | `tcpdump` |
| `ssh` | `openssh-client` |
| `telnet` | `inetutils-telnet` |
| `nc`、`ps`、`netstat` | `netcat-openbsd`、`procps`、`net-tools` |

基础镜像使用`debian:trixie-slim`。BiSheng JDK支持Linux/x86_64与Linux/AArch64；镜像由对应架构的原生GitHub Actions运行器构建与测试。

## 使用

```sh
# 拉取滚动版（自动匹配本机CPU架构）
docker pull ghcr.io/tffinder/jdk21-base:21

docker run --rm ghcr.io/tffinder/jdk21-base:21 java -version
```

显式指定架构：

```sh
docker pull --platform linux/amd64 ghcr.io/tffinder/jdk21-base:21
docker pull --platform linux/arm64 ghcr.io/tffinder/jdk21-base:21
```

容器包的匿名拉取权限由GHCR包可见性决定；如果包仍为私有，需要先登录有权限的GitHub账号。抓包及ICMP诊断可能需要额外容器能力，例如`--cap-add NET_RAW --cap-add NET_ADMIN`；不建议使用`--privileged`。

## 自动构建与发布

工作流：`.github/workflows/build.yml`。每周一UTC 03:17（北京时间11:17）及推送到`main`时，工作流会：

1. 扫描华为云毕昇JDK目录，选择同时提供x64和aarch64安装包及SHA-256文件的最新JDK 21版本。
2. 分别在原生amd64和arm64运行器下载、校验并构建Debian镜像。
3. 验证架构、JDK 21编译与运行、`vim`、`fping`、`snmpwalk`、`tcpdump`、`ssh`和`telnet`等命令。
4. 两个架构都通过后，发布GHCR多架构标签。首次发现某个上游JDK版本时，另行生成经加载和冒烟测试的离线镜像归档，并创建同版本GitHub Release。

滚动标签：`21`、`latest`、`21-trixie`。每个上游版本同时有精确标签（例如`21.0.9-b11`）；Release标签为`v<上游版本>`。周度构建会刷新滚动标签以获取Debian安全更新，但不会覆盖已存在的同版本Release。

Release附件包含amd64和arm64的Docker镜像归档、`SHA256SUMS`与镜像清单。离线导入示例：

```sh
# 下载对应架构的tar.gz和SHA256SUMS后
sha256sum --check SHA256SUMS
docker load -i jdk21-base-<版本>-linux-amd64.tar.gz
docker run --rm jdk21-base:<版本> java -version
```

## 本地构建

先从上游目录选择当前版本、下载与本机架构匹配的`bisheng-jdk-<版本>-linux-<x64或aarch64>.tar.gz`，按同目录的`.sha256`文件校验，并将归档放在仓库根目录、命名为`bisheng-jdk.tar.gz`。随后执行：

```sh
docker build --build-arg BISHENG_VERSION=<版本> -t jdk21-base:local .
docker run --rm jdk21-base:local java -version
```

## 上游许可与来源

毕昇JDK是openEuler社区维护的华为JDK开源发行版，使用GPLv2 with Classpath Exception。请保留镜像中上游归档附带的许可证与版权文件，并按上游许可证使用和再分发。上游平台支持与许可证信息见[openEuler毕昇JDK项目页](https://www.openeuler.org/zh/other/projects/bishengjdk/)和[上游源码仓库](https://github.com/openeuler-mirror/bishengjdk-21)。
