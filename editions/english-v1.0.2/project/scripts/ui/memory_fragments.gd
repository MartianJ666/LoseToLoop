extends Control
# Three physical details, always in the same places; no audio or timed advance.
const IMAGE=preload("res://assets/art/memory.png")
const FRAME=Rect2(108,173,820,461)
const REGIONS={
	"hand":[Vector2(430,367),Vector2(453,382),Vector2(506,399),Vector2(503,415),Vector2(447,401),Vector2(420,381)],
	"keys":[Vector2(515,406),Vector2(890,406),Vector2(890,450),Vector2(515,450)],
	"stool":[Vector2(625,509),Vector2(741,509),Vector2(741,537),Vector2(730,537),Vector2(730,598),Vector2(716,598),Vector2(716,537),Vector2(649,537),Vector2(649,598),Vector2(635,598),Vector2(635,537),Vector2(625,537)]
}
const LABELS={"hand":"那只手","keys":"琴键","stool":"琴凳"}
const LABEL_POS={"hand":Vector2(353,325),"keys":Vector2(708,369),"stool":Vector2(772,565)}
var selected: String=""
var seen: Array[String]=[]
var clock: float=0
var action_at: float=-10
var reduced_motion: bool=false

func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not reduced_motion: clock+=delta
	queue_redraw()

func _draw() -> void:
	draw_rect(FRAME.grow(12),Color("#161e20"))
	draw_texture_rect(IMAGE,FRAME,false,Color("#d5c9a6"))
	# A quiet veil keeps the recollection from becoming an asserted, complete scene.
	draw_rect(FRAME,Color(.10,.12,.13,.15))
	draw_line(Vector2(945,186),Vector2(945,630),Color(.68,.71,.58,.17),1,true)
	for id in REGIONS:
		var shape=PackedVector2Array(REGIONS[id])
		var edge=shape.duplicate(); edge.append(shape[0])
		var active=id==selected
		if active: draw_colored_polygon(shape,Color(.98,.83,.53,.11))
		draw_polyline(edge,Color(.98,.83,.53,.56 if active else .10 if id in seen else .23),1.2,true)
		var position: Vector2=LABEL_POS[id]
		draw_circle(position+Vector2(-12,-7),3,Color("#d6b57c") if id in seen else Color("#839a93"),id in seen,-1 if id in seen else 1,true)
		var center=Geometry2D.convex_hull(shape)
		var anchor=center[0]
		draw_line(position+Vector2(-12,3),anchor,Color(.84,.75,.57,.20),1,true)
	# A held fourth key and a resting hand survive the animation as visual evidence.
	if "keys" in seen:
		var key=Rect2(622,412,21,35)
		draw_rect(key,Color("#afa98f")); draw_line(key.position+Vector2(0,4),key.end-Vector2(0,30),Color("#4e5750"),2,true)
	if "hand" in seen:
		var settling=1.0 if reduced_motion else clampf((clock-action_at)/1.3,0,1)
		var hand=PackedVector2Array([Vector2(434,380),Vector2(460,397),Vector2(501,407),Vector2(498,415),Vector2(457,405),Vector2(430,388)])
		draw_colored_polygon(hand,Color("#c3b38d"))
		if selected=="hand" and settling<1:
			var tap=int((clock-action_at)/.32)
			if tap<3: draw_arc(Vector2(503,413),12+settling*24,PI,TAU,20,Color(.9,.81,.61,(1-settling)*.65),1.5,true)
	if "stool" in seen:
		for side in [-1,1]:
			var foot=Vector2(680+side*17,563+sin(clock*1.5+side)*2 if not reduced_motion else 563)
			draw_line(foot-Vector2(0,24),foot,Color("#7d8b83"),7,true)
			draw_line(foot,foot+Vector2(11,3),Color("#303d3e"),8,true)
		draw_line(Vector2(650,611),Vector2(735,611),Color(.8,.77,.64,.30),1,true)
