extends Node2D
const CITY=preload("res://city.webp")
const TECH=preload("res://tech.png")
var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://config.json"))
var pos=Vector2(cfg.spawn[0],cfg.spawn[1])
var cam=Vector2.ZERO
var stick=Vector2.ZERO
var finger=-1
var size_index=1
var high=false
var right=false
var settings=false
var lang=1 if OS.get_locale_language()=="ko" else 2
var words={}
var face=0
var step=0.0
var run=false
var elapsed=0.0
var font=preload("res://ui.otf")
var wave=0
var time=0.0
var gap=0.0
var interval=0.0
var turn=0
var total=0
var last_angle=0.0
var recovery=0.0
func _ready():
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    var f=FileAccess.open("res://dialog.txt",FileAccess.READ)
    while not f.eof_reached():
        var row=f.get_csv_line()
        if row.size()==3: words[row[0]]=row
    cam=target()
func target():
    return (pos-Vector2(cfg.camera[0],cfg.camera[1])).clamp(Vector2.ZERO,Vector2(512,408))
func can_walk(v):
    var r=cfg.bounds
    if v.x<r[0] or v.y<r[1] or v.x>r[2] or v.y>r[3]:return false
    for w in cfg.walls:
        if v.x>w[0] and v.y>w[1] and v.x<w[2] and v.y<w[3]:return false
    return true
func move(v,dt):
    v=v.limit_length()
    run=v.length()>cfg.dead
    if not run:return
    face=(1 if v.x>0 else 3) if abs(v.x)>abs(v.y) else (0 if v.y>0 else 2)
    var d=v*cfg.speed*dt
    if can_walk(pos+Vector2(d.x,0)):pos.x+=d.x
    if can_walk(pos+Vector2(0,d.y)):pos.y+=d.y
    step+=d.length()/cfg.stride
func _physics_process(dt):
    elapsed+=dt
    var kb=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
    kb+=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
    if state=="play" and not settings:
        time+=dt
        if gap>0:
            gap-=dt
            if gap<=0: spawn_wave()
        elif freeze>0:freeze-=dt
        else:
            var v=kb if kb.length()>0 else stick
            if v.length()>cfg.dead:heading=v.normalized()
            if dash<=0:move(v*(.28 if recovery>0 else 1.0),dt)
            combat(dt)
    cam=cam.lerp(target(),1-exp(-11*dt))
    queue_redraw()
func center():
    return Vector2(552 if right else 88,225 if high else 273)
func release():
    attack_id=-1
    stick=Vector2.ZERO
    finger=-1
func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        release()
        if state=="play":settings=true
func _input(e):
    if e is InputEventKey and e.pressed and not e.echo and not settings:
        if state!="play" and e.keycode==KEY_ENTER:reset()
        elif state=="play":
            if e.keycode==KEY_SHIFT:roll()
            if e.keycode==KEY_E:pulse()
    if e is InputEventScreenTouch:
        if not e.pressed:
            if attack_id==e.index:attack_id=-1
            if finger==e.index:
                stick=Vector2.ZERO
                finger=-1
            return
        var p=e.position
        if p.y<56 and p.x>534:
            release()
            if p.x>585:settings=not settings
            else:lang=3-lang
        elif settings:
            if p.x>196 and p.x<444 and p.y>=82 and p.y<282:
                match int((p.y-82)/50):
                    0:size_index=(size_index+1)%3
                    1:right=not right
                    2:high=not high
                    3:settings=false
        elif state!="play":
            if Rect2(220,219,200,53).has_point(p):reset()
        elif p.distance_to(button_pos(0))<43:
            attack_id=e.index
            strike()
        elif p.distance_to(button_pos(1))<34:roll()
        elif p.distance_to(button_pos(2))<34:pulse()
        elif finger<0 and p.distance_to(center())<80:
            finger=e.index
            stick=((p-center())/(32+size_index*6)).limit_length()
    if e is InputEventScreenDrag and e.index==finger:
        stick=((e.position-center())/(32+size_index*6)).limit_length()
func tag(x,y,w,title):
    draw_rect(Rect2(x,y,w,40),Color("091527ed"))
    draw_string(font,Vector2(x,y+26),title,HORIZONTAL_ALIGNMENT_CENTER,w,15,Color("aefff4"))
