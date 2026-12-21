extends SceneTree
func _initialize(): call_deferred("check")
func check():
    var m=load("res://main.tscn").instantiate()
    root.add_child(m)
    assert(m.words.BAY.size()==3)
    for i in 8:
        m.pos=Vector2(600,400)
        var v=Vector2.RIGHT.rotated(i*PI/4)
        for j in 60:m.move(v,1.0/60)
        assert(m.pos.distance_to(Vector2(600,400)+v*156)<.02)
    m.pos=Vector2(360,236)
    for i in 60:m.move(Vector2.UP,1.0/60)
    assert(m.pos.y>=229 and m.pos.y<232)
    var event=InputEventScreenTouch.new()
    event.position=m.center()+Vector2(40,0)
    event.pressed=true
    m._input(event)
    assert(m.stick.x==1)
    event.pressed=false
    m._input(event)
    assert(m.stick==Vector2.ZERO)
    print("PASS 8 directions, speed, wall, touch and release, locales")
    quit()
