extends RefCounted
## One coordinate system for visible clues, hit targets and physical feedback.
const PHOTO_RECT=Rect2(189,199,476,357)
const PHOTO_IMAGE=Rect2(201,211,452,333)
const PHOTO_SOURCE=Vector2(480,360)
const PHOTO_DETAILS={
	"hand":Rect2(283,129,37,34),
	"ribbon":Rect2(261,93,26,68),
	"threshold":Rect2(210,267,61,38)
}
const MEMORY_HAND=Rect2(564,278,54,48)
const MEMORY_GAP=Rect2(705,302,64,62)
const MEMORY_STEP=Rect2(493,373,74,40)
const MEMORY_BELL=Rect2(673,174,42,112)
const ROUTE_POLYGONS=[
	[Vector2(320,479),Vector2(467,479),Vector2(494,568),Vector2(296,568)],
	[Vector2(525,446),Vector2(671,446),Vector2(697,535),Vector2(500,535)],
	[Vector2(731,413),Vector2(877,413),Vector2(904,502),Vector2(706,502)]
]
static func photo_detail(id: String) -> Rect2:
	var source: Rect2=PHOTO_DETAILS[id]
	return Rect2(PHOTO_IMAGE.position+source.position*PHOTO_IMAGE.size/PHOTO_SOURCE,source.size*PHOTO_IMAGE.size/PHOTO_SOURCE)
static func seam_angle(index: int) -> float:
	return -PI/2+index*TAU/6
static func piece_slot(id: int,rotation_steps: int) -> int:
	return posmod(id+rotation_steps,6)
static func piece_radius(radius: float,groove: int,world_angle: float,rotation_steps: int) -> float:
	# A rigid piece keeps its engraved grooves when it rotates or moves.
	return groove_radius(radius,groove,world_angle-rotation_steps*TAU/6)
static func sector_outline(center: Vector2,radius: float,id: int,rotation_steps: int=0) -> PackedVector2Array:
	var points=PackedVector2Array([center])
	var start=seam_angle(id)+rotation_steps*TAU/6
	for i in range(25): points.append(center+Vector2.from_angle(start+i*TAU/144)*radius)
	points.append(center)
	return points
static func groove_radius(radius: float,groove: int,angle: float,phase: int=0) -> float:
	var original=angle+phase*TAU/6
	return radius*(.32+groove*.16+.026*sin(original*3)+.035*cos(original*5))
