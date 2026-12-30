extends Polygon2D

# 固定长度的红布由一列带质量的节点构成，衣领是唯一固定端。
const COUNT := 20
const SEG := 14.6
var current := PackedVector2Array()
var before := PackedVector2Array()
var strip := PackedVector2Array()
var root := Vector2.ZERO

func _ready() -> void:
	texture = preload("res://assets/traveller/scarf.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var map := PackedVector2Array()
	var faces: Array = []
	for i in range(COUNT + 1):
		var u := float(i) / COUNT
		var x := (1.0 - u) * texture.get_width()
		map.append(Vector2(x, 0.1))
		map.append(Vector2(x, texture.get_height() - 0.1))
		if i < COUNT:
			var k := i * 2
			faces.append(PackedInt32Array([k, k+1, k+3, k+2]))
	uv = map
	strip.resize(map.size())
	current.resize(COUNT + 1)
	before.resize(COUNT + 1)
	polygon = strip
	polygons = faces

func initialise(anchor: Vector2, face: float) -> void:
	root = anchor
	for i in range(COUNT + 1):
		var d := float(i) / COUNT
		var p := anchor + Vector2(-face*SEG*i*0.89, i*SEG*0.435 + 6.0*sin(6.28*d))
		current[i] = p
		before[i] = p
	drape(0.0)

func step(anchor: Vector2, face: float, v: Vector2, gust: float, t: float, dt: float) -> void:
	root = anchor
	var drag := exp(-dt*6.5)
	var running := minf(absf(v.x)/550.0, 1.0)
	for i in range(1, COUNT+1):
		var f := float(i)/COUNT
		var p := current[i]
		var inertia := (p-before[i])*drag
		before[i] = p
		var flutter := sin(t*4.2-f*7.7) + 0.4*cos(t*6.9-f*8.0)
		var wind := Vector2(-face*(1940.0 + 1380.0*gust + running*850.0),
			1100.0 - running*850.0 + flutter*(650.0 + 1000.0*f) - gust*650.0)
		current[i] = p + inertia + wind*dt*dt
	# 反复求解相邻约束，降低高速转身或落地时的拉长量。
	for iteration in range(9):
		current[0] = anchor
		for i in range(1,COUNT+1):
			var rel := current[i]-current[i-1]
			var delta := rel-rel.normalized()*SEG
			if i == 1:
				current[i] -= delta
			else:
				current[i-1] += delta*0.49
				current[i] -= delta*0.51
	# 软弯曲约束，令布料在突然掉头时仍然保持连续曲线。
	for i in range(1,COUNT):
		current[i] = current[i].lerp((current[i-1]+current[i+1])*0.5, 0.29)
	drape(t)

func drape(t: float) -> void:
	position = root
	for i in range(COUNT+1):
		var dir := (current[mini(COUNT,i+1)] - current[maxi(0,i-1)]).normalized()
		var normal := Vector2(dir.y, -dir.x)
		var phase := float(i)/COUNT
		var width := 29.0*(0.88+0.12*cos(t*3.35-phase*12.0))
		var local := current[i] - root
		strip[i*2] = local - normal*width
		strip[i*2+1] = local + normal*width
	polygon = strip
