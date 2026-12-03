extends Control
const D=preload("res://scripts/ui/chapter_design.gd")
var host: Control

func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.label(self,"结尾流程预览",Vector2(101,157),800,48,D.TEXT)
	host.label(self,"失谐周期  /  Lose To Loop",Vector2(104,226),800,21,D.MUTED)
	host.label(self,"核对包裹的来历，带着记忆走出唱片行。",Vector2(106,325),1000,26,D.TEXT)
	host.label(self,"这是独立的预览存档，可以放心重试。",Vector2(106,373),1000,18,D.MUTED)
	host.button(self,"体验结尾",Rect2(106,489,298,63),func(): launch("parcel"))
	host.button(self,"完整末段",Rect2(433,489,298,63),func(): launch("return"))
	host.button(self,"从头游玩",Rect2(760,489,298,63),host.new_game)
	host.label(self,"体验结尾从旧物核对开始；完整末段包含记忆排序、间隔与选曲。",Vector2(108,582),1080,17,D.MUTED)
	queue_redraw()

func launch(stage: String) -> void:
	host.rain=preload("res://scripts/rain_chapter.gd").new(host)
	host.rain_active=true; host.started=true
	var c=host.rain
	c.model.path="user://ending_demo_story.json"
	c.model.flags={"filed":true,"tag":true,"returned":true,"intro_seen":true,"opening_complete":true,"parcel":true,"lifted":true}
	var overload=c.model.overload
	overload.stage="waiting"; overload.knot=3; overload.photo_seen=true
	overload.rings=[0,2,5]; overload.needle_taken=true; overload.taps=3
	overload.routes=[0,1,1,1,1,1]; overload.pressed_beats=3; overload.seal_step=4
	c.model.door.stage=stage
	if stage=="parcel":
		c.model.door.order=[0,1,2,3,4,5]; c.model.door.gaps=[1,2,1,3,2]
		c.model.door.focus=[true,false,false,true,false,true]; c.model.door.needle_placed=true
	c.rewind.reset(c)
	c.show("door")

func _draw() -> void:
	draw_rect(host.content_bounds,Color(D.INK,.88))
	draw_line(Vector2(107,291),Vector2(1171,291),D.RULE,1,true)
