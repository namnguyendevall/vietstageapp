extends SceneTree
func _init():
    var scenes = ['login.tscn']
    for scene_name in scenes:
        var path = "res://scenes/" + scene_name
        var packed = load(path)
        if not packed:
            print("Failed to load", path)
            continue
        var node = packed.instantiate()
        var root = get_root()
        root.add_child(node)
        
        # Wait for 2 frames
        await root.get_tree().process_frame
        await root.get_tree().process_frame
        
        var img = get_root().get_viewport().get_texture().get_image()
        img.save_png("res://images/" + scene_name.replace(".tscn", "_shot.png"))
        
        node.queue_free()
        print("Captured " + scene_name)
    
    quit()
