extends HTTPRequest
## 只有分包网页需要网络；本地应用和离线网页始终使用随包资源。
var available:=false
var fetching:=false
var failed:=false
var resume_action:=Callable()
var game

func _ready() -> void:
	available=not OS.has_feature("web") or ResourceLoader.exists("res://chapter/area1.png")
	request_completed.connect(complete)
	timeout=75.

func fetch() -> void:
	if available or fetching or not OS.has_feature("web"):
		return
	failed=false
	fetching=true
	var url:String=JavaScriptBridge.eval("new URL('cathedral.pck',document.baseURI).href",true)
	if request(url)!=OK:
		fail()

func fail() -> void:
	fetching=false
	failed=true
	game.panel.queue_redraw()

func require_pack(action:Callable) -> bool:
	if available:
		return true
	resume_action=action
	game.menu="loading"
	fetch()
	game.panel.queue_redraw()
	return false

func complete(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray) -> void:
	if result!=RESULT_SUCCESS or status!=200 or body.size()<112 or body.slice(0,4).get_string_from_ascii()!="GDPC":
		fail()
		return
	var file=FileAccess.open("user://cathedral.pck",FileAccess.WRITE)
	if file==null:
		fail()
		return
	file.store_buffer(body)
	file.close()
	if not ProjectSettings.load_resource_pack("user://cathedral.pck"):
		fail()
		return
	fetching=false
	available=true
	if resume_action.is_valid():
		var action=resume_action
		resume_action=Callable()
		game.menu=""
		action.call()
