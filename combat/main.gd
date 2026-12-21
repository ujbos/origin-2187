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
var attack_buffer=0.0
var roll_buffer=0.0
var drops=[]
var inventory=[]
var equipped={"weapon":"","lumi":""}
var gear=false
var loot_notice=0.0
var total_goal=0
var velocity=Vector2.ZERO
func _ready():
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    var f=FileAccess.open("res://strings.csv",FileAccess.READ)
    while not f.eof_reached():
        var row=f.get_csv_line()
        if row.size()==3: words[row[0]]=row
    for n in cfg.waves:total_goal+=int(n)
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
    var d=v*cfg.speed*dt*(.28 if recovery>0 else 1.0)
    if can_walk(pos+Vector2(d.x,0)):pos.x+=d.x
    if can_walk(pos+Vector2(0,d.y)):pos.y+=d.y
    step+=d.length()/cfg.stride
func _physics_process(dt):
    elapsed+=dt
    var kb=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
    kb+=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
    if state=="play" and not settings and not gear:
        time+=dt
        var v=kb if kb.length()>0 else stick
        if v.length()>cfg.dead:heading=v.normalized()
        var old_pos=pos
        loot_notice=maxf(0,loot_notice-dt)
        if gap>0:
            move(v,dt)
            gap-=dt
            tick_effects(dt)
            if gap<=0: spawn_wave()
        elif freeze>0:freeze-=dt
        else:
            if dash<=0:move(v,dt)
            combat(dt)
        velocity=(pos-old_pos)/dt
        collect_drops()
        attack_buffer=maxf(0,attack_buffer-dt)
        roll_buffer=maxf(0,roll_buffer-dt)
    cam=cam.lerp(target(),1-exp(-11*dt))
    queue_redraw()
func center():
    return Vector2(552 if right else 88,225 if high else 273)
func release():
    attack_id=-1
    attack_buffer=0
    roll_buffer=0
    stick=Vector2.ZERO
    finger=-1
func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        release()
        if state=="play" and not gear:settings=true
func _input(e):
    if e is InputEventKey and e.pressed and not e.echo and not settings:
        if state!="play" and e.keycode==KEY_ENTER:reset()
        elif state=="play":
            if e.keycode==KEY_TAB:
                gear=not gear
                release()
                return
            if gear:return
            if e.keycode==KEY_SHIFT:request_roll()
            if e.keycode==KEY_SPACE:request_attack()
            if e.keycode==KEY_E:pulse()
    if e is InputEventScreenTouch:
        if not e.pressed:
            if attack_id==e.index:attack_id=-1
            if finger==e.index:
                stick=Vector2.ZERO
                finger=-1
            return
        var p=e.position
        if gear:
            if p.y>280:gear=false;settings=false;release()
            elif p.y>=96 and p.y<250:
                var idx=int((p.y-96)/75)
                if idx<inventory.size() and p.x>85 and p.x<555:equip(inventory[idx],"weapon" if p.x<320 else "lumi")
            return
        if state=="play" and not settings and Rect2(432,12,94,40).has_point(p):
            gear=true;release();return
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
        elif p.distance_to(button_pos(0))<button_radius(0)+4:
            attack_id=e.index
            request_attack()
        elif p.distance_to(button_pos(1))<button_radius(1)+4:request_roll()
        elif p.distance_to(button_pos(2))<button_radius(2)+4:pulse()
        elif finger<0 and p.distance_to(center())<80:
            finger=e.index
            stick=((p-center())/(32+size_index*6)).limit_length()
    if e is InputEventScreenDrag and e.index==finger:
        stick=((e.position-center())/(32+size_index*6)).limit_length()
func tag(x,y,w,title):
    draw_rect(Rect2(x,y,w,40),Color("0b1729ed"))
    draw_rect(Rect2(x,y,w,40),Color("406779"),false,1)
    draw_line(Vector2(x+2,y+1),Vector2(x+minf(26,w),y+1),Color("67f6df"),2)
    draw_string(font,Vector2(x,y+26),title,HORIZONTAL_ALIGNMENT_CENTER,w,15,Color("aefff4"))
