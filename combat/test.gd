extends SceneTree
func _initialize():call_deferred("check")
func check():
    var m=load("res://main.tscn").instantiate()
    root.add_child(m)
    var results=FileAccess.open("res://results.csv",FileAccess.WRITE)
    results.store_line("trial,delay_frames,result,seconds,hp")
    var wins=0
    var unfinished=0
    for trial in 100:
        seed(2187+trial)
        m.reset()
        var frame=0
        while m.state=="play" and frame<7200:
            if frame>=trial:m.attack_id=1
            m._physics_process(1.0/60)
            frame+=1
        if m.state=="WIN":wins+=1
        elif m.state!="FAIL":unfinished+=1
        results.store_line("%d,%d,%s,%.3f,%d"%[trial+1,trial,m.state,frame/60.0,m.hp])
    results.close()
    print("Stationary wins ",wins," of 100, unfinished ",unfinished)
    quit(1 if wins>10 or unfinished>0 else 0)
