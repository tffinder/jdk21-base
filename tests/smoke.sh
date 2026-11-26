#!/usr/bin/env bash
set -euo pipefail

expected_arch="${1:?Usage: smoke.sh amd64|arm64}"
actual_arch="$(dpkg --print-architecture)"
[[ "$actual_arch" == "$expected_arch" ]]
printf 'Architecture: %s (%s)\n' "$actual_arch" "$(uname -m)"

for tool in java javac jar jcmd fping nc telnet tcpdump snmpwalk vim ps netstat; do
  command -v "$tool"
done

java -version
javac -version
java_settings="$(java -XshowSettings:properties -version 2>&1)"
grep -Eq 'java\.specification\.version = 21[[:space:]]*$' <<< "$java_settings"

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
cat > "$workdir/Smoke.java" <<'JAVA'
public class Smoke {
    public static void main(String[] args) {
        if (Runtime.version().feature() != 21) {
            throw new IllegalStateException("JDK 21 is required");
        }
        System.out.println("JDK21_OK");
    }
}
JAVA
javac -d "$workdir" "$workdir/Smoke.java"
[[ "$(java -cp "$workdir" Smoke)" == 'JDK21_OK' ]]

fping -4 -c 1 -t 2000 127.0.0.1
nc -h > "$workdir/nc-version.txt" 2>&1
grep -F 'OpenBSD netcat' "$workdir/nc-version.txt"
telnet --version
snmpwalk -V
vim --version
ps -p 1 -o pid,comm
netstat -an
tcpdump --version
tcpdump -D
printf '\nPASS: JDK 21 compilation/runtime and every requested tool on %s\n' "$actual_arch"
