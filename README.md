**English** | [中文](https://p3terx.com/archives/build-openwrt-with-github-actions.html)

# Actions-OpenWrt

[![LICENSE](https://img.shields.io/github/license/mashape/apistatus.svg?style=flat-square&label=LICENSE)](https://github.com/P3TERX/Actions-OpenWrt/blob/master/LICENSE)
![GitHub Stars](https://img.shields.io/github/stars/P3TERX/Actions-OpenWrt.svg?style=flat-square&label=Stars&logo=github)
![GitHub Forks](https://img.shields.io/github/forks/P3TERX/Actions-OpenWrt.svg?style=flat-square&label=Forks&logo=github)

A template for building OpenWrt with GitHub Actions

## Usage

- Click the [Use this template](https://github.com/P3TERX/Actions-OpenWrt/generate) button to create a new repository.
- Generate `.config` files using [Lean's OpenWrt](https://github.com/coolsnowwolf/lede) source code. ( You can change it through environment variables in the workflow file. )
- Push `.config` file to the GitHub repository.
- Select `Build OpenWrt` on the Actions page.
- Click the `Run workflow` button.
- When the build is complete, click the `Artifacts` button in the upper right corner of the Actions page to download the binaries.

## Tips

- It may take a long time to create a `.config` file and build the OpenWrt firmware. Thus, before create repository to build your own firmware, you may check out if others have already built it which meet your needs by simply [search `Actions-Openwrt` in GitHub](https://github.com/search?q=Actions-openwrt).
- Add some meta info of your built firmware (such as firmware architecture and installed packages) to your repository introduction, this will save others' time.

## Credits

- [Microsoft Azure](https://azure.microsoft.com)
- [GitHub Actions](https://github.com/features/actions)
- [OpenWrt](https://github.com/openwrt/openwrt)
- [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede)
- [Mikubill/transfer](https://github.com/Mikubill/transfer)
- [softprops/action-gh-release](https://github.com/softprops/action-gh-release)
- [Mattraks/delete-workflow-runs](https://github.com/Mattraks/delete-workflow-runs)
- [dev-drprasad/delete-older-releases](https://github.com/dev-drprasad/delete-older-releases)
- [peter-evans/repository-dispatch](https://github.com/peter-evans/repository-dispatch)

## License

[MIT](https://github.com/P3TERX/Actions-OpenWrt/blob/main/LICENSE) © [**P3TERX**](https://p3terx.com)

## PVE 磁盘布局

- 仅构建 ext4 镜像，保留 BIOS 和 UEFI 两种启动方式，不生成 squashfs 或 ISO。
- 根分区为 1024 MiB，启动分区为 16 MiB，系统虚拟磁盘总容量略大于 1 GiB。
- 在 PVE 中额外添加一块 2 GiB 数据盘，推荐使用 VirtIO SCSI。此盘不包含在编译镜像中。
- 镜像包含 block-mount、e2fsprogs、parted 和 Docker。首次启动默认停止并禁用 Docker 自启，数据目录为 /opt/docker/。
- 安装后先用 block info、cat /proc/partitions 识别新增数据盘，确认设备身份后再分区并格式化为 ext4；通过 /etc/config/fstab 按 UUID 持久挂载到 /opt/docker，启用该挂载并设置 option fsck '1'。
- 挂载成功后执行 df -h /opt/docker、mount，确认目录位于独立数据盘，再运行 /etc/init.d/dockerd enable 和 /etc/init.d/dockerd start。
- 重启后检查数据盘挂载及 docker info 中的 Docker Root Dir。数据盘缺失或挂载失败时应保持 Docker 停止，避免写入系统盘；启用自启后不提供持续的挂载保护。
- 2 GiB 数据盘的实际可用空间会略小于 2 GiB；容器绑定挂载到其他路径的数据不受此盘容量约束。

## 代理组件

- 使用 OpenClash（官方 master 分支）及 Mihomo Meta 通用 x86_64 核心，不再启用 Passwall2、Xray、Sing-box、独立 SS/SSR、Simple-obfs、v2ray-plugin 和 HAProxy。
- 已选中 Firewall4 所需的 OpenClash 依赖，包括 bash、Ruby/YAML、dnsmasq-full、curl、证书、ip-full、TUN、inet-diag、nft-tproxy、unzip 和 LuCI 兼容组件；其余依赖由构建系统解析。
- 编译时从 OpenClash 官方 core 分支下载 Mihomo，使用同一提交的 SHA-256 清单校验后内置至 /etc/openclash/core/clash_meta；下载和校验失败会停止构建。
- OpenClash 默认未启用。安装后在“服务 → OpenClash”导入 Clash/Mihomo 配置或订阅，再启动；配置需要的规则和地理数据库可能仍需联网下载。
- Docker 及其共用的防火墙组件保持启用，frpc/frps 内网穿透功能保持原有配置。

## 默认 DNS 与 AdGuard Home

- 使用官方 luci-app-adguardhome 和 adguardhome 包，由 feeds 编译安装核心及管理页面，使用官方 /etc/init.d/adguardhome 服务，不再下载第二份核心或引入第三方同名插件。
- 默认开机启动。DNS 链路：客户端 → dnsmasq（53，保留 DHCP/局域网名称）→ AdGuard Home（127.0.0.1:5335）→ 阿里 DNS/腾讯 DNS 的 DoH。过滤列表首次更新需要联网。
- OpenClash 默认关闭 DNS 接管，使用 redir-host 模式，防止绕过 AdGuard Home 或产生转发循环。不要直接开启 DNS 接管或切换 fake-ip；如需使用，必须重新规划 DNS 链路。
- 管理页面：http://路由器地址:3000。用户名 admin，密码每次编译随机生成，通过 SSH 执行 cat /etc/AdGuardHome.credentials 查看；同一次构建的镜像共用此初始密码，部署后可在界面更改。
- 配置文件 /etc/adguardhome/adguardhome.yaml，工作目录 /etc/adguardhome/data，运行日志通过 logread 查看。查询日志只保存在内存，统计保留一天，减少 1 GiB 系统盘写入。
- 由于客户端查询经过 dnsmasq 转发，AdGuard Home 查询页面通常显示客户端为 127.0.0.1；手动指定其他 DNS、DoH/DoT 的设备不会被强制接管。
- 此配置用于新装镜像；保留旧配置升级可能覆盖镜像默认值。实际首次启动和 OpenClash 联动仍需在 PVE 中验证。

## Web 管理端口

- 新装镜像的 LuCI 地址为 http://路由器地址:3333 或 https://路由器地址:4444，同时监听 IPv4 和 IPv6；已启用 luci-ssl 和自签名证书生成组件。
- uhttpd 不再监听 80/443，也不将 HTTP 自动跳转到 HTTPS，预留这两个端口给 Nginx Proxy Manager。
- AdGuard Home 管理页面仍使用 3000。此改动仅预留端口，尚未预置 Nginx Proxy Manager 容器。
- 保留旧配置升级时，需核实 /etc/config/uhttpd 的最终监听设置。

## 网页网络诊断

- 内置 bind-dig、ethtool、iputils-arping，通过 LuCI“系统 → 自定义命令”提供常用诊断入口，包含简体中文界面。
- DNS 查询输入域名或 @DNS地址 域名；网卡信息输入实际网卡名；ARP 探测输入同一链路的目标 IPv4，可附加 -I 网卡名。
- 所有入口均要求登录，不提供匿名执行地址。PVE 虚拟网卡未必提供物理网卡的速率、温度等信息；ARP 不跨路由器探测。

- 预置 29 项命令：DNS/连通性/HTTP 响应头、接口/路由/邻居/监听端口、系统资源/磁盘/挂载、Docker 容器/镜像/存储/资源、系统与服务日志。需输入目标的入口有参数说明，其余可直接运行；没有预置重启、磁盘格式化或数据清理命令。
