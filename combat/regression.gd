extends SceneTree
var failures=0
func _initialize():call_deferred("check")
func expect(ok,label):
    if not ok:
        failures+=1
        printerr("FAIL ",label)
    else:print("PASS ",label)
func touch(m,i,pos,pressed=true):
    var e=InputEventScreenTouch.new()
    e.index=i
    e.position=pos
    e.pressed=pressed
    m._input(e)
func check():
    var m=load("res://main.tscn").instantiate()
    root.add_child(m)
    m.reset()
    touch(m,1,m.center()+Vector2(25,0))
    touch(m,2,m.button_pos(0))
    expect(m.finger==1 and m.attack_id==2 and m.stick.x>0,"dual touch")
    touch(m,2,m.button_pos(0),false)
    expect(m.attack_id==-1 and m.finger==1,"independent release")
    touch(m,1,m.center(),false)
    expect(m.stick==Vector2.ZERO and m.finger==-1,"move release")
    m.reset()
    m.lock=.10
    m.request_attack()
    expect(m.attack_buffer>0,"attack queued")
    for i in 9:m._physics_process(1.0/60)
    expect(m.slash>0 and m.attack_buffer==0,"attack buffer fired")
    m.reset()
    m.cooldown=.10
    m.request_roll()
    for i in 9:m._physics_process(1.0/60)
    expect(m.dash>0 and m.roll_buffer==0,"dodge buffer fired")
    m.reset()
    m.gap=1.2
    m.recovery=.1
    m.stick=Vector2(.2,0)
    var p=m.pos
    m._physics_process(1.0/60)
    expect(m.pos.x>p.x,"deadzone before slowdown and gap movement")
    m.reset()
    expect(not m.equip("coil","weapon"),"cannot equip unowned")
    m.drones[0].p=m.pos+Vector2(25,0)
    m.drones[0].hp=1
    m.strike()
    m.collect_drops()
    expect(m.inventory==["coil"],"real kill drop pickup")
    expect(m.equip("coil","weapon") and m.weapon_multiplier()>1,"weapon effect")
    expect(m.equip("coil","lumi") and m.equipped.weapon=="" and m.pulse_radius()>m.cfg.radius,"move part slot")
    expect(m.equip("coil","lumi") and m.pulse_radius()==m.cfg.radius,"unequip")
    m.reset()
    expect(m.inventory.is_empty() and m.equipped.lumi=="","retry clean")
    m.total=2
    m.drones[0].p=m.pos+Vector2(20,0)
    m.drones[0].hp=1
    m.strike()
    m.collect_drops()
    touch(m,3,Vector2(470,30))
    touch(m,4,Vector2(425,120))
    expect(m.gear and m.equipped.lumi=="lens" and m.pulse_radius()>160,"lens via touch")
    touch(m,4,Vector2(175,120))
    expect(m.equipped.lumi=="" and m.equipped.weapon=="lens","touch transfer")
    touch(m,4,Vector2(320,310))
    expect(not m.gear,"gear resume")
    var file=FileAccess.open("user://regression.csv",FileAccess.WRITE)
    file.store_line("mode,trial,result,seconds,hp")
    for mode in ["hold_move","walk_only","no_dodge_pulse"]:
        for trial in 30:
            m.reset()
            var frame=0
            while m.state=="play" and frame<7200:
                if frame<trial:
                    m._physics_process(1.0/60)
                    frame+=1
                    continue
                if mode=="walk_only":
                    var theta=float(frame)*.023+trial*.21
                    var goal=Vector2(608,380)+Vector2(cos(theta)*180,sin(theta)*110)
                    m.stick=m.pos.direction_to(goal)
                else:
                    var target=null
                    var near=9999.0
                    for e in m.drones:
                        if e.hp>0 and m.pos.distance_to(e.p)<near:
                            target=e
                            near=m.pos.distance_to(e.p)
                    m.stick=m.pos.direction_to(target.p) if target and near>47 else Vector2.ZERO
                    m.attack_id=2 if mode=="hold_move" or near<67 else -1
                m._physics_process(1.0/60)
                frame+=1
            file.store_line("%s,%d,%s,%.3f,%d"%[mode,trial,m.state,frame/60.0,m.hp])
    file.close()
    print("regression data: ",ProjectSettings.globalize_path("user://regression.csv"))
    quit(1 if failures else 0)
