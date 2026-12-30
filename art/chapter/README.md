# 第一章制作源

入口为 [game/chapter/chapter.tscn](../../game/chapter/chapter.tscn)。桥头岗入口仍为 game/main.tscn。离线重做时从仓库根目录运行，勿覆盖手工编辑过的模型。已有图集无需重烘。

- backgrounds.sh、rooms.sh、floors.sh、story.sh、icons.sh 属于按需付费的原画生成脚本。保留现有原图，生成时跳过已有文件。prepare.py 和 cinema.py 仅用 Pillow 做像素缩放与裁切。图标以 sips 缩放至 384 方形。
- fauna.py 按原像素画蝠翼、丝蛛；knights.py 与 water.py 复用哨兵绑定与投影代码，将多段网格绑定到独立的骨骼轨迹，写入两侧图集、法线与 Blender 源。水道小怪在独立进程内构建。
- movement.py、weapons.py 使用原旅人骨架和正交相机。参数一为独立临时目录。只重做一种武器可追加 whip、daggers、spear 或 tide。脚本会覆盖本目录同名的烘焙工程。使用与哨兵相同的 Python 3.11、bpy 4.5、NumPy、OpenEXR、Pillow。
- 字体为 @fontsource/noto-serif-sc 5.3.2，chinese-simplified 和 latin，字重 600。用 fontTools 将 WOFF2 还原为 OpenType，许可随工程保存在 game/chapter/OFL.txt。
- Godot 4.8 重新导入后运行 tools/test_chapter.sh。导出使用 tools/build_chapter.py 的 --godot、--templates 选项，模板目录需有 macos.zip 和 web_nothreads_release.zip。脚本复制独立工程导出，避免覆盖桥头岗。
