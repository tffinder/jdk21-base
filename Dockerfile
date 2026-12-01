# syntax=docker/dockerfile:1
FROM debian:trixie-slim

ARG BISHENG_VERSION=21.0.13-b16
ARG CACHE_BUST=0

LABEL org.opencontainers.image.title="BiSheng JDK 21 diagnostics base image" \
      org.opencontainers.image.description="BiSheng JDK 21 on Debian 13 with network diagnostics tools" \
      org.opencontainers.image.source="https://github.com/tffinder/jdk21-base" \
      org.opencontainers.image.version="${BISHENG_VERSION}" \
      org.opencontainers.image.licenses="GPL-2.0-with-classpath-exception"

ENV JAVA_HOME=/opt/bisheng-jdk \
    PATH="/opt/bisheng-jdk/bin:${PATH}" \
    BISHENG_VERSION="${BISHENG_VERSION}"

RUN printf '%s' "$CACHE_BUST" >/dev/null \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        fping \
        gzip \
        inetutils-telnet \
        net-tools \
        netcat-openbsd \
        openssh-client \
        procps \
        snmp \
        tar \
        tcpdump \
        vim \
    && rm -rf /var/lib/apt/lists/*

COPY --chmod=0644 bisheng-jdk.tar.gz /tmp/bisheng-jdk.tar.gz
RUN mkdir -p "$JAVA_HOME" \
    && tar -xzf /tmp/bisheng-jdk.tar.gz -C "$JAVA_HOME" --strip-components=1 \
    && test -x "$JAVA_HOME/bin/java" \
    && test -x "$JAVA_HOME/bin/javac" \
    && rm -f /tmp/bisheng-jdk.tar.gz

WORKDIR /opt/app
CMD ["/bin/bash"]
