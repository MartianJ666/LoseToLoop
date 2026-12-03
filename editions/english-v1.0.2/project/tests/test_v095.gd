extends SceneTree
var h: Control
var c: RefCounted
var failures=0
var checks=0
const StoryLabel=preload("res://scripts/ui/story_label.gd")
const OUT="E:/LoseToLoop/playtest/v0.9.5/"
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
    checks+=1
    print("V095_CHECK ",ok," ",message)
    if not ok: failures+=1; push_error(message)
func settle() -> void:
    for i in range(12): await process_frame
func shot(id: String) -> void:
    await settle()
    if DisplayServer.get_name()=="headless": return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OUT+id+".png")
func text_audit(node: Node, context: String) -> void:
    for child in node.get_children():
        if child is StoryLabel and child.visible and child.is_visible_in_tree() and child.clip_text:
            child.refresh()
            check(child.text_height()<=child.size.y+3,context+" text fits: "+child.text)
        text_audit(child,context)
func run() -> void:
    DirAccess.make_dir_recursive_absolute(OUT)
    h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); await settle()
    h.test_mode=true; h.preferences.path="user://v095_preferences.cfg"; h.preferences.reduced_motion=true
    h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
    h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.fullscreen=false; h.preferences.apply(root)
    c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
    c.model.path="user://v095_campaign.json"
    c.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true,"box":true,"score":true}
    for lesson in ["books","melody","clean","assemble","explore","sync"]: c.model.tutorials[lesson]=99
    c.rewind.reset(c)
    check(not quit_on_go_back,"Android back cannot auto-quit engine")
    c.show("shelf"); await settle()
    c.select_book(0); await settle(); check(c.selected_book==0,"Book selected")
    c.select_book(0); await settle(); check(c.selected_book==-1,"Same book cancels without changing state")
    var old=c.model.books.duplicate()
    c.select_book(0); c.select_book(1); await create_timer(.3).timeout; await settle()
    check(c.selected_book==-1,"Swap clears selection")
    check(c.model.books[0]==old[1] and c.model.books[1]==old[0],"Swap submits once")
    c.select_book(2); c.gesture(Vector2(1000,600),Vector2(1000,600),-1); await settle()
    check(c.selected_book==-1,"Background cancels book selection")
    await shot("01-books")
    c.model.flags.erase("box"); c.model.flags.erase("score"); c.model.knock=[]; c.last_note=-1; c.show("box"); await settle()
    check(h.find_button(h.overlay,"撤掉最后一音").disabled,"Empty sequence disables undo note")
    check(h.find_button(h.overlay,"重新敲一遍").disabled,"Empty sequence disables clear")
    c.face=4; c.tap_face(); await settle()
    check(c.last_note_label.text.contains("La"),"Last-note feedback updates on tap without rebuilding screen")
    c.show("box"); await settle()
    check(c.last_note==4 and c.model.knock.size()==1,"Tap updates actual last note")
    c.face=2; c.show("box"); check(c.last_note==4,"Turning face cannot forge last tap")
    await shot("02-box-state")
    c.rewind.readings.clear()
    for i in range(100):
        c.rewind.read_text("door","提示甲"); c.rewind.read_text("door","提示乙")
    check(c.rewind.readings.size()==2,"Alternating repeated text creates only two review entries")
    c.model.event_log=[]
    for i in range(60): c.model.remember_event("door","提示甲","hint"); c.model.remember_event("door","提示乙","hint")
    check(c.model.event_log.size()==2,"Persistent hint log deduplicates globally")
    c.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true,"box":true,"score":true,"shelf":true,"second":true,"loosened":true,"repaired":true,"joined":true,"door":true,"returned":true,"tag":true,"filed":true}
    c.model.overload.stage="waiting"; c.model.overload.seal_step=4
    c.model.tutorials.door_order=1; c.model.tutorials.door_spacing=1; c.model.tutorials.door_needle=1
    c.model.door.stage="order"; c.show("door"); await settle()
    var door=c.door_screen
    var read_count=c.rewind.readings.size()
    for i in range(20): door.choose(i%6); await settle()
    check(c.rewind.readings.size()==read_count,"Ordering actions never pollute story review")
    check(not door.lesson_open,"Known click/swap controls are nonblocking")
    await shot("03-life-film")
    text_audit(door.ui,"door-order")
    c.model.door.stage="spacing"; door.rebuild(); await settle(); await shot("04-spacing")
    text_audit(door.ui,"door-spacing")
    c.model.door.stage="return"; c.model.door.beat=0; door.rebuild(); await shot("05-box-continuity")
    c.model.door.stage="recognition"; door.rebuild(); await shot("06-memory-projection")
    for i in range(22): c.model.notes["review_test_"+str(i)]="测试线索 %d，已经听过并记录的声音可以随时重新查看。"%i
    c.model.door.stage="order"; c.show("notes"); await settle()
    var sc=null
    for child in h.overlay.get_children():
        if child is ScrollContainer: sc=child
    check(sc!=null and sc.has_method("_input"),"Notebook uses direct-drag scrolling")
    await shot("07-notes")
    var before=sc.scroll_vertical
    var at=sc.get_global_transform_with_canvas()*Vector2(260,300)
    var begin=InputEventScreenTouch.new(); begin.index=0; begin.position=at; begin.pressed=true; root.push_input(begin,true)
    var drag=InputEventScreenDrag.new(); drag.index=0; drag.position=at-Vector2(0,260); drag.relative=Vector2(0,-260); root.push_input(drag,true)
    var end=InputEventScreenTouch.new(); end.index=0; end.position=drag.position; end.pressed=false; root.push_input(end,true)
    await settle(); check(sc.scroll_vertical>before,"Touch drag over notebook text scrolls to later entries")
    c.model.overload.stage="routing"; c.model.tutorials.overload_routing=1; c.show("overload"); await settle()
    var over=c.overload_screen
    var routes=c.model.overload.routes.duplicate()
    over.change_route(0); await settle(); check(c.model.overload.routes==routes,"Previewing a route does not mutate puzzle")
    await shot("08-route-preview")
    over.commit_route(0,1); await settle(); check(c.model.overload.routes[0]==1,"Explicit destination commits route")
    over.undo_route(); await settle(); check(c.model.overload.routes==routes,"Routing undo restores graph")
    c.model.overload.stage="heartbeat"; over.paused=false; over.hint=""; c.model.overload.taps=3; over.rebuild(); await shot("09-orbit-memory")
    c.model.overload.stage="etch"; c.model.overload.pressed_beats=0; over.paused=false; over.lesson_open=false; over.rebuild()
    over.stage_clock=.5; over.try_etch(); check(c.model.overload.pressed_beats==0,"Off-beat input cannot silently auto-complete")
    for i in range(3):
        over.clock=10.0+i*2; over.stage_clock=0.0; over.try_etch()
    check(c.model.overload.stage=="seal" and c.model.overload.pressed_beats==3,"Three deliberate timed taps finish etching")
    c.model.overload.seal_step=1; over.rebuild(); await shot("10-record-title")
    c.show("box"); await create_timer(.6).timeout
    check(h.music.puzzle_score.duck<=.001,"Clue puzzle also silences puzzle BGM")
    c.show("room"); h.music.request_clue(1); await create_timer(.25).timeout
    check(h.music.gain<=.001 and h.music.puzzle_score.duck<=.001,"Standalone sound request ducks both score paths")
    var mute=h.preferences.level_music_volume; c.toggle_bgm(); check(h.preferences.level_music_volume==0,"Independent level BGM mute available")
    c.toggle_bgm(); check(h.preferences.level_music_volume>0,"Level BGM toggle restores music")
    h.preferences.level_music_volume=mute
    h.show_settings(); await settle(); await shot("16-settings")
    h._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await create_timer(1.0).timeout
    await h.await_idle()
    check(h.page!="settings","System back leaves settings without closing game")
    h.rain=c; h.rain_active=true; h.started=true
    c.model.overload.stage="waiting"
    for res in [Vector2i(1600,1200),Vector2i(2608,1200),Vector2i(1920,1080)]:
        h.preferences.set_resolution(res); h.preferences.apply(root); await settle()
        c.model.door.stage="spacing"; c.show("door"); await settle(); text_audit(c.door_screen.ui,"spacing-"+str(res))
        await shot("11-spacing-%dx%d"%[res.x,res.y])
    h.preferences.mobile_override=true; h.preferences.reduced_motion=false
    c.show("room"); await settle()
    h.dispatch(func(): c.show("ledger"))
    check(h.carry.busy and h.carry.texture==null,"Mobile transition uses motion without framebuffer readback")
    h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    check(not h.carry.busy and h.overlay.position.is_equal_approx(Vector2.ZERO),"Backgrounding clears mobile transition and restores layout")
    h.dispatch(func(): c.show("room"))
    check(c.view=="ledger","Suspended app cannot dispatch scene changes")
    h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
    h.dispatch(func(): c.show("room")); await create_timer(.3).timeout
    check(c.view=="room" and not h.carry.busy,"Resuming restores scene navigation")
    h.preferences.reduced_motion=true; h.preferences.mobile_override=false
    c.model.flags.erase("repaired"); c.model.flags.second=true; c.model.flags.loosened=true
    c.model.pieces=[-1,-1,-1,-1,-1,-1]; c.selected_piece=2; c.loupe_expanded=true; c.drag_position=Vector2(470,275)
    c.show("repair"); await shot("13-repair-preview")
    c.model.climax.stage="align"; c.show("climax"); await shot("14-track-reset")
    h.music.shutdown(); c.stop(); h.rain=null; h.free(); h=null; c.host=null; c=null
    await settle()
    print("V095_QA_RESULT checks=",checks," failures=",failures)
    quit(1 if failures else 0)
