# syntax=docker/dockerfile:1
ARG BASE_IMAGE=eclipse-temurin:21-jdk-noble
FROM ${BASE_IMAGE}

LABEL org.opencontainers.image.title="JDK 21 diagnostics base image" \
      org.opencontainers.image.description="Eclipse Temurin JDK 21 with network and process diagnostics" \
      org.opencontainers.image.source="https://github.com/tffinder/jdk21-base" \
      org.opencontainers.image.version="21"

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        fping \
        inetutils-telnet \
        net-tools \
        netcat-openbsd \
        procps \
        snmp \
        tcpdump \
        vim \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/app
CMD ["/bin/bash"]
