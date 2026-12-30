"""保留实机剑光遮挡所需的相机深度。黑白图的 128 对应角色原点，255 对应空像素。"""
import json
from pathlib import Path
import OpenEXR
import numpy as np
from PIL import Image


def export_depth(folder, dest):
    atlas = json.loads((dest / "clips.json").read_text())
    size = atlas["cell"]
    cols = atlas["columns"]
    image = Image.new("L", (size * cols, size * atlas["rows"]), 255)
    for clip in atlas["clips"].values():
        for i in range(clip["first"], clip["first"] + clip["count"]):
            exr = OpenEXR.File(str(folder / f"{i+1:03d}.exr"), separate_channels=True)
            z = exr.channels()["Traveller.Depth.Z"].pixels
            n = z.shape[0] // size
            nearest = z.reshape(size, n, size, n).min(axis=(1, 3))
            depth = np.clip((np.minimum(nearest, 10.) - 6.) / .025 + 128, 0, 255)
            image.paste(Image.fromarray(depth.round().astype("uint8")), (i % cols * size, i // cols * size))
    image.save(dest / "depth.png", optimize=True)


if __name__ == "__main__":
    import sys
    export_depth(Path(sys.argv[1]), Path(__file__).resolve().parents[2] / "game/actors/traveller/sword")
