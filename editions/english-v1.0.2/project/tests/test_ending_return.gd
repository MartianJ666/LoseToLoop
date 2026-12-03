extends "res://tests/test_ui_hierarchy.gd"
const Credits=preload("res://scripts/ui/ending_credits.gd")
const OUT_DIR="E:/LoseToLoop/playtest/ending-return-098/"
func capture(id: String) -> void:
	await settle(); await create_timer(.3).timeout
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT_DIR+id+".png")
func enter_credits() -> Control:
	c.model.flags.erase("story_complete")
	c.model.door.stage="outside"; c.model.door.beat=5
	c.show("door"); c.door_screen.forward(); await settle()
	return c.door_screen.ui.get_node("StoryFinale/EndingCredits")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	h=load("res://scenes/main.tscn").instantiate(); h.ending_demo_mode=true
	root.add_child(h); current_scene=h; await settle()
	h.overlay.get_child(h.overlay.get_child_count()-1).launch("parcel"); c=h.rain
	h.preferences.path="user://ending-return-qa.cfg"; h.preferences.credits_seen=false
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	var roll=await enter_credits(); roll.manual_clock=true
	check(not roll.can_skip and roll.skip_button==null,"First credits preserve the complete roll")
	check(not roll.request_skip() and h.page=="rain_door","First-visit skip is ignored")
	await create_timer(2).timeout
	check(h.music.region=="credits" and not h.music.suppressed and h.music.gain>0 and h.music.current.player.playing,"Credits have an active main-theme voice and nonzero gain")
	var pref=preload("res://scripts/preferences.gd").new(); pref.path=h.preferences.path; pref.load_settings()
	check(pref.credits_seen,"Credits visit survives restarting the app")
	roll.return_to_title(); await settle(); await create_timer(1.5).timeout
	h.rain_active=true; h.started=true
	c.show("room"); await settle()
	await click(h.find_button(h.overlay,"想一想"),true)
	check(c.view=="notes","Touch on room records opens the notebook")
	c.show("room"); await settle()
	check(h.find_button(h.overlay,"回看离店")==null,"Room has no dominant departure replay button")
	var home=h.find_button(h.overlay,"回到主界面")
	check(home!=null,"Completed room has a direct title exit")
	await click(home,true)
	check(h.page=="title" and not h.get_meta("credits_active",false),"Completed room exit goes straight to title without credits")
	h.rain_active=true; h.started=true; c.show("door"); await settle()
	check(h.page=="title","Completed door records never implicitly restart credits")
	h.rain_active=true; h.started=true; c.show("notes"); await settle()
	check(h.find_button(h.overlay,"回看离店")!=null,"Replay remains an optional records action")
	for dimensions in [Vector2i(1280,720),Vector2i(1440,1080),Vector2i(2608,1200)]:
		h.preferences.fullscreen=false; h.preferences.set_resolution(dimensions); h.preferences.apply(root)
		for lang in ["zh","en"]:
			Localization.set_language(lang); c.show("notes"); await settle()
			check(c.guide_card.position.is_equal_approx(Vector2(854,46)),"Guide top aligns with title: "+lang+str(dimensions))
			check(c.guide_card.position.y+c.guide_card.size.y<=146,"Guide stays in header")
			check(c.guide.text_height()<=c.guide.size.y+1,"Guide text fits: "+lang+str(dimensions))
			await capture("notes-%dx%d-%s"%[dimensions.x,dimensions.y,lang])
	for dimensions in [Vector2i(1280,720),Vector2i(1440,1080),Vector2i(2608,1200)]:
		h.preferences.fullscreen=false; h.preferences.set_resolution(dimensions); h.preferences.apply(root)
		h.show_title(); await settle()
		var caption=h.menu.save_caption
		check(caption!=null and caption.position+caption.size==h.content_bounds.end-Vector2(24,18),"Save status is pinned to viewport bottom-right: "+str(dimensions))
		check(caption.get_theme_font_size("font_size")==14 and caption.get_theme_color("font_color").r<.5,"Save status is small and subdued")
		await capture("title-status-%dx%d"%[dimensions.x,dimensions.y])
	h.rain_active=true; h.started=true; c.show("notes"); await settle()
	Localization.set_language("zh")
	var original=c.model.door.data().duplicate(true)
	c.replay_departure(); await settle()
	check(c.replaying_departure and c.model.door.stage=="outside","Explicit replay starts departure")
	await click(h.find_button(h.overlay,"回到主界面"),true)
	check(h.page=="title" and not c.replaying_departure and c.model.door.data()==original,"Replay can exit immediately without changing completed checkpoint")
	h.rain_active=true; h.started=true; c.show("notes"); c.replay_departure(); await settle()
	c.model.door.beat=5; c.door_screen.forward(); await settle()
	roll=c.door_screen.ui.get_node("StoryFinale/EndingCredits"); roll.manual_clock=true; roll.seek(13)
	check(roll.can_skip and roll.skip_button!=null,"Repeat credits show skip icon")
	await capture("repeat-credits-skip")
	await click(roll.skip_button,true)
	check(h.page=="title" and not h.get_meta("credits_active",false),"Real touch events activate skip and release the screen")
	await create_timer(1.5).timeout
	h.rain_active=true; h.started=true; c.show("notes"); c.replay_departure(); await settle()
	c.model.door.beat=5; c.door_screen.forward(); await settle()
	h.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await settle()
	check(h.page=="title","Android system back skips repeated credits")
	await create_timer(1.5).timeout
	print("ENDING_RETURN_RESULT checks=",checks," failures=",failures)
	h.audio.shutdown(); h.music.set_process(false); h.music.shutdown(); await create_timer(.15).timeout
	h.queue_free(); h=null; c=null; await settle(); quit(1 if failures else 0)

