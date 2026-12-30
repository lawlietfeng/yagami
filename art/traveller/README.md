# 祈愿旅人 · 角色样片

[项目进度](../../README.md) · [三视图](../references/祈愿旅人.png) · [Blender 源文件](祈愿旅人.blend) · [Godot 工程](../../game/project.godot)

## 编辑与导出

Blender 4.5 的时间轴标有左右各 16 个动作片段。骨骼控制身体，左右衣摆用形态键，领巾和布结随躯干烘焙。长巾由 [silk.gd](../../game/actors/traveller/silk.gd) 从 `ScarfPin` 挂点实时解算，用 18 段惯性骨架控制布面，沿布长传递起伏并分别绘制两侧折面和开衩。动画时间轴按帧存储，片段速率和步长见工程内的 `clips.json`。

在项目根目录执行以下命令，可以从保存好的模型生成[角色图集](../../game/actors/traveller/traveller.png)、[法线图集](../../game/actors/traveller/normals.png)和挂点数据。运行现有样片不需要这些 Python 依赖。

```sh
frames="$(mktemp -d)"
uv run --no-project --python 3.11 --with bpy==4.5.18 --with numpy==1.26.4 python art/traveller/bake.py --out "$frames"
uv run --no-project --python 3.11 --with numpy==1.26.4 --with OpenEXR==3.5.5 --with pillow==13.0.0 python art/traveller/pixel.py "$frames"
```

Cycles 用正交相机逐帧输出 480 × 480 多层 EXR。每 5 × 5 个采样点确定一个像素的材质、法线和明暗。每格 96 × 96 px，脚底原点为 (48, 88)。左右动作分别渲染。颜色图与法线图共用帧号，法线 RGB 表示右、上、朝向镜头。

只有在更改了 [model.py](model.py) 或 [motion.py](motion.py) 后，才需要在第一条 Python 命令中添加 `--build`。**该选项会覆盖现有 .blend，手工编辑过的模型请先另存。** [stage.py](stage.py) 用旧试作的天空、云层和石桥素材生成场景像素图，另行绘制远城、桥灯、透空栏杆和近景。

## 运行与验证

