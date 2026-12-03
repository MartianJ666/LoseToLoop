extends "res://tests/test_ui_hierarchy.gd"
const CREDITS=preload("res://scripts/ui/ending_credits.gd")
const OUT_DIR="E:/LoseToLoop/experiments/credits-091/qa/"
var roll: Control

func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error("CREDITS: "+why)

func capture(id: String, t: float) -> void:
	roll.seek(t); await settle()
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT_DIR+id+".png")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	h=load("res://scenes/main.tscn").instantiate(); h.ending_demo_mode=true
	root.add_child(h); current_scene=h; await settle()
	var launcher=h.overlay.get_child(h.overlay.get_child_count()-1)
	launcher.launch("parcel"); c=h.rain
	c.model.door.stage="outside"; c.model.door.beat=5; c.show("door")
	var deadline=Time.get_ticks_msec()+6000
	while c.model.door.stage!="end" and Time.get_ticks_msec()<deadline: await process_frame
	check(c.model.has("story_complete"),"Existing departure saves completion before credits")
	roll=c.door_screen.ui.get_node("StoryFinale/EndingCredits")
	check(roll!=null,"The final departure transitions automatically into the roll")
	roll.manual_clock=true
	check(h.get_meta("credits_active",false),"Credits hold mouse and keyboard input")
	h.music.follow_story(); h.game_cursor._process(0)
	check(h.music.region=="credits" and not h.music.suppressed and not h.game_cursor.visible,"Credits continue the main score without the gameplay cursor")
	var copy=[]
	for entry in CREDITS.LINES:
		copy.append(entry[1])
		var font=CREDITS.MEDIUM if entry[3] else CREDITS.REGULAR
		check(font.get_string_size(entry[1],HORIZONTAL_ALIGNMENT_LEFT,-1,entry[2]).x<=1140,"Credit line stays in safe text width: "+entry[1])
	check(copy.has("MartianJ  Amber  RinGin") and copy.has("程序/宣发（等）") and copy.has("RinGin"),"All supplied creators and roles appear")
	check(copy.has("了解我们：www.quastars.com") and copy.has("《失谐周期》官方网站：losetoloop.quastars.com"),"Supplied .com domains are preserved")
	var previous=-1.0
	for i in range(0,int(ceil(CREDITS.RETURN_AT*4))):
		var t=float(i)/4.0; var offset=CREDITS.roll_offset(t)
		check(offset>=previous and offset<=CREDITS.DISTANCE+.01,"Roll never reverses or overshoots")
		previous=offset
	check(is_equal_approx(CREDITS.FINAL_Y-CREDITS.roll_offset(CREDITS.ROLL_END),360.0),"Last line stops exactly at the screen center")
	var fast_at=CREDITS.LOGO_HOLD+CREDITS.RAMP+3.0
	var slow_at=CREDITS.LOGO_HOLD+CREDITS.RAMP+CREDITS.FAST_DURATION+CREDITS.SPEED_BLEND+3.0
	var fast_distance=CREDITS.roll_offset(fast_at+.5)-CREDITS.roll_offset(fast_at)
	var slow_distance=CREDITS.roll_offset(slow_at+.5)-CREDITS.roll_offset(slow_at)
	check(slow_distance<fast_distance*.5,"Websites scroll at less than half the names speed")
	check(CREDITS.EXPAND_DURATION<=.6,"Final line expands in approximately half a second")
	check(CREDITS.EXPAND_AT>=CREDITS.CLEAR_AT+CREDITS.CLEAR_DURATION,"Earlier credits fade out before the final line expands")
	roll.seek(CREDITS.OUT_AT-.01)
	var final_size=roll.final_font_size()
	check(CREDITS.REGULAR.get_string_size(CREDITS.FINAL_TEXT,HORIZONTAL_ALIGNMENT_LEFT,-1,final_size).x<=1140,"Enlarged last line keeps every character on screen")
	check(CREDITS.REGULAR.get_string_size(CREDITS.FINAL_TEXT,HORIZONTAL_ALIGNMENT_LEFT,-1,final_size+1).x>1140,"Final line grows to the maximum complete-line size")
	roll.manual_clock=false; roll.seek(20)
	roll.notification(NOTIFICATION_APPLICATION_PAUSED); roll._process(1.0)
	check(is_equal_approx(roll.clock,20.0),"Android background pause cannot consume the credits")
	roll.notification(NOTIFICATION_APPLICATION_RESUMED); roll._process(.1)
	check(roll.clock>20.0,"Credits resume after returning from background")
	roll.manual_clock=true
	for dimensions in [Vector2i(1920,1080),Vector2i(1440,1080),Vector2i(2608,1200)]:
		h.preferences.fullscreen=false; h.preferences.set_resolution(dimensions); h.preferences.apply(root); await settle()
		var id="%dx%d"%[dimensions.x,dimensions.y]
		await capture(id+"-01-logo",3.0)
		await capture(id+"-02-creators",13.0)
		await capture(id+"-03-thanks",22.0)
		await capture(id+"-04-last-centered",CREDITS.CLEAR_AT)
		await capture(id+"-05-last-large",CREDITS.OUT_AT-.15)
		await capture(id+"-06-black",CREDITS.RETURN_AT-.1)
	var finished_count=[0]
	roll.finished.connect(func(): finished_count[0]+=1)
	roll.manual_clock=false; roll.seek(CREDITS.RETURN_AT-.01); roll._process(.03)
	check(h.page=="title" and not h.rain_active,"The roll returns automatically to the real title screen")
	check(finished_count[0]==1,"Menu transition fires once")
	await settle()
	check(h.root.has_node("CreditsTitleFade"),"Title screen enters behind a full-viewport black fade")
	await create_timer(CREDITS.TITLE_FADE+.2).timeout
	check(not h.root.has_node("CreditsTitleFade"),"Fade is removed, leaving the menu clickable")
	check(not h.get_meta("credits_active",false),"Gameplay input is released after the credits")
	var saved=preload("res://scripts/rain_state.gd").new(); saved.path=c.model.path
	check(saved.load_save() and saved.has("story_complete"),"Credits preserve the completed save")
	var report={"status":"passed" if failures==0 else "failed","checks":checks,"failures":failures,"creditsSeconds":CREDITS.RETURN_AT,"titleFadeSeconds":CREDITS.TITLE_FADE,"lastLineFontSize":final_size,"screenSizes":["1920x1080","1440x1080","2608x1200"]}
	var f=FileAccess.open(OUT_DIR+"report.json",FileAccess.WRITE); f.store_string(JSON.stringify(report,"  ")); f.close()
	print("CREDITS_RESULT ",JSON.stringify(report))
	h.audio.shutdown(); h.music.set_process(false); h.music.shutdown(); await create_timer(.15).timeout
	h.queue_free(); h=null; c=null; await settle()
	quit(1 if failures else 0)
