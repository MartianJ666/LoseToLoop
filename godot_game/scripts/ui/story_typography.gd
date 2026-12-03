extends RefCounted
const D=preload("res://scripts/ui/chapter_design.gd")
# Highlight only words already visible in the current text. Never append a clue or answer.
# Context keeps a later chapter's vocabulary from marking ordinary earlier dialogue.
const TERMS={
	"room":["湿纸包裹","柜台下方"],
	"parcel":["绳头","绳圈","包装纸","向右","向下","向上"],
	"photo":["扶门的手","门槛","浅色布带","布带","风铃"],
	"letter":["第一张唱片","木盒","照片背面"],
	"box":["第一张唱片","7 个音符","7个音符","底扣","柜门钥匙"],
	"cabinet":["最左端","最右端","锁孔","谱纸","柜门钥匙"],
	"shelf":["谱纸","书脊","最左端","最右端","端点","翻面"],
	"repair":["从内向外","接缝","旧胶","沟槽","碎片","闭合圆环"],
	"player":["深色侧","浅色侧","敲击间隔","起点","转速","完全重合","第一张唱片"],
	"memory":["脚步","门槛","扶门的手","风铃","三次敲击"],
	"bell":["浅色布带","布带","取件签","风铃"],
	"ledger":["取件签","寄存单","三号柜"],
	"file":["取件签","寄存单","封套","三号柜"],
	"ending":["取件签背面","新包裹","三号柜"],
	"climax":["三次敲击","微光","白色涟漪"],
	"overload":["黑唱针","黑色唱针","母盒","空白母盘","压痕","铜环","盘沿","沟槽","白色涟漪"],
	"door":["黄铜门把","铜门把","门把","第二张唱片","黑色唱针","黑唱针","风铃","涌现"],
	"opening":["湿纸包裹","湿纸包"],
	"finale":["小满","收件人","原物主","过去"]
}

static func role_for(size: int) -> String:
	return "title" if size>=26 else "meta" if size<=17 else "body"

static func font_for(role: String) -> Font:
	return D.FONT if role=="title" else D.MEDIUM_FONT if role in ["meta","action","guide"] else D.BODY_FONT

static func accent_for(ink: Color) -> Color:
	# Dark ink on a paper clue needs a dark emphasis, never low-contrast pale gold.
	return Color("#69401b") if ink.get_luminance()<.28 else Color("#e2bd83")

static func spans(value: String, context: String, enabled: bool=true) -> Array:
	var result=[]
	var words: Array=TERMS.get(context,[]) if enabled else []
	var at=0; var start=0; var budget=3
	while at<value.length() and budget>0:
		var matched=""
		for word in words:
			if value.substr(at,str(word).length())==str(word) and str(word).length()>matched.length(): matched=word
		if matched.is_empty(): at+=1; continue
		if at>start: result.append({"text":value.substr(start,at-start),"key":false})
		result.append({"text":matched,"key":true}); at+=matched.length(); start=at; budget-=1
	if start<value.length(): result.append({"text":value.substr(start),"key":false})
	return result

static func populate(reading: RichTextLabel, value: String, context: String, ink: Color, role: String="body", alignment: int=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	reading.clear(); reading.push_paragraph(alignment)
	for part in spans(value,context,role in ["body","guide","clue"]):
		reading.push_font(D.FONT if part.key else font_for(role))
		reading.push_color(accent_for(ink) if part.key else ink)
		reading.add_text(part.text); reading.pop(); reading.pop()
	reading.pop()

static func escape(value: String) -> String:
	return value.replace("[","[lb]")

static func markup(value: String, context: String, ink: Color=D.TEXT) -> String:
	var output=""
	for part in spans(value,context):
		var safe=escape(part.text)
		output+="[b][color=#%s]%s[/color][/b]"%[accent_for(ink).to_html(false),safe] if part.key else safe
	return output

static func configure_rich(item: RichTextLabel, size: int=20) -> void:
	item.add_theme_font_override("normal_font",D.BODY_FONT)
	item.add_theme_font_override("bold_font",D.FONT)
	item.add_theme_font_override("italics_font",D.BODY_FONT)
	item.add_theme_font_override("bold_italics_font",D.FONT)
	item.add_theme_font_size_override("normal_font_size",size)
	item.add_theme_color_override("default_color",D.TEXT)
	item.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

