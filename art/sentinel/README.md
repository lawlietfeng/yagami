# 桥头岗实战 V1

[枯骨哨兵三视图](枯骨哨兵三视图.png) · [模型与动作](枯骨哨兵.blend) · [旧卫长剑](旧卫长剑.blend) · [试玩与按键](../../README.md#本次完成与待确认)

## 源文件

- `sentinel.py` 生成哨兵的分件网格、刚性骨架、关键帧、正交颜色和法线图集。时间轴包含警戒、行走、发现、转身、横扫、低刺、破韧和死亡。每侧 170 帧，左侧从模型另一面投影。离线投影直接读取生成时的几何与姿势，不读取手改后的哨兵 blend。
- `guard_sword.py` 将旅人烘焙脚本复制到临时目录，通过 `guard_model.py` 生成 48 格旧卫长剑，在副本中烘焙低刺，输出角色、佩剑、深度、法线和握点。哨兵使用同一把旧卫长剑网格。
- `reaction.py` 从旅人骨架烘焙后仰和战败，每侧分别覆盖两把剑的持剑和佩剑状态。`sounds.py` 合成短音效。`letters.py` 从战斗脚本文字制作离线界面贴图，依赖 macOS 的黑体字体。
- 重新生成会覆盖对应输出。现有图集可直接导入 Godot，试玩无需重新建模。保留手改版本前请先备份。下列命令在项目根目录执行，使用 Python 3.11、bpy 4.5.18、NumPy 1.26.4、Pillow 和 OpenEXR。

```sh
work=$(mktemp -d)
python art/sentinel/guard_sword.py "$work/sword"
python art/sentinel/sentinel.py
python art/sentinel/reaction.py "$work/reaction"
python art/sentinel/sounds.py
python art/sentinel/letters.py
```

## 验证与导出

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/duel.gd
godot --headless --path game --script res://tests/sword.gd
godot --headless --path game --script res://tests/verify.gd
mkdir -p output/桥头岗第一版/web
godot --headless --path game --export-release Mac
godot --headless --path game --export-release Web
python tools/pack_traveller.py
```

需要 Godot 4.8 以及对应的 Mac 和单线程 Web 导出模板。录像通过实机控制器重放固定输入，右、左各打一轮旅人旧剑和一轮旧卫长剑。每轮从独立测试站位开始。

```sh
godot --path game --resolution 1920x1080 --disable-vsync --fixed-fps 60 --write-movie "$work/bridge.avi" --script res://tests/bridge_replay.gd
ffmpeg -i "$work/bridge.avi" -c:v libx264 -crf 16 -pix_fmt yuv420p -c:a aac -movflags +faststart output/桥头岗第一版/桥头岗-左右实战.mp4
```
