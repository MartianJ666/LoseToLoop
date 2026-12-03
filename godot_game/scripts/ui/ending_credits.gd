extends Control
## One continuous roll from the reference's final logo card to the title screen.
signal finished
const REGULAR=preload("res://assets/fonts/HarmonyOS_Sans_SC_Regular.ttf")
const MEDIUM=preload("res://assets/fonts/HarmonyOS_Sans_SC_Medium.ttf")
const GAME_LOGO=preload("res://assets/branding/lose-to-loop.png")
const TEAM_LOGO=preload("res://assets/branding/quastars.png")
const GAME_REGION=Rect2(158,61,1814,605)
const TEAM_REGION=Rect2(160,411,1781,332)
const FINAL_TEXT="焜星Quastars再次衷心感谢您对本游戏的支持！"
const FINAL_Y=2270.0
const LOGO_HOLD=3.2
const FAST_SPEED=68.0
const SLOW_SPEED=24.0
const RAMP=1.2
const WEBSITE_OFFSET=1430.0
const SPEED_BLEND=1.4
const DISTANCE=FINAL_Y-360.0
const FAST_DURATION=(WEBSITE_OFFSET-FAST_SPEED*RAMP*.5)/FAST_SPEED
const BLEND_DISTANCE=(FAST_SPEED+SLOW_SPEED)*SPEED_BLEND*.5
const SLOW_DURATION=(DISTANCE-WEBSITE_OFFSET-BLEND_DISTANCE-SLOW_SPEED*RAMP*.5)/SLOW_SPEED
const ROLL_DURATION=RAMP+FAST_DURATION+SPEED_BLEND+SLOW_DURATION+RAMP
const CENTER_HOLD=1.0
const CLEAR_DURATION=.85
const EXPAND_DURATION=.55
const FINAL_HOLD=.9
const OUT_DURATION=.6
const BLACK_HOLD=.7
const TITLE_FADE=1.3
const ROLL_END=LOGO_HOLD+ROLL_DURATION
const CLEAR_AT=ROLL_END+CENTER_HOLD
const EXPAND_AT=CLEAR_AT+CLEAR_DURATION
const OUT_AT=EXPAND_AT+EXPAND_DURATION+FINAL_HOLD
const RETURN_AT=OUT_AT+OUT_DURATION+BLACK_HOLD
const LINES=[
	[835.0,"制作人",22,true],
	[887.0,"MartianJ  Amber  RinGin",32,true],
	[1002.0,"程序/宣发（等）",22,false],
	[1048.0,"MartianJ",28,true],
	[1150.0,"策划/文案",22,false],
	[1196.0,"Amber",28,true],
	[1298.0,"音乐",22,false],
	[1344.0,"RinGin",28,true],
	[1472.0,"致谢名单",22,true],
	[1528.0,"所有Agent",26,false],
	[1576.0,"TapTap平台",26,false],
	[1624.0,"制作过程中所有提出宝贵建议的朋友们",25,false],
	[1672.0,"屏幕前的你",26,false],
	[1810.0,"B站 MartianJ_sk 欢迎关注",26,true],
	[1938.0,"《失谐周期》游戏本体、版权等均为焜星Quastars所有。",23,false],
	[2060.0,"了解我们：www.quastars.com",24,false],
	[2110.0,"《失谐周期》官方网站：losetoloop.quastars.com",24,false]
]
var host: Control
var clock=0.0
var suspended=false
var completed=false
var manual_clock=false
var game_atlas: AtlasTexture
var team_atlas: AtlasTexture
var can_skip=false
var skip_button: Button

func _ready() -> void:
	name="EndingCredits"; size=Vector2(1280,720)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	game_atlas=AtlasTexture.new(); game_atlas.atlas=GAME_LOGO; game_atlas.region=GAME_REGION
	team_atlas=AtlasTexture.new(); team_atlas.atlas=TEAM_LOGO; team_atlas.region=TEAM_REGION
	host.set_meta("credits_active",true)
	host.set_meta("active_credits",self)
	can_skip=host.preferences.credits_seen or (host.rain!=null and host.rain.replaying_departure)
	host.set_meta("credits_skippable",can_skip)
	host.preferences.credits_seen=true; host.preferences.save_settings()
	if can_skip:
		skip_button=preload("res://scripts/ui/action_button.gd").new()
		skip_button.name="SkipCredits"; skip_button.symbol="skip"
		skip_button.text="跳过感谢动画"; skip_button.tooltip_text=Localization.tr_text(skip_button.text)
		skip_button.accessibility_name=skip_button.tooltip_text
		skip_button.position=Vector2(1146,36); skip_button.size=Vector2(48,48)
		skip_button.pressed.connect(request_skip); add_child(skip_button)
	queue_redraw()

func _exit_tree() -> void:
	if is_instance_valid(host) and host.get_meta("active_credits",null)==self:
		host.set_meta("credits_active",false); host.set_meta("credits_skippable",false)
		host.remove_meta("active_credits")

func request_skip() -> bool:
	if not can_skip or completed: return false
	return_to_title(); return true

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED: suspended=true
	elif what==NOTIFICATION_APPLICATION_RESUMED: suspended=false