func _draw():
    draw_texture(CITY,-cam.round())
    draw_rect(Rect2(0,0,640,360),Color("071b331c"))
    for i in 12:
        draw_rect(Rect2(i*3,i*3,640-i*6,360-i*6),Color(0.01,0.03,0.07,.025),false,3)
    var v=(pos-cam).round()
    draw_set_transform(v,0,Vector2(1,.34))
    draw_circle(Vector2.ZERO,18,Color("020b19a0"))
    draw_set_transform(Vector2.ZERO)
    var frame=int(step)%4 if run else 0
    if slash>0:frame=1 if combo!=1 else 3
    var lean=aim*8*sin(slash/.18*PI) if slash>0 else Vector2.ZERO
    draw_texture_rect_region(TECH,Rect2(v-Vector2(24,52)+lean,Vector2(48,56)),Rect2(frame*24,face*28,24,28))
    if dash>0:
        for i in range(1,5):
            draw_line(v-Vector2(0,i*8),v-Vector2(0,i*8)-dash_dir*(30+i*4),Color("78ebffaa"),2,true)
    if slash>0:
        var arm=v-Vector2(0,25)+lean
        var dir=aim.rotated((slash/.18-.5)*2.5)
        draw_line(arm,arm+dir*39,Color("151f32"),9,true)
        draw_line(arm+dir*15,arm+dir*48,Color("9df9ff"),5,true)
        draw_circle(arm+dir*48,4,Color.WHITE)
    if state=="play":
        var lumi=v+Vector2(-25,-38+sin(elapsed*4)*4)
        draw_circle(lumi,10,Color("154453"))
        draw_circle(lumi,6,Color("77f5ec"))
        draw_circle(lumi,2,Color.WHITE)
    for i in 100:
        var pt=Vector2(fposmod(i*127-elapsed*38,640),fposmod(i*83+elapsed*(220+i%51),360))
        draw_line(pt,pt+Vector2(-1,6),Color("b4e7ff35"))
    var zone="ROAD" if pos.x<155 else ("EAST" if pos.x>952 else "BAY")
    if state!="play":tag(12,12,166,words[zone][lang])
    tag(536,12,44,"EN" if lang==1 else "한")
    tag(586,12,44,"☰")
    if state!="play" and not settings:
        draw_rect(Rect2(78,62,484,215),Color("061222ee"))
        draw_string(font,Vector2(90,103),"O R I G I N    /    2 1 8 7",HORIZONTAL_ALIGNMENT_CENTER,460,23,Color("ffb669"))
        if state=="INTRO":tag(95,283,450,words.MOTHER[lang])
        elif state=="WIN" and equipped.lumi!="":tag(95,283,450,words.SCAN[lang])
        show_fight()
        return
    var radius=46+size_index*9
    draw_circle(center(),radius,Color("05162e8f"))
    draw_arc(center(),radius,0,TAU,60,Color("bbffffac"),2)
    draw_circle(center()+stick*radius*.58,radius*.39,Color("9cefeecf"))
    if not settings:show_fight()
    if gear:draw_gear()
    if settings and not gear:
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
    settings=false
    gear=false
    inventory=[]
    drops=[]
    equipped={"weapon":"","lumi":""}
    loot_notice=0
    velocity=Vector2.ZERO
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
        var q=cfg.spawns[(i+wave-1)%cfg.spawns.size()]
        drones.append({"p":Vector2(q[0],q[1]),"v":Vector2.ZERO,"left":0.0,"mode":"orbit","slot":i,"hp":cfg.drone,"flash":0.0})
func clip(v):
    return v.clamp(Vector2(cfg.bounds[0],cfg.bounds[1]),Vector2(cfg.bounds[2],cfg.bounds[3]))
func rush_endpoint(p,d):
    var length=float(cfg.travel)
    var b=cfg.bounds
    if abs(d.x)>.0001:length=minf(length,(float(b[2] if d.x>0 else b[0])-p.x)/d.x)
    if abs(d.y)>.0001:length=minf(length,(float(b[3] if d.y>0 else b[1])-p.y)/d.y)
    return p+d*maxf(0,length)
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
func request_attack():
    attack_buffer=cfg.buffer
    if strike():attack_buffer=0
func request_roll():
    roll_buffer=cfg.buffer
    if roll():roll_buffer=0
func weapon_multiplier():
    return float(cfg.parts[equipped.weapon].weapon) if equipped.weapon!="" else 1.0
func pulse_radius():
    return cfg.radius*(float(cfg.parts[equipped.lumi].lumi) if equipped.lumi!="" else 1.0)
func equip(id,slot):
    if not inventory.has(id) or not equipped.has(slot):return false
    if equipped[slot]==id:equipped[slot]="";return true
    for k in equipped:
        if equipped[k]==id:equipped[k]=""
    equipped[slot]=id
    return true
func drop_part(e):
    var id="coil" if total==1 else ("lens" if total==3 else "")
    if id!="":drops.append({"id":id,"p":e.p})
func collect_drops():
    for i in range(drops.size()-1,-1,-1):
        if pos.distance_to(drops[i].p)<54:
            if not inventory.has(drops[i].id):inventory.append(drops[i].id)
            drops.remove_at(i)
            loot_notice=3.5
            beep(1150)
