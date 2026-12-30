#!/bin/zsh
set -ea
source "$HOME/.config/yagami/imagegen.env"
set +a
out=art/chapter/items.png
[[ ! -f "$out" ]] || exit 0
uv run --no-project --with openai "$HOME/.codex/skills/.system/imagegen/scripts/image_gen.py" generate --model "$IMAGE_MODEL" --size 1024x1024 --quality high --out "$out" --no-augment --prompt "Square sprite sheet, exactly 4 by 4 regular centered uniform grid. 16 high clarity gothic pixel art inventory icons. Each icon floats centered inside its own cell with generous margin on a solid midnight navy-black background. Vivid limited color clustered pixels, metallic highlights, absolutely no border or dividers, no text. Top row from left: a single plain grey iron finger ring, garnet blood ring, broken amulet, white bone ring. Second row: bright tear pendant, golden blue lightning ring, turquoise slime boots, bronze bracers. Third row: navy ghost shawl, spectral blue tattered flowing scarf, amber medicinal herb, small bread. Fourth row: a red crimson fish, lightning eel, spectral blue shadow man and a red fanged wolf head."
sips -Z 384 "$out" --out game/chapter/items.png >/dev/null
