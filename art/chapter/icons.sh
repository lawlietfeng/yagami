#!/bin/zsh
set -ea
source "$HOME/.config/yagami/imagegen.env"
set +a
out=art/chapter/icons.png
[[ ! -f "$out" ]] || exit 0
uv run --no-project --with openai "$HOME/.codex/skills/.system/imagegen/scripts/image_gen.py" generate --model "$IMAGE_MODEL" --size 1024x1024 --quality high --out "$out" --no-augment --prompt "Square sprite sheet, exactly 4 by 4 uniform grid, 16 original high clarity item icons for gothic modern pixel art inventory. Each symbol floats separately centered, fully inside its own cell with generous margin on uniform solid near-black navy background. Vivid limited color clustered pixels, crisp metallic highlights, no borders frames labels text or numbers. First row from left: slim silver European sword with gold guard, broad engraved dark longsword with copper wing guard, twin red daggers, segmented purple chain blade whip. Second row: long blue trident spear, golden coral spear, blue feather earring, ornate burgundy brass chestplate. Third row: red healing flask, blue mana flask, green poison vial with tiny skull, orange strength elixir. Fourth row: crimson bat silhouette, crimson spider, bright emerald spectral crouching knight, golden water drop with tiny winged crest."