func strike():
    if lock>0 or dash>0 or gap>0 or freeze>0:return false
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
    face=(1 if aim.x>0 else 3) if abs(aim.x)>abs(aim.y) else (0 if aim.y>0 else 2)
    beep(450+combo*100)
    for e in drones:
        var v=pos.direction_to(e.p)
        if e.hp>0 and pos.distance_to(e.p)<=cfg.reach and v.dot(aim)>=-.1:
            e.hp-=int(round(cfg.combo[combo]*weapon_multiplier()))
            if e.hp<=0:
                total+=1
                drop_part(e)
            if e.mode!="rush":e.p=clip(e.p+v*(19 if combo==2 else 3))
            e.flash=.11
            freeze=.075 if combo==2 else .04
            beep(145)
    return true
func roll():
    if cooldown>0 or recovery>0 or gap>0 or freeze>0 or dash>0:return false
    inv=cfg.immune
    cooldown=cfg.cool
    dash_dir=heading
    dash=.16
    beep(300)
    return true
func pulse():
    if emp>0 or gap>0:return
    emp=cfg.skill
    beep(950)
    for e in drones:
        if e.hp>0 and e.p.distance_to(pos)<pulse_radius():
            e.mode="stun"
            e.left=1.85
            e.flash=.15
func tick_effects(dt):
    recovery-=dt
    lock-=dt
    slash-=dt
    chain-=dt
    inv-=dt
    cooldown-=dt
    emp-=dt
func combat(dt):
    interval-=dt
    tick_effects(dt)
    if roll_buffer>0 and roll():roll_buffer=0
    if dash>0:
        pos=clip(pos+dash_dir*520*min(dash,dt))
        dash-=dt
    elif attack_buffer>0 or attack_id>=0 or Input.is_physical_key_pressed(KEY_SPACE):
        if strike():attack_buffer=0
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
                var next=e.p+e.v*cfg.rush_speed*minf(dt,maxf(0,e.left+dt))
                e.p=clip(next)
                if not e.p.is_equal_approx(next):e.left=0
                if pos.distance_to(e.p)<cfg.hit_radius and not e.evaded and not e.hit:
                    if cooldown>cfg.cool-cfg.immune:
                        evades+=1
                        e.evaded=true
                    elif inv<=0:
                        hp=maxi(0,hp-cfg.damage)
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
            var lead=velocity.limit_length(cfg.speed)*(.16 if wave>=4 else .05)
            e.v=e.p.direction_to(clip(pos+lead))
            if e.v==Vector2.ZERO:e.v=Vector2.RIGHT
            turn+=j+1
            interval=cfg.spacing+(.17 if wave<3 else -.16)
            beep(830)
            break
    if hp<=0:state="FAIL"
    elif drones.all(func(e):return e.hp<=0):
        if wave==cfg.waves.size():state="WIN"
        else:
            gap=cfg.gap
            dash=0
            slash=0
            freeze=0
            recovery=0
            chain=0
            lock=0
            attack_buffer=0
            roll_buffer=0
    if state!="play":release()
func button_radius(i):return (38 if i==0 else 29)+(size_index-1)*4
func button_pos(i):
    var v=[Vector2(565,290),Vector2(466,294),Vector2(466,222)][i]
    return Vector2(640-v.x if right else v.x,v.y-(40 if high else 0))
