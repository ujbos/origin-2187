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
var font=SystemFont.new()
func _ready():
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    font.font_names=["Noto Sans CJK KR","Malgun Gothic","Apple SD Gothic Neo","Noto Sans KR"]
    var f=FileAccess.open("res://strings.csv",FileAccess.READ)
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
    move(Vector2.ZERO if settings else (kb if kb.length()>0 else stick),dt)
    cam=cam.lerp(target(),1-exp(-11*dt))
    queue_redraw()
func center():
    return Vector2(552 if right else 88,225 if high else 273)
func release():
    stick=Vector2.ZERO
    finger=-1
func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT:release()
func _input(e):
    if e is InputEventScreenTouch:
        if not e.pressed:
            if finger==e.index:release()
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
    tag(12,12,166,words[zone][lang])
    tag(536,12,44,"EN" if lang==1 else "한")
    tag(586,12,44,"☰")
    var radius=46+size_index*9
    draw_circle(center(),radius,Color("05162e8f"))
    draw_arc(center(),radius,0,TAU,60,Color("bbffffac"),2)
    draw_circle(center()+stick*radius*.58,radius*.39,Color("9cefeecf"))
    if elapsed<5 and not run:tag(212,300,216,words.GUIDE[lang])
    if settings:
        for i in 4:
            tag(196,82+50*i,248,words[["SIZE","SIDE","HEIGHT","DONE"][i]][lang]+("  "+str(size_index+1) if i==0 else ""))
