#!/bin/zsh
set -ea
source "$HOME/.config/yagami/imagegen.env"
set +a
typeset -a scenes
scenes=(
"Four cinematic scenes, same landscape and lighting. A: An enormous bronze clock bell shatters above a sea of gothic cathedral rooftops at sunset, bronze fragments suspended. B: Traces of small, luminous gold moth-like souls float above a long, ancient empty stone bridge. C: Glowing embers gently spiral into the silhouette of a single slim adult with silver-white shoulder-length hair, navy long coat and one flowing scarlet scarf facing away on that same bridge. D: Close-up of one luminous blue eye of that silver-haired adult, scarlet scarf covering the lower border."
"Four narrative panels in the flooded cathedral. A: A fallen empty heavy bronze knight helmet under water, one last turquoise glow in the visor. B: Above a pool, a small radiant golden ring shaped like an ocean wave with an ornate seal in its center. C: A reflection in still water depicts the same gothic sanctuary whole and unbroken, warm chandeliers and tiny distant congregation just before the sacrifice. D: A ruined fountain and tall rose window overlooking a spectacular twilight castle, narrow golden dawn band over horizon."
"Four character dialogue portraits from chest upward on smoky near black backgrounds, no scenery. A: Kind middle aged woman merchant, auburn hair braided into a wreath, rich dark purple shawl, little brass charms, gentle closed smile, copper lantern. B: Same woman looking worried. C: Silver haired elderly male peddler, face in shadow with a very long dark hood, gloved hand holds a gilded cracked hourglass. D: Same peddler showing a faint smile."
)
for i in {1..3}; do
  out="art/chapter/story$i.png"
  [[ ! -f "$out" ]] || continue
  uv run --no-project --with openai "$HOME/.codex/skills/.system/imagegen/scripts/image_gen.py" generate --model "$IMAGE_MODEL" --size 1536x1024 --quality high --out "$out" --no-augment --prompt "A series of four original pixel art cutscene frames arranged in EXACT 2 by 2 equal rectangular quadrants edge to edge, no borders no gaps no lettering no logo. Premium detailed modern pixel art for dark gothic fantasy video game, intricate sharp clusters and a restrained set of rich dark indigo, soft amber and deep red tones, rim lighting, painterly scenes rendered with crisp pixels. No graphic overlay, no text. ${scenes[$i]}" || exit 1
done
