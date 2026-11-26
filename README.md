# JDK 21 运维基础镜像

基于官方`eclipse-temurin:21-jdk-noble`（Ubuntu 24.04），包含完整Eclipse Temurin JDK 21和常用网络、进程排查工具。

镜像：`ghcr.io/tffinder/jdk21-base:21`

支持`linux/amd64`（x86_64）和`linux/arm64`（aarch64）。同一个标签自动匹配宿主机架构。

## 已安装工具

| 命令 | Ubuntu软件包 |
| --- | --- |
| `java`、`javac`、`jar`、`jcmd` | 官方Temurin JDK 21基础镜像 |
| `fping` | `fping` |
| `nc` | `netcat-openbsd` |
| `telnet` | `inetutils-telnet` |
| `tcpdump` | `tcpdump` |
| `snmpwalk` | `snmp` |
| `vim` | `vim` |
| `ps` | `procps` |
| `netstat` | `net-tools` |

另外保留CA证书，便于HTTPS访问。`telent`按`telnet`处理。

## 拉取和运行

仓库和GHCR包初始为私有。首次拉取前，使用有包访问权限的GitHub账号登录。`GHCR_TOKEN`应为包含`read:packages`权限的GitHub classic PAT；不要把令牌提交到仓库。

```sh
printf '%s' "$GHCR_TOKEN" | docker login ghcr.io -u tffinder --password-stdin
docker pull ghcr.io/tffinder/jdk21-base:21
docker run --rm ghcr.io/tffinder/jdk21-base:21 java -version
docker run --rm -it ghcr.io/tffinder/jdk21-base:21
```

如需显式指定架构：

```sh
docker pull --platform linux/amd64 ghcr.io/tffinder/jdk21-base:21
docker pull --platform linux/arm64 ghcr.io/tffinder/jdk21-base:21
```

指定架构拉取不要求宿主机相同架构，但运行时需要原生支持或配置好模拟器。

## 作为应用基础镜像

```dockerfile
FROM ghcr.io/tffinder/jdk21-base:21
WORKDIR /opt/app
COPY app.jar ./app.jar
CMD ["java", "-jar", "app.jar"]
```

保留上游Temurin的证书初始化入口。默认用户为root，方便诊断；部署应用时可按需通过`USER`切换到非root用户，并确保文件权限正确。

## 抓包

```sh
docker run --rm -it \
  --network container:YOUR_CONTAINER \
  --cap-add NET_RAW --cap-add NET_ADMIN \
  ghcr.io/tffinder/jdk21-base:21 \
  tcpdump -i any -nn
```

这里抓取目标容器网络命名空间内的流量。根据容器平台的安全策略，`tcpdump`和`fping`可能需要额外网络权限；无需使用`--privileged`。

## 镜像标签

| 标签 | 含义 |
| --- | --- |
| `21` | 推荐使用的JDK 21滚动标签 |
| `latest` | 与`21`相同 |
| `21-jdk-noble` | 明确标识JDK和系统系列 |
| `21-YYYYMMDD` | 构建日期（UTC）；同一天重建会更新 |
| `sha-<12位提交SHA>` | 源码提交；定时重建同一提交也会更新 |
| `build-<run_id>-<attempt>-amd64`、`build-<run_id>-<attempt>-arm64` | 每次构建的独立架构标签 |

需要固定部署内容时使用`ghcr.io/tffinder/jdk21-base@sha256:...`，摘要见对应GitHub Actions运行摘要。

## 自动构建与验证

工作流：`.github/workflows/build.yml`。

- 推送`main`、手动触发或每周一UTC 03:17（北京时间11:17）重建。
- Pull Request构建并验证，不登录GHCR、不发布镜像。
- 在`ubuntu-24.04`和`ubuntu-24.04-arm`原生运行器上分别构建、测试。
- 先验证CPU架构、JDK 21编译和运行、全部工具的可执行性，以及本机ICMP和网络接口查询。
- 仅两架构均通过后合并统一标签，并检查镜像清单恰好包含`linux/amd64`和`linux/arm64`。
- 使用GitHub自动提供的`GITHUB_TOKEN`推送GHCR，无需额外配置推送密钥。
- 第三方Actions固定到提交SHA；APT索引在安装后清理。

基础镜像和APT仓库保持滚动更新。自动重建用于获取上游已发布的更新，不承诺所有漏洞都已有补丁。

## GitHub Release离线镜像

正式版本通过GitHub Releases提供两个架构的独立Docker镜像归档、`SHA256SUMS`及多架构镜像清单。Release从已构建镜像的固定摘要导出，并在对应架构原生运行器上执行`docker load`和完整验证，通过后才发布。

下载示例（私有仓库需要先登录`gh`）：

```sh
# x86_64；aarch64把下面的amd64改成arm64
gh release download v1.0.0 --repo tffinder/jdk21-base \
  --pattern '*linux-amd64.tar.gz' --pattern SHA256SUMS
grep 'linux-amd64.tar.gz$' SHA256SUMS | sha256sum -c -
docker load -i jdk21-base-v1.0.0-linux-amd64.tar.gz
docker run --rm jdk21-base:v1.0.0 java -version
```

在线也可以拉取对应固定版本：`ghcr.io/tffinder/jdk21-base:v1.0.0`。发布新版本时，在`Publish offline image release`工作流中填写新的`version`、已验证的多架构`image_digest`及对应完整`source_commit`；不覆盖已有Release。

## 本地构建

```sh
docker build --pull -t jdk21-base:local .
docker run --rm \
  -v "$PWD/tests/smoke.sh:/tmp/smoke.sh:ro" \
  jdk21-base:local bash /tmp/smoke.sh amd64
```

ARM64本机把最后的`amd64`改为`arm64`。多架构直接推送：

```sh
docker buildx build --pull \
  --platform linux/amd64,linux/arm64 \
  -t ghcr.io/tffinder/jdk21-base:21 --push .
```

此手动命令需要已配置好对应架构的构建器或模拟器，并登录GHCR；正式发布建议使用会先运行验证的GitHub Actions。