以下命令中的 `godot` 指 Godot 4.8 可执行文件。第一次打开先导入资源。

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/verify.gd
godot --path game
```

自动检查涵盖 368 帧图集、左右待机高度、行走落脚、转身时长与打断、起跑和制动、长短跳、跑跳承重与连跳打断、高处落地、黑日和教堂视差、围巾垂落、段长约束和双向跑动时的布面起伏、桥端边界和重置。按 `L` 可对比基础明暗与动态光照。

## 打包与录像

安装 Godot 4.8 对应导出模板后，可使用项目中的 Mac 和 Web 两个预设。离线网页版把单线程 Web 导出的文件合为一个 HTML。

```sh
mkdir -p output/祈愿旅人/web
godot --headless --path game --export-release Mac
godot --headless --path game --export-release Web
python3.12 tools/pack_traveller.py
```

以下回放使用游戏本身的控制器，在图形模式下按固定输入录制 960 帧。需要 FFmpeg。

```sh
shots="$(mktemp -d)"
mkdir -p output/祈愿旅人
godot --path game --fixed-fps 60 --disable-vsync --resolution 1920x1080 --script res://tests/capture.gd -- "$shots"
ffmpeg -framerate 60 -i "$shots/%04d.png" -c:v libx264 -preset fast -crf 13 -pix_fmt yuv420p -vf scale=out_color_matrix=bt709 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -movflags +faststart output/祈愿旅人/祈愿旅人-实机.mp4
```

## 旅人旧剑

[剑与剑鞘](旅人旧剑.blend)和[单手剑第八版动作](单手剑第八版.blend)独立于祈愿旅人封版模型。用 [old_sword.py](old_sword.py) 生成实体武器，用 [sword_pose.py](sword_pose.py) 调整姿势。以下命令会重建这两个单手剑源文件，不改动祈愿旅人及已归档的旧版动作。手工编辑后先另存。

```sh
frames="$(mktemp -d)"
uv run --no-project --python 3.11 --with bpy==4.5.18 --with numpy==1.26.4 --with pillow==13.0.0 python art/traveller/old_sword.py
uv run --no-project --python 3.11 --with bpy==4.5.18 --with numpy==1.26.4 --with OpenEXR==3.5.5 --with pillow==13.0.0 python art/traveller/sword.py "$frames"
godot --headless --path game --import
godot --headless --path game --script res://tests/verify.gd
godot --headless --path game --script res://tests/sword.gd
```

[战斗图集](../../game/actors/traveller/sword/)有 900 帧，每格 136 × 136，原点 (68, 117)。另有 368 帧入鞘移动图集沿用第四版格子。[早期动作](../../archive/2026-12-17/单手剑旧稿/README.md)已归档。第八版使用实体剑，运行时无需旋转、缩放二维剑贴图。

- [motion.py](motion.py) 控制右腕旋转和收剑时的双臂。朝角色左侧为正偏航。调整 [sword_pose.py](sword_pose.py) 时同步核对两种起手与下压斩的衔接，以及换脚转向。
- [sword.py](sword.py) 将剑绑定至 Hand.R，剑鞘绑定至 Pelvis。sockets.json 依次记录握点、剑尖、刃肩两侧的三维坐标，每组为右、下、远离镜头。每帧核对握点及 42 格实体剑长。
- [blade_depth.py](blade_depth.py) 从同一批 EXR 提取遮挡深度。Godot 在三维中插值刃轨，按正交视角投影，使用 [trail.gdshader](../../game/actors/traveller/sword/trail.gdshader) 比对深度。实机没有运行 Blender 或实时三维骨骼。

第八版地面三击、空中两击和换向按 60 FPS 烘焙，地面三击衔接点分别为 14、12、19 帧。空中横斩第 16 帧衔接俯击，俯击最多播放到第 18 帧，落地进入 30 FPS 的 brace。两次攻击间换向另加 6 帧。单手剑成品使用独立目录，保留早期成品。导出时需安装对应 Godot 模板。

第八版冲刺上斩 dash 第 15 帧接 press 第 5 帧，第 18 帧可切 dash_run 接回奔跑。未拔剑时前 5 帧用 dash_draw，反向接招经过 turn_dash。图集为每格 136 像素、30 行 30 列。录制普通动作回归时去掉命令末尾的 dash。

第七版用 press 替换第二击 rise，turn_press 从低位换向。沿用第五版的 DRIVE 控制骨盆位移、髋部转角和衣摆后扬。烘焙时检查双脚在两次发力间的位置，以及双脚、头和髋在交接帧的连续性。[第四版动作](../../archive/2026-12-17/单手剑旧稿/单手剑第四版.blend)保留作对照。沿用第四版的 TIP_HEIGHT 指定剑尖离脚底的高度，反求手腕俯仰角。持剑起跑与急停由 carry 和手腕滞后控制。armed_coast 为松开 Shift 继续步行的过渡。

```sh
mkdir -p output/单手剑第八版/web
godot --headless --path game --export-release Mac "$PWD/output/单手剑第八版/旅人旧剑.app"
godot --headless --path game --export-release Web "$PWD/output/单手剑第八版/web/index.html"
python3.12 tools/pack_traveller.py output/单手剑第八版/web/index.html output/单手剑第八版/旅人旧剑.html
shots="$(mktemp -d)"
godot --path game --disable-render-loop --fixed-fps 60 --disable-vsync --resolution 1920x1080 --script res://tests/sword.gd -- "$shots" dash
ffmpeg -framerate 60 -i "$shots/%04d.png" -c:v libx264 -crf 14 -preset fast -pix_fmt yuv420p -movflags +faststart output/单手剑第八版/旅人旧剑-实机.mp4
```
