extends RefCounted
# Visual contours are independent of forgiving touch targets. Never outline a hit rectangle.
static var alpha_cache: Dictionary={}
static func polygon(points: Array) -> PackedVector2Array:
	var p=PackedVector2Array()
	for v in points: p.append(Vector2(v[0],v[1]))
	return p
static func ring(center: Vector2,radius: float) -> PackedVector2Array:
	var p=PackedVector2Array()
	for i in range(96): p.append((center+Vector2.from_angle(i*TAU/96)*radius).snapped(Vector2(2,2)))
	return p
static func paper(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
static func sprite(path: String,r: Rect2) -> Array:
	if not alpha_cache.has(path):
		var texture=load(path) as Texture2D
		var pixels=texture.get_image()
		if pixels.is_compressed(): pixels.decompress()
		var mask=BitMap.new();mask.create_from_image_alpha(pixels,.5)
		alpha_cache[path]={"size":pixels.get_size(),"loops":mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,pixels.get_size()),.6)}
	var data: Dictionary=alpha_cache[path]
	var loops: Array=[]
	for loop in data.loops:
		if loop.size()<4: continue
		var area=0.0
		for i in range(loop.size()):area+=loop[i].cross(loop[(i+1)%loop.size()])
		if absf(area)<6:continue
		var mapped=PackedVector2Array()
		for p in loop:mapped.append((r.position+Vector2(p)*r.size/Vector2(data.size)).snapped(Vector2(2,2)))
		loops.append(mapped)
	return loops
static func attach(hit: Control,view: String,caption: String,model: RefCounted) -> void:
	var loops: Array=[]
	if view=="room":
		match caption:
			"查看唱机":
				loops=[polygon([[100,552],[109,535],[130,501],[154,463],[169,451],[229,449],[345,449],[405,450],[440,446],[449,440],[458,438],[465,443],[466,450],[500,449],[507,455],[512,493],[522,552],[523,572],[512,578],[506,586],[479,590],[465,585],[464,579],[154,579],[149,585],[120,588],[113,583],[104,579]])]
			"翻看寄存单":loops=sprite("res://assets/art/native/ledger-stand.png",Rect2(1108,496,104,111))
			"查看风铃":loops=sprite("res://assets/art/native/bell-free.png" if model.has("tag") else "res://assets/art/native/bell-tied.png",Rect2(Vector2(191,162)+Vector2(-32,-72)*.58,Vector2(64,176)*.58))
			"拿起湿纸包裹":loops=[polygon([[582,601],[754,601],[747,630],[586,631]])]
			"查看包裹":loops=[paper(Rect2(570,479,181,119))]
			"查看木盒":loops=[paper(Rect2(592,479,157,108))]
			"查看照片":loops=[paper(Rect2(790,469,123,111))]
			"查看纸条":loops=[paper(Rect2(976,492,127,76))]
			"处理第二张":loops=[ring(Vector2(1016,547),37)]
			"收好唱片","重看归档":loops=[paper(Rect2(801,596,108,27))]
	elif view=="parcel" and model.has("parcel"):
		match caption:
			"第一张唱片":loops=[ring(Vector2(426,391),111)]
			"旧照片":loops=[paper(Rect2(590,276,172,146))]
			"木盒":loops=[paper(Rect2(781,358,144,154))]
			"读纸条":loops=[paper(Rect2(797,530,203,67))]
	elif view=="cabinet" and model.has("score") and caption=="带谱纸看书架":loops=[paper(Rect2(347,305,339,127))]
	elif view=="player" and caption=="翻看维修夹":loops=[paper(Rect2(857,464,273,115))]
	for loop in loops:
		var local=PackedVector2Array()
		for point in loop:local.append(point-hit.position)
		hit.visual_contours.append(local)
