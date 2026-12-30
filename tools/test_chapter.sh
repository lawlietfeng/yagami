#!/bin/zsh
# 从仓库根目录运行。Godot 脚本报错时即使进程正常退出也判失败。
set -eu
gd=${GODOT:-godot}
logs=${1:-$(mktemp -d)}
mkdir -p "$logs"
echo "测试日志 $logs"
for name in routes chapter loadout session branches mirror bonds world armour weapons arms_replay journey duel sword verify; do
  if ! "$gd" --headless --path game --script "res://tests/$name.gd" >"$logs/$name.log" 2>&1 || grep -Eq 'ERROR:|SCRIPT ERROR|leaked' "$logs/$name.log"; then
    head -18 "$logs/$name.log"
    exit 1
  fi
  tail -1 "$logs/$name.log"
done