func _draw():
    draw_texture(CITY,-cam.round())
    var v=(pos-cam).round()
    draw_set_transform(v,0,Vector2(1,.34))
    draw_circle(Vector2.ZERO,18,Color("020b19a0"))
    draw_set_transform(Vector2.ZERO)
    var frame=int(step)%4 if run else 0
    draw_texture_rect_region(TECH,Rect2(v-Vector2(24,52),Vector2(48,56)),Rect2(frame*24,face*28,24,28))
    for i in 100:
        var pt=Vector2(fposmod(i*127-elapsed*38,640),fposmod(i*83+elapsed*(220+i%51),360))
        draw_line(pt,pt+Vector2(-1,6),Color("b4e7ff35"))
    var zone="ROAD" if pos.x<155 else ("EAST" if pos.x>952 else "BAY")
    if state!="play":tag(12,12,166,words[zone][lang])
    tag(536,12,44,"EN" if lang==1 else "한")
    tag(586,12,44,"☰")
    var radius=46+size_index*9
    draw_circle(center(),radius,Color("05162e8f"))
    draw_arc(center(),radius,0,TAU,60,Color("bbffffac"),2)
    draw_circle(center()+stick*radius*.58,radius*.39,Color("9cefeecf"))
    if not settings:show_fight()
    if settings:
        for i in 4:
            tag(196,82+50*i,248,words[["SIZE","SIDE","HEIGHT","DONE"][i]][lang]+("  "+str(size_index+1) if i==0 else ""))
var drones=[]
var hp=100
var state="INTRO"
var aim=Vector2.DOWN
var heading=Vector2.DOWN
var dash_dir=Vector2.DOWN
var attack_id=-1
var combo=0
var evades=0
var chain=0.0
var lock=0.0
var freeze=0.0
var inv=0.0
var cooldown=0.0
var dash=0.0
var emp=0.0
var slash=0.0
func reset():
    release()
    hp=cfg.hp
    evades=0
    state="play"
    pos=Vector2(cfg.spawn[0],cfg.spawn[1])
    cam=target()
    heading=Vector2.DOWN
    face=0
    chain=0
    lock=0
    freeze=0
    inv=0
    cooldown=0
    dash=0
    emp=0
    slash=0
    wave=0
    total=0
    gap=0
    time=0
    recovery=0
    spawn_wave()
func spawn_wave():
    wave+=1
    interval=.55
    turn=0
    drones=[]
    var count=int(cfg.waves[wave-1])
    for i in count:
        var q=cfg.spawns[(i+wave-1)%3]
        drones.append({"p":Vector2(q[0],q[1]),"v":Vector2.ZERO,"left":0.0,"mode":"orbit","slot":i,"hp":cfg.drone,"flash":0.0})
func clip(v):
    return v.clamp(Vector2(cfg.bounds[0],cfg.bounds[1]),Vector2(cfg.bounds[2],cfg.bounds[3]))
func beep(freq):
    if DisplayServer.get_name()=="headless":return
    var wav=AudioStreamWAV.new()
    wav.mix_rate=16000
    wav.format=AudioStreamWAV.FORMAT_8_BITS
    var bytes=PackedByteArray()
    for i in 1600:
        var remaining=1-i/1600.0
        bytes.append(int(36*remaining*sin(TAU*i*freq*(1+remaining)/32000.0))&255)
    wav.data=bytes
    var speaker=AudioStreamPlayer.new()
    add_child(speaker)
    speaker.stream=wav
    speaker.finished.connect(speaker.queue_free)
    speaker.play()
func strike():
    if lock>0 or dash>0 or gap>0 or freeze>0:return
    combo=(combo+1)%3 if chain>0 else 0
    lock=cfg.delay[combo]
    recovery=.34 if combo==2 else .11
    chain=.68
    slash=.18
    var closest=115.0
    aim=heading
    for e in drones:
        var d=pos.distance_to(e.p)
        if e.hp>0 and d<closest:
            closest=d
            aim=pos.direction_to(e.p)
    beep(450+combo*100)
    for e in drones:
        var v=pos.direction_to(e.p)
        if e.hp>0 and pos.distance_to(e.p)<=cfg.reach and v.dot(aim)>=-.1:
            e.hp-=cfg.combo[combo]
            if e.hp<=0:total+=1
            if e.mode!="rush":e.p=clip(e.p+v*(19 if combo==2 else 3))
            e.flash=.11
            freeze=.075 if combo==2 else .04
            beep(145)
func roll():
    if cooldown>0 or recovery>0 or gap>0:return
    inv=cfg.immune
    cooldown=cfg.cool
    dash_dir=heading
    dash=.16
    beep(300)
func pulse():
    if emp>0 or gap>0:return
    emp=cfg.skill
    beep(950)
    for e in drones:
        if e.p.distance_to(pos)<cfg.radius:
            e.mode="stun"
            e.left=1.85
            e.flash=.15
