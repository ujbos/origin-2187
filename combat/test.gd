extends SceneTree
func _initialize(): call_deferred("check")
func check():
    var m=load("res://main.tscn").instantiate()
    root.add_child(m)
    assert(m.words.BAY.size()==3)
    for i in 8:
        m.pos=Vector2(600,380)
        var v=Vector2.RIGHT.rotated(i*PI/4)
        for j in 50:m.move(v,1.0/60)
        assert(m.pos.distance_to(Vector2(600,380)+v*130)<.02)
    m.pos=Vector2(390,245)
    for i in 60:m.move(Vector2.UP,1.0/60)
    assert(m.pos.y>=236 and m.pos.y<239)
    m.reset()
    var event=InputEventScreenTouch.new()
    event.position=m.center()+Vector2(40,0)
    event.pressed=true
    m._input(event)
    assert(m.stick.x==1)
    event.pressed=false
    m._input(event)
    assert(m.stick==Vector2.ZERO)
    var drone=m.drones[0]
    drone.p=m.pos+Vector2(25,0)
    for h in [20,10,-6]:
        m.lock=0
        m.strike()
        assert(drone.hp==h)
    m.reset()
    drone=m.drones[0]
    drone.p=m.pos+Vector2(24,0)
    drone.mode="hunt"
    m.combat(.01)
    assert(drone.mode=="warn" and drone.left==.68)
    m.combat(.69)
    assert(drone.mode=="rush")
    m.roll()
    m.combat(.01)
    assert(m.hp==100 and m.evades==1)
    m.pulse()
    assert(drone.mode=="stun")
    m.reset()
    for i in 3600:
        if m.state!="play":break
        m.combat(.016)
    assert(m.state=="FAIL")
    m.reset()
    assert(m.hp==100 and m.drones.size()==3)
    print("PASS movement, touch, combo, warning, dodge, stun, defeat and reset")
    quit()
