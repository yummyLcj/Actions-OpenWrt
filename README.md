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