func _process(delta: float) -> void:
	if manual_clock or suspended or completed: return
	clock+=delta
	if clock>=RETURN_AT:
		return_to_title(); return
	queue_redraw()

func seek(seconds: float) -> void:
	clock=clampf(seconds,0.0,RETURN_AT); queue_redraw()

static func roll_offset(seconds: float) -> float:
	var t=clampf(seconds-LOGO_HOLD,0.0,ROLL_DURATION)
	# Names move briskly; ease into a slower reading pace as the websites enter.
	if t<RAMP: return FAST_SPEED*(t*.5-RAMP*sin(PI*t/RAMP)/(2.0*PI))
	if t<RAMP+FAST_DURATION: return FAST_SPEED*(t-RAMP*.5)
	var u=t-RAMP-FAST_DURATION
	if u<SPEED_BLEND:
		return WEBSITE_OFFSET+FAST_SPEED*u+(SLOW_SPEED-FAST_SPEED)*(u*.5-SPEED_BLEND*sin(PI*u/SPEED_BLEND)/(2.0*PI))
	u-=SPEED_BLEND
	if u<SLOW_DURATION: return WEBSITE_OFFSET+BLEND_DISTANCE+SLOW_SPEED*u
	var tail=ROLL_DURATION-t
	return DISTANCE-SLOW_SPEED*(tail*.5-RAMP*sin(PI*tail/RAMP)/(2.0*PI))

func maximum_font_size() -> int:
	return clampi(int(floor(1140.0/REGULAR.get_string_size(Localization.tr_text(FINAL_TEXT),HORIZONTAL_ALIGNMENT_LEFT,-1,100).x*100.0)),28,80)

func final_font_size() -> int:
	var maximum=maximum_font_size()
	var amount=smoothstep(EXPAND_AT,EXPAND_AT+EXPAND_DURATION,clock)
	return roundi(lerpf(28.0,float(maximum),amount))

func draw_center(value: String, center_y: float, px: int, strong: bool, alpha: float) -> void:
	if center_y+px<0 or center_y-px>720 or alpha<=0.0: return
	value=Localization.tr_text(value)
	var font=MEDIUM if strong else REGULAR
	var width=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var baseline=center_y+(font.get_ascent(px)-font.get_descent(px))*.5
	draw_string(font,Vector2(640.0-width*.5,baseline),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(1,1,1,alpha))

func draw_final(center_y: float, alpha: float) -> void:
	if center_y-80>720 or alpha<=0.0: return
	var value=Localization.tr_text(FINAL_TEXT)
	var maximum=maximum_font_size()
	var amount=smoothstep(EXPAND_AT,EXPAND_AT+EXPAND_DURATION,clock)
	var factor=lerpf(28.0/maximum,1.0,amount)
	var width=REGULAR.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,maximum).x
	var baseline=(REGULAR.get_ascent(maximum)-REGULAR.get_descent(maximum))*.5
	# Scale one high-resolution glyph run continuously, rather than stepping font sizes.
	draw_set_transform(Vector2(640,center_y),0,Vector2.ONE*factor)
	draw_string(REGULAR,Vector2(-width*.5,baseline),value,HORIZONTAL_ALIGNMENT_LEFT,-1,maximum,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var bounds: Rect2=host.content_bounds
	draw_rect(bounds.grow(8),Color.BLACK)
	var offset=roll_offset(clock)
	var earlier_alpha=1.0-smoothstep(CLEAR_AT,EXPAND_AT,clock)
	var game_alpha=smoothstep(.15,1.3,clock)*earlier_alpha
	var team_alpha=smoothstep(1.4,2.5,clock)*earlier_alpha
	draw_texture_rect(game_atlas,Rect2(255,232-offset,770,257),false,Color(1,1,1,game_alpha))
	draw_center("POWERED BY",523-offset,25,true,team_alpha)
	draw_texture_rect(team_atlas,Rect2(387,583-offset,506,94.3),false,Color(1,1,1,team_alpha))
	for entry in LINES:
		draw_center(entry[1],entry[0]-offset,int(entry[2]),entry[3],earlier_alpha)
	var final_alpha=1.0-smoothstep(OUT_AT,OUT_AT+OUT_DURATION,clock)
	draw_final(FINAL_Y-offset,final_alpha)
	# Keep the same cinematic reading frame on taller tablet displays.
	if bounds.position.y<0: draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,-bounds.position.y)),Color.BLACK)
	if bounds.end.y>720: draw_rect(Rect2(bounds.position.x,720,bounds.size.x,bounds.end.y-720),Color.BLACK)

func return_to_title() -> void:
	if completed: return
	completed=true
	host.set_meta("credits_active",false); host.set_meta("credits_skippable",false)
	if host.rain!=null: host.rain.return_to_title()
	else: host.show_title()
	# This shield belongs to the host: show_title queues this roll for deletion.
	var shield=preload("res://scripts/ui/viewport_scrim.gd").new()
	shield.name="CreditsTitleFade"; shield.host=host; shield.color=Color.BLACK
	shield.mouse_filter=Control.MOUSE_FILTER_STOP; shield.z_index=120
	host.root.add_child(shield)
	var tween=host.create_tween()
	tween.tween_property(shield,"modulate:a",0.0,TITLE_FADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(shield.queue_free)
	finished.emit()
