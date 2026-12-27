#!/usr/bin/env bash
# 让 XG-140G-MD 在 LuCI/系统信息里正确显示机型名（适配 pbs05/ponwrt）
# 上游设备定义为 nokia_xg-040g-md-ubi，与 XG-140G-MD 硬件/UBI 布局兼容。
# 只改显示名与 sysupgrade 兼容别名，不改 compatible。
set -euo pipefail
ROOT="${1:-.}"
cd "$ROOT"

DTS="target/linux/airoha/dts/an7581-nokia_xg-040g-md-ubi.dts"
MK="target/linux/airoha/image/an7581.mk"

if grep -q 'model = "Nokia XG-040G-MD (UBI)";' "$DTS"; then
  sed -i 's/model = "Nokia XG-040G-MD (UBI)";/model = "Nokia XG-140G-MD (UBI)";/' "$DTS"
  echo "[xg140md-name] DTS model -> Nokia XG-140G-MD (UBI)"
elif grep -q 'model = "Nokia XG-140G-MD (UBI)";' "$DTS"; then
  echo "[xg140md-name] DTS model 已是 XG-140G-MD"
else
  echo "::warning::未识别的 DTS model 行（上游可能改名）" >&2
fi

if ! grep -q "DEVICE_ALT0_MODEL := XG-140G-MD" "$MK"; then
  python3 - "$MK" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
s = p.read_text(encoding="utf-8")
anchor = "define Device/nokia_xg-040g-md-ubi\n"
addition = (
    "  DEVICE_ALT0_VENDOR := Nokia Bell\n"
    "  DEVICE_ALT0_MODEL := XG-140G-MD\n"
    "  SUPPORTED_DEVICES += nokia,xg-140g-md\n"
)
if anchor in s:
    s = s.replace(anchor, anchor + addition, 1)
    p.write_text(s, encoding="utf-8", newline="\n")
    print("[xg140md-name] an7581.mk: XG-140G-MD 别名已加入")
else:
    print("[xg140md-name] 警告: 未找到设备锚点", file=sys.stderr)
PY
fi
grep -n 'model = ' "$DTS" | head -1
