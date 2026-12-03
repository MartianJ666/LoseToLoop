extends Control
var progress: float = 0.0
var spinning: bool = false
var mode: String = "a"
var stable: bool = false
var environment: bool = false
var offset: int = 0
var angle: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if spinning: angle += delta*3.49
	queue_redraw()

func _draw() -> void:
	var c = Vector2(220,176)
	draw_rect(Rect2(24,22,400,312),Color("#515d65"))
	draw_rect(Rect2(32,30,384,296),Color("#303a43"))
	draw_circle(c,137,Color("#7c8280"))
	draw_circle(c,132,Color("#111820"))
	for rad in range(42,130,4): draw_arc(c,rad,0,TAU,128,Color("#29333e"),1)
	draw_arc(c,123,.48,.80,32,Color("#657789"),5)
	draw_arc(c,117,3.62,3.99,32,Color("#465361"),3)
	draw_circle(c,37,Color("#bba587") if mode=="a" else Color("#708f96"))
	draw_line(c,c+Vector2(cos(angle),sin(angle))*29,Color("#8b4047"),3)
	draw_circle(c,4,Color("#111820"))
	var tip = Vector2(284,247) if spinning else Vector2(354,271)
	draw_line(Vector2(375,75),Vector2(358,210),Color("#c3c7bc"),6)
	draw_line(Vector2(358,210),tip,Color("#c3c7bc"),6)
	draw_rect(Rect2(tip-Vector2(10,4),Vector2(22,10)),Color("#18232d"))
	# Each block is one beat: a shared visual representation of the same source events.
	for row in range(2 if mode=="compare" else 1):
		var y = 373+row*52
		for b in range(8):
			var x = 38+b*47
			var gap = b==4 or b==5
			var col = Color("#78abb8")
			if row==0 and (mode=="a" or mode=="compare"):
				if gap and stable: col = Color("#222e3a")
			else:
				col=Color("#3e5261")
				var k = 3+offset if mode=="compare" else 3
				if b==k or b==k+1: col=Color("#d7b378") if environment else Color("#69757a")
			draw_rect(Rect2(x,y,41,26),col)
		var px = 38+progress/6.0*376
		draw_line(Vector2(px,y-6),Vector2(px,y+32),Color("#f1e7ce"),2)
	if mode=="compare":
		var x = 38+(3+offset)*47
		for dx in [0.0,23.5,47.0]: draw_rect(Rect2(x+dx,426,7 if dx<47 else 19,18),Color("#efc47d"))