func combat(dt):
    interval-=dt
    recovery-=dt
    lock-=dt
    slash-=dt
    chain-=dt
    inv-=dt
    cooldown-=dt
    emp-=dt
    if dash>0:
        pos=clip(pos+dash_dir*520*min(dash,dt))
        dash-=dt
    elif attack_id>=0 or Input.is_physical_key_pressed(KEY_SPACE):strike()
    var count=drones.size()
    for e in drones:
        if e.hp<=0:continue
        e.flash-=dt
        e.left-=dt
        match e.mode:
            "orbit":
                var theta=wave*1.7+turn*(.43 if wave<4 else (-.77 if wave<6 else 1.13))+TAU*e.slot/count
                var goal=clip(pos+Vector2.from_angle(theta)*145)
                if goal.distance_to(pos)<110:
                    goal=clip(pos+Vector2.from_angle(theta+PI)*145)
                e.p=e.p.move_toward(goal,155*dt)
            "warn":
                if e.left<=0:
                    e.mode="rush"
                    e.evaded=false
                    e.hit=false
                    e.left=cfg.travel/cfg.rush_speed
            "rush":
                e.p=clip(e.p+e.v*cfg.rush_speed*dt)
                if pos.distance_to(e.p)<32 and not e.evaded and not e.hit:
                    if cooldown>cfg.cool-cfg.immune:
                        evades+=1
                        e.evaded=true
                    elif inv<=0:
                        hp-=cfg.damage
                        inv=.48
                        pos=clip(pos+e.v*12)
                        e.hit=true
                        beep(95)
                if e.left<=0:
                    e.mode="wait"
                    e.left=cfg.recover
            _:
                if e.left<=0:e.mode="orbit"
    if interval<=0:
        for j in count:
            var e=drones[(turn+j)%count]
            if e.hp<=0 or e.mode!="orbit" or pos.distance_to(e.p)>180:continue
            e.mode="warn"
            e.left=cfg.wind[wave-1]
            e.v=e.p.direction_to(pos)
            if e.v==Vector2.ZERO:e.v=Vector2.RIGHT
            turn+=j+1
            interval=cfg.spacing+(.17 if wave<3 else -.16)
            beep(830)
            break
    if hp<=0:state="FAIL"
    elif drones.all(func(e):return e.hp<=0):
        if wave==cfg.waves.size():state="WIN"
        else:gap=cfg.gap
    if state!="play":release()
func button_pos(i):
    var v=[Vector2(565,290),Vector2(466,294),Vector2(466,222)][i]
    return Vector2(640-v.x if right else v.x,v.y-(40 if high else 0))
func show_fight():
    if state!="play":
        tag(84,123,472,words[state][lang]+("   %.1f s"%time if state!="INTRO" else ""))
        tag(122,174,396,words.TIP[lang] if state=="INTRO" else "%s %d    %s %d"%[words.DMG[lang],cfg.hp-hp,words.EVADE[lang],evades])
        tag(222,224,196,words.START[lang] if state=="INTRO" else words.AGAIN[lang])
        return
    var v=pos-cam
    for e in drones:
        if e.hp<=0:continue
        var q=e.p-cam
        if e.mode=="warn":
            draw_line(q,q+e.v*cfg.travel,Color("ff32585a"),34)
            draw_line(q,q+e.v*cfg.travel,Color("ff3457"),3)
        q.y-=22
        draw_rect(Rect2(q-Vector2(23,5),Vector2(46,12)),Color("ff9950"))
        draw_rect(Rect2(q-Vector2(14,12),Vector2(28,23)),Color.WHITE if e.flash>0 else Color("142644"))
        draw_rect(Rect2(q-Vector2(7,3),Vector2(14,6)),Color.CYAN if e.mode=="stun" else Color("ff335a"))
        draw_rect(Rect2(q-Vector2(15,21),Vector2(e.hp,3)),Color.SALMON)
    if slash>0:draw_arc(v-Vector2(0,19),58,aim.angle()-1.3,aim.angle()+1.3,24,Color.GOLD if combo==2 else Color.CYAN,5)
    if inv>0:draw_arc(v-Vector2(0,19),28,0,TAU,40,Color.CYAN,2)
    if emp>cfg.skill-.34:draw_arc(v,cfg.radius,0,TAU,64,Color.CYAN,3)
    tag(12,12,200,"HP %d   %s %d/14"%[hp,words.DOWN[lang],total])
    tag(220,12,200,"WAVE %d / 6     %.1f s"%[wave,time])
    if gap>0:tag(204,117,232,"WAVE %d     %d"%[wave+1,ceil(gap)])
    if recovery>0:draw_arc(v,18,0,TAU*min(1,recovery/.34),20,Color.ORANGE,3)
    for i in 3:
        var q=button_pos(i)
        var wait=[0,cooldown,emp][i]
        draw_circle(q,(38 if i==0 else 29)+(size_index-1)*4,Color("153048ef"))
        draw_string(font,q+Vector2(-28,6),("%.1f"%wait) if wait>0 else words[["HIT","ROLL","EMP"][i]][lang],HORIZONTAL_ALIGNMENT_CENTER,56,14,Color.CYAN)
