#!/usr/bin/env python3
"""收敛 OpenWrt .config 中的目标设备单选，避免上游新增设备导致多机型编译。

用法: python3 limit-devices.py <.config路径> <目标 DEVICE 符号>
例:   python3 limit-devices.py .config CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_fiberhome_hg5585f-ct
"""
import re
import sys
from pathlib import Path

cfg = Path(sys.argv[1])
target = sys.argv[2]

prefix = "CONFIG_TARGET_DEVICE_"
suffix = "_DEVICE_"
if suffix not in target:
    raise SystemExit(f"目标符号不是设备符号: {target}")
platform_prefix = target.split(suffix, 1)[0] + suffix

lines = cfg.read_text(encoding="utf-8", errors="replace").splitlines()
out = []
found_target = False
seen = set()
for line in lines:
    m = re.match(r"^(?:#\s*)?(CONFIG_TARGET_DEVICE_[A-Za-z0-9_]+_DEVICE_[A-Za-z0-9_-]+)(?:=(y|m|n)| is not set)?$", line)
    if not m:
        out.append(line)
        continue
    sym, val = m.group(1), m.group(2)
    seen.add(sym)
    if sym == target:
        out.append(f"{sym}=y")
        found_target = True
    elif sym.startswith(platform_prefix):
        out.append(f"# {sym} is not set")
    else:
        out.append(line)

if not found_target:
    out.append(f"{target}=y")
    seen.add(target)

cfg.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
active = [s for s in seen if s.startswith(platform_prefix) and f"{s}=y" in out]
print(f"[limit-devices] 目标={target}; 启用设备数={len(active)}: {active}")
if len(active) != 1:
    raise SystemExit(f"设备收敛失败，启用设备数={len(active)}")
