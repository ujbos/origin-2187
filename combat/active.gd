extends SceneTree
func _initialize():call_deferred("check")
func check():
    var m=load("res://main.tscn").instantiate()
    root.add_child(m)
    var results=FileAccess.open("res://active.csv",FileAccess.WRITE)
    results.store_line("trial,reaction_frames,result,seconds,hp")
    for trial in 30:
        m.reset()
        var frame=0
        var reaction=7+trial
        while m.state=="play" and frame<7200:
            if frame%reaction==0:
                var target=null
                var near=9999
                var danger=false
                for e in m.drones:
                    if e.hp<=0:continue
                    if e.mode=="warn" and e.left<.32:danger=true
                    var d=e.p.distance_to(m.pos)
                    if d<near:
                        near=d
                        target=e
                m.attack_id=-1
                m.stick=Vector2.ZERO
                if target and m.gap<=0:
                    var v=m.pos.direction_to(target.p)
                    if near>45:m.stick=v
                    if near<67:m.attack_id=1
                    if near<100 and m.emp<=0:m.pulse()
                    elif danger and m.cooldown<=0:
                        m.heading=v.orthogonal()
                        m.roll()
            m._physics_process(1.0/60)
            frame+=1
        results.store_line("%d,%d,%s,%.3f,%d"%[trial+1,reaction,m.state,frame/60.0,m.hp])
    results.close()
    quit()
