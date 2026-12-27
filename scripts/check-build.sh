#!/usr/bin/env bash
# 校验 make defconfig 后的 .config：关键包齐全 + dnsmasq-full/nftset/DHCPv4 + MaoFan + WED 状态
# 用法: bash scripts/check-build.sh <.config> <required-packages.txt> <on|off> [内核 config-6.18]
# 注意：NET_AIROHA_SOC_WED 是内核 Kconfig 符号，不会保留在顶层 OpenWrt .config 中，
#       必须从 target/linux/airoha/an7581/config-6.18 校验其开关状态。
set -euo pipefail

CFG="$1"
LIST="$2"
WED_MODE="${3:-on}"
KCFG="${4:-}"
[ -f "$CFG" ] || { echo "::error::缺少 $CFG"; exit 1; }
[ -f "$LIST" ] || { echo "::error::缺少 $LIST"; exit 1; }

echo "===== 校验关键包清单: $LIST ====="
MISS=""
BAD=""
while IFS= read -r line; do
  p="${line%%#*}"
  p="$(printf '%s' "$p" | tr -d ' \t\r')"
  [ -n "$p" ] || continue
  neg=0
  case "$p" in
    \!) neg=1; p="${p#\!}" ;;
    \!*) neg=1; p="${p#\!}" ;;
  esac
  if [ "$neg" = "1" ]; then
    if grep -q "^CONFIG_PACKAGE_${p}=y" "$CFG"; then
      echo "::error::${p} 不应启用（清单 ! 前缀）"
      BAD="$BAD $p"
    fi
  elif ! grep -q "^CONFIG_PACKAGE_${p}=y" "$CFG"; then
    echo "::error::缺少必需包: $p"
    MISS="$MISS $p"
  fi
done < "$LIST"

# 硬约束：dnsmasq-full + nftset + DHCPv4（2026-12-24/26 两次踩坑）
for sym in CONFIG_PACKAGE_dnsmasq-full CONFIG_PACKAGE_dnsmasq_full_nftset \
           CONFIG_PACKAGE_dnsmasq_full_dhcp CONFIG_PACKAGE_odhcpd-ipv6only \
           CONFIG_PACKAGE_luci-theme-maofan CONFIG_PACKAGE_luci-app-maofan \
           CONFIG_PACKAGE_maofan-data CONFIG_PACKAGE_maofan-stun; do
  if ! grep -q "^${sym}=y" "$CFG"; then
    echo "::error::核心约束缺失: $sym"
    MISS="$MISS $sym"
  fi
done
if grep -q "^CONFIG_PACKAGE_dnsmasq=y" "$CFG"; then
  echo "::error::基础版 dnsmasq 与 dnsmasq-full 冲突（no-nftset）"
  BAD="$BAD dnsmasq"
fi
if grep -q "^CONFIG_PACKAGE_odhcpd=y" "$CFG"; then
  echo "::error::标准 odhcpd 会与 dnsmasq-full 争抢 DHCPv4"
  BAD="$BAD odhcpd"
fi

# 设备单选必须恰好 1 个
DEV_CNT=$(grep -cE '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_.*=y$' "$CFG" || true)
[ "$DEV_CNT" = "1" ] || { echo "::error::启用设备数=$DEV_CNT（应为 1）"; BAD="$BAD device_count=$DEV_CNT"; }

case "$WED_MODE" in
  off|false|no|0) WED_MODE="off" ;;
  *) WED_MODE="on" ;;
esac

if [ -n "$KCFG" ] && [ -f "$KCFG" ]; then
  if [ "$WED_MODE" = "off" ]; then
    grep -q '^# CONFIG_NET_AIROHA_SOC_WED is not set$' "$KCFG" || {
      echo "::error::无无线机型应在 $KCFG 中关闭 CONFIG_NET_AIROHA_SOC_WED"; BAD="$BAD NET_AIROHA_SOC_WED"; }
  else
    grep -q '^CONFIG_NET_AIROHA_SOC_WED=y$' "$KCFG" || {
      echo "::error::无线机型应在 $KCFG 中启用 CONFIG_NET_AIROHA_SOC_WED"; BAD="$BAD NET_AIROHA_SOC_WED"; }
  fi
else
  echo "::warning::未提供内核 config-6.18，跳过 WED 内核符号校验"
fi

if [ -n "$MISS" ]; then echo "::error::缺失:$MISS"; exit 1; fi
if [ -n "$BAD" ]; then echo "::error::冲突:$BAD"; exit 1; fi
echo "✅ 关键包 / DHCPv4+nftset / MaoFan / WED($WED_MODE) / 单机型 校验通过"
