#!/bin/bash
set -e
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Modify default IP
#sed -i 's/192.168.1.1/192.168.50.5/g' package/base-files/files/bin/config_generate

# Modify default theme
# Use Argon in LuCI collections so Bootstrap is not selected again by dependencies.
for collection in luci luci-light; do
    if [ -f "feeds/luci/collections/$collection/Makefile" ]; then
        sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' "feeds/luci/collections/$collection/Makefile"
    fi
done

# Modify hostname
#sed -i 's/OpenWrt/P3TERX-Router/g' package/base-files/files/bin/config_generate

# Bundle the portable x86_64 Mihomo core used by OpenClash.
# Resolve a single commit so the archive and checksum come from the same revision.
core_revision=$(git ls-remote https://github.com/vernesong/OpenClash.git refs/heads/core | awk 'NR == 1 {print $1}')
: "${core_revision:?Unable to resolve the OpenClash core revision}"
core_archive=clash-linux-amd64-compatible.tar.gz
core_url="https://raw.githubusercontent.com/vernesong/OpenClash/$core_revision/master/meta"
# Use the Actions runner temporary directory, or /tmp for local Linux builds.
core_workdir=$(mktemp -d "${RUNNER_TEMP:-/tmp}/openclash-core.XXXXXX")
trap 'rm -rf -- "$core_workdir"' EXIT
mkdir -p files/etc/openclash/core
curl -fL --retry 3 "$core_url/$core_archive" -o "$core_workdir/$core_archive"
curl -fL --retry 3 "$core_url/checksums.txt" -o "$core_workdir/checksums.txt"
(
    cd "$core_workdir"
    awk -v name="./$core_archive" '$2 == name {print; found=1} END {if (!found) exit 1}' checksums.txt | sha256sum -c -
)
tar -xzf "$core_workdir/$core_archive" -C "$core_workdir" clash
install -m 0755 "$core_workdir/clash" files/etc/openclash/core/clash_meta
files/etc/openclash/core/clash_meta -v
# Set the matching architecture for future updates; leave the service disabled until configured.
sed -i "s/option core_version '0'/option core_version 'linux-amd64-compatible'/" package/openclash/luci-app-openclash/root/etc/config/openclash
# Bundle a fixed official AdGuard Home release for x86_64.
agh_version=v1.0.1
agh_archive=AdGuardHome_linux_amd64.tar.gz
agh_sha256=5e5fefff5b3126b38d5669d8a3b60b3f65d5ad94ba7464f84dd9737d8c3cc2f4
curl -fL --retry 3 "https://github.com/AdguardTeam/AdGuardHome/releases/download/$agh_version/$agh_archive" -o "$core_workdir/$agh_archive"
printf '%s  %s\n' "$agh_sha256" "$core_workdir/$agh_archive" | sha256sum -c -
tar -xzf "$core_workdir/$agh_archive" -C "$core_workdir" ./AdGuardHome/AdGuardHome
install -D -m 0755 "$core_workdir/AdGuardHome/AdGuardHome" files/usr/bin/AdGuardHome/AdGuardHome
files/usr/bin/AdGuardHome/AdGuardHome --version

# Give each build its own admin password; do not print credentials into Actions logs.
python3 - <<'PY'
import crypt
import pathlib
import secrets

password = secrets.token_urlsafe(24)
password_hash = crypt.crypt(password, crypt.mksalt(crypt.METHOD_BLOWFISH))
if not password_hash or not password_hash.startswith(("$2a$", "$2b$", "$2y$")):
    raise RuntimeError("Unable to generate an AdGuard Home bcrypt password")
config = pathlib.Path("files/etc/AdGuardHome.yaml")
text = config.read_text()
if text.count("__ADGUARD_PASSWORD_HASH__") != 1:
    raise RuntimeError("AdGuard Home password template is missing or duplicated")
config.write_text(text.replace("__ADGUARD_PASSWORD_HASH__", password_hash))
config.chmod(0o600)
credentials = pathlib.Path("files/etc/AdGuardHome.credentials")
credentials.write_text("username: admin\npassword: " + password + "\n")
credentials.chmod(0o600)
PY
mkdir -p "$core_workdir/agh-check"
files/usr/bin/AdGuardHome/AdGuardHome --check-config -c "$PWD/files/etc/AdGuardHome.yaml" -w "$core_workdir/agh-check"
