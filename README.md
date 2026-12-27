# Nokia XG-140G-MD (UBI) 自动构建（xg140md）

基于 [`XG-140G-MD (主光猫)`] 的单机型固件构建仓库，每次构建自动拉取 `pbs05/ponwrt` 最新 `master` 源码。

## 用途与插件

机型：Nokia XG-140G-MD（UBI，无无线），作为主光猫使用
插件：DDNS / OpenList / KMS(vlmcsd) / HomeProxy，Maofan 主题（Mr.W）
基础：dnsmasq-full（DHCPv4+nftset，HomeProxy GFWLIST 模式必需）、有线 PPE/NPU 硬件加速
无无线：已通过原生 Kconfig 关闭 NET_AIROHA_SOC_WED，保留上游补丁栈完整

## 自动构建

- 每天北京时间 03:30（UTC 19:30）检查上游是否有新提交，有更新才构建并发布 Release
- 手动触发：Actions → Build PonWrt XG-140G-MD (主光猫) → Run workflow（可选指定 `upstream_ref`）
- 修改本仓库 `configs/` / `scripts/` / `files/` / workflow 后 push 到 main 自动构建

## 关键防护（已规避历史坑）

1. `dnsmasq-full`（含 DHCPv4 + nftset）+ `odhcpd-ipv6only`：解决「缺 DHCPv4 服务端无法自动获取 IP」和「基础版 dnsmasq 不支持 nftset 导致 HomeProxy GFWLIST 模式 DNS 崩溃」两个问题；`files/etc/uci-defaults/99-dhcp-dnsmasq` 首次开机自检并补齐 `/etc/config/dhcp`
2. Maofan 主题 4 包由 CI 从 `huladabang/luci-theme-maofan` 注入，品牌统一 `Mr.W`，默认时区 Asia/Shanghai
3. `cp -a files/. src/files/` 合并，杜绝 `mv files` 套娃导致主题/UCI 默认值静默丢失
4. uci-defaults 脚本强制明文，杜绝 base64 化导致 exit 126
5. `limit-devices.py` 动态收敛设备单选，上游新增机型不会误编
6. Release 清理使用 `jq` 管道（非 `gh --jq --arg`）
