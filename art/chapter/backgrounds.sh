#!/bin/zsh
# 在项目根目录运行，仅生成缺失的远景原图。
set -ea
source "$HOME/.config/yagami/imagegen.env"
set +a
typeset -a scenes
scenes=('broken monumental bronze cathedral bell suspended by snapped chains under luminous amber and crimson lancet windows, abandoned nave'
'deep vertical stone well shaft, thin waterfalls, broken stone ledges, damp moss, narrow shafts of cold moonlight'
'vast vaulted subterranean aqueduct, enormous ancient bronze paddle wheel to the left, twin viaducts, turquoise mist and glow worms'
'moon shrine, circular giant moon disc reflecting in mirror still water, arches and long pale silk ribbons, silver and indigo'
'submerged gothic basilica, drowned stone effigy holding a lance, hanging chains and submerged coffins, blue shafts of light')
for i in {1..5}; do
  out="art/chapter/area$i.png"
  [[ -f "$out" ]] && continue
  uv run --no-project --with openai "$HOME/.codex/skills/.system/imagegen/scripts/image_gen.py" generate --model "$IMAGE_MODEL" --size 1536x1024 --quality high --out "$out" --no-augment --prompt "Create a finished panoramic distant BACKGROUND asset for an original gothic 2D side scrolling pixel art game, orthographic side elevation, no perspective floor, no foreground or playable path. ${scenes[$i]}. Massive architectural silhouettes, intricate deliberate pixel clusters with crisp stepped edges, restrained color ramps, deep blue black shadows, painterly light rendered as pixels. Atmospheric depth, one clear focal landmark at upper third and ample dark negative space for actors in lower third. Frame edge to edge. No people, text, HUD, borders, letters or logos." || exit 1
done