func show_fight():
    if state!="play":
        tag(84,123,472,(words.INTRO[lang]%[total_goal,cfg.waves.size()] if state=="INTRO" else words[state][lang]+"   %.1f s"%time))
        tag(122,174,396,words.TIP[lang] if state=="INTRO" else "%s %d    %s %d"%[words.DMG[lang],cfg.hp-hp,words.EVADE[lang],evades])
        tag(222,224,196,words.START[lang] if state=="INTRO" else words.AGAIN[lang])
        return
    var v=pos-cam
    for e in drones:
        if e.hp<=0:continue
        var q=e.p-cam
        if e.mode=="warn":
            var end=rush_endpoint(e.p,e.v)-cam
            draw_line(q,end,Color("ff32585a"),cfg.hit_radius*2)
            draw_circle(q,cfg.hit_radius,Color("ff32585a"),true)
            draw_circle(end,cfg.hit_radius,Color("ff32585a"),true)
            draw_line(q,end,Color("ff3457"),3)
        q.y-=22
        draw_circle(q+Vector2(0,22),17,Color("06101a88"))
        for side in [-1,1]:
            var wing=q+Vector2(19*side,0)
            draw_circle(wing,11,Color("132839"))
            draw_arc(wing,9,0,TAU,20,Color("8bb8c9"),2,true)
            draw_line(wing-Vector2(6,0).rotated(elapsed*20),wing+Vector2(6,0).rotated(elapsed*20),Color("d2e7f0"),2,true)
        draw_colored_polygon(PackedVector2Array([q+Vector2(-13,-10),q+Vector2(13,-10),q+Vector2(18,0),q+Vector2(10,13),q+Vector2(-10,13),q+Vector2(-18,0)]),Color.WHITE if e.flash>0 else Color("50677c"))
        draw_rect(Rect2(q-Vector2(9,4),Vector2(18,8)),Color("07111f"))
        draw_circle(q,4+sin(elapsed*8)*1.2,Color.CYAN if e.mode=="stun" else Color("ff335a"))
        draw_line(q+Vector2(-10,-7),q+Vector2(10,-7),Color("cadce4"),2,true)
        draw_rect(Rect2(q-Vector2(15,21),Vector2(e.hp,3)),Color.SALMON)
    if slash>0:
        var origin=v-Vector2(0,19)
        var a=aim.angle()-1.4+(1-slash/.18)*1.1
        draw_arc(origin,58,a,a+1.8,32,Color("78eaff42"),11,true)
        draw_arc(origin,59,a,a+1.8,32,Color.GOLD if combo==2 else Color("afffff"),3,true)
        for i in 6:
            var spark=origin+Vector2.from_angle(a+i*.32)*58
            draw_line(spark,spark+Vector2.from_angle(a+i*.32)*((1-slash/.18)*17+4),Color("ffe2a0"),2,true)
    if inv>0:draw_arc(v-Vector2(0,19),28,0,TAU,40,Color.CYAN,2)
    if emp>cfg.skill-.34:draw_arc(v,pulse_radius(),0,TAU,64,Color.CYAN,3)
    for d in drops:
        var q=d.p-cam
        draw_circle(q,15,Color("54edbf45"))
        draw_arc(q,13,0,TAU,20,Color("6afad0"),2,true)
        draw_colored_polygon(PackedVector2Array([q+Vector2(0,-9),q+Vector2(8,0),q+Vector2(0,9),q+Vector2(-8,0)]),Color("afffe5"))
    tag(12,12,196,"HP %d   %s %d/%d"%[hp,words.DOWN[lang],total,total_goal])
    draw_rect(Rect2(22,45,176*clampf(float(hp)/cfg.hp,0,1),3),Color("5be6ac"))
    tag(214,12,208,"WAVE %d / %d   %.1f s"%[wave,cfg.waves.size(),time])
    tag(432,12,94,"%s %d"%[words.GEAR[lang],inventory.size()])
    if loot_notice>0:tag(205,65,230,words.LOOT[lang])
    if gap>0:tag(204,117,232,"WAVE %d     %d"%[wave+1,ceil(gap)])
    if recovery>0:draw_arc(v,18,0,TAU*min(1,recovery/.34),20,Color.ORANGE,3)
    for i in 3:
        var q=button_pos(i)
        var wait=[0,cooldown,emp][i]
        draw_circle(q,button_radius(i)+3,Color("081321b5"))
        draw_circle(q,button_radius(i),Color("153048ef"))
        draw_arc(q,button_radius(i),0,TAU,50,Color("a9def2") if wait<=0 else Color("577582"),2,true)
        if wait>0:
            draw_arc(q,button_radius(i)-5,-PI/2,-PI/2+TAU*(1-clampf(wait/(cfg.cool if i==1 else cfg.skill),0,1)),36,Color("65efd5"),3,true)
        draw_string(font,q+Vector2(-28,6),("%.1f"%wait) if wait>0 else words[["HIT","ROLL","EMP"][i]][lang],HORIZONTAL_ALIGNMENT_CENTER,56,14,Color.CYAN)

func draw_gear():
    draw_rect(Rect2(0,0,640,360),Color("07111ef5"))
    tag(100,20,440,words.GEAR[lang]+" / "+words.SELECT[lang])
    tag(90,65,210,words.WEAPON[lang])
    tag(340,65,210,"LUMI")
    for i in inventory.size():
        var id=inventory[i]
        var name=words[id.to_upper()][lang]
        for slot in ["weapon","lumi"]:
            var x=90 if slot=="weapon" else 340
            tag(x,107+i*75,210,name+(" ✓" if equipped[slot]==id else ""))
            var bonus=cfg.parts[id][slot]
            draw_string(font,Vector2(x,165+i*75),("DMG" if slot=="weapon" else "EMP") +" +%d%%"%roundi((bonus-1)*100),HORIZONTAL_ALIGNMENT_CENTER,210,14,Color("adc9e1"))
    if inventory.is_empty():tag(126,144,388,words.EMPTY[lang])
    tag(200,292,240,words.DONE[lang])
