#!/bin/zsh
set -ea
source "$HOME/.config/yagami/imagegen.env"
set +a
out=art/chapter/masonry.png
[[ ! -f "$out" ]] || exit 0
uv run --no-project --with openai "$HOME/.codex/skills/.system/imagegen/scripts/image_gen.py" generate --model "$IMAGE_MODEL" --size 1536x1024 --quality high --out "$out" --no-augment --prompt "Clean 2D pixel art tile sheet of exactly FIVE horizontal material strips stacked on top of each other, same height each. Full-bleed no gaps no borders no text. Each strip depicts SIDE ELEVATION of a highly detailed ancient gothic castle stone platform, 100% flat orthographic pixel art no perspective. Horizontal masonry courses all the way across repeating, level straight top coping and darker rows of worn bricks below, gothic carved stone trim, deep black shadows. All fill width to edges and wrap seamlessly left to right. No background areas, no characters, no props, no sky. Top row warm candlelit rose black marble gothic frieze, second row damp crumbling dark blue bricks covered in moss, third row blue green waterworks bronze riveted ornamental trim, fourth row ornate silvery violet carved moon shrine stone, fifth row dark ocean blue cathedral pointed gothic arches with gold. Each of five different platforms should be in muted dark values with one thin light rim along the top. Modern dark fantasy 16 bit pixel art with clustered pixels."
