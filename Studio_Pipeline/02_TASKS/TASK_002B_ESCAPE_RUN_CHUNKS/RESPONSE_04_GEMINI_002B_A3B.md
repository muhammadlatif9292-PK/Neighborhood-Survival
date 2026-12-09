# Gemini Response (RESPONSE_04_GEMINI_002B_A3B)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 9

## Game/chunks/chunk_05.tscn
Heading: `Game/chunks/chunk_05.tscn`
```Code snippet
[gd_scene load_steps=15 format=3]

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_floor"]
albedo_color = Color(0.32, 0.34, 0.37, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_wall"]
albedo_color = Color(0.45, 0.48, 0.52, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_vault"]
albedo_color = Color(0.78, 0.56, 0.22, 1)
roughness = 0.8

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_slide"]
albedo_color = Color(0.28, 0.66, 0.48, 1)
roughness = 0.8

[sub_resource type="BoxShape3D" id="BoxShape3D_floor"]
size = Vector3(16, 1, 56)

[sub_resource type="BoxMesh" id="BoxMesh_floor"]
size = Vector3(16, 1, 56)

[sub_resource type="BoxShape3D" id="BoxShape3D_wall"]
size = Vector3(1, 3.5, 56)

[sub_resource type="BoxMesh" id="BoxMesh_wall"]
size = Vector3(1, 3.5, 56)

[sub_resource type="BoxShape3D" id="BoxShape3D_h01"]
size = Vector3(4, 0.85, 0.5)

[sub_resource type="BoxMesh" id="BoxMesh_h01"]
size = Vector3(4, 0.85, 0.5)

[sub_resource type="BoxShape3D" id="BoxShape3D_lintel"]
size = Vector3(5, 1.2, 0.6)

[sub_resource type="BoxMesh" id="BoxMesh_lintel"]
size = Vector3(5, 1.2, 0.6)

[sub_resource type="BoxShape3D" id="BoxShape3D_post"]
size = Vector3(0.6, 2.4, 0.6)

[sub_resource type="BoxMesh" id="BoxMesh_post"]
size = Vector3(0.6, 2.4, 0.6)

[node name="Chunk05" type="Node3D"]

[node name="EntrySocket" type="Marker3D" parent="."]

[node name="ExitSocket" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -56)

[node name="Geometry" type="StaticBody3D" parent="."]

[node name="FloorCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -28)
shape = SubResource("BoxShape3D_floor")

[node name="FloorMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -28)
material_override = SubResource("StandardMaterial3D_floor")
mesh = SubResource("BoxMesh_floor")

[node name="WallLeftCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -28)
shape = SubResource("BoxShape3D_wall")

[node name="WallLeftMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -28)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="WallRightCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -28)
shape = SubResource("BoxShape3D_wall")

[node name="WallRightMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -28)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="Hazards" type="Node3D" parent="."]

[node name="Hazard_h01" type="StaticBody3D" parent="Hazards"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.425, -16)

[node name="CollisionShape3D" type="CollisionShape3D" parent="Hazards/Hazard_h01"]
shape = SubResource("BoxShape3D_h01")

[node name="PropVisual" type="Node3D" parent="Hazards/Hazard_h01"]

[node name="MeshInstance3D" type="MeshInstance3D" parent="Hazards/Hazard_h01/PropVisual"]
material_override = SubResource("StandardMaterial3D_vault")
mesh = SubResource("BoxMesh_h01")

[node name="Hazard_h02" type="StaticBody3D" parent="Hazards"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -40)

[node name="LintelCol" type="CollisionShape3D" parent="Hazards/Hazard_h02"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.75, 0)
shape = SubResource("BoxShape3D_lintel")

[node name="PostLeftCol" type="CollisionShape3D" parent="Hazards/Hazard_h02"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -2.8, 1.2, 0)
shape = SubResource("BoxShape3D_post")

[node name="PostRightCol" type="CollisionShape3D" parent="Hazards/Hazard_h02"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 2.8, 1.2, 0)
shape = SubResource("BoxShape3D_post")

[node name="PropVisual" type="Node3D" parent="Hazards/Hazard_h02"]

[node name="LintelMesh" type="MeshInstance3D" parent="Hazards/Hazard_h02/PropVisual"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.75, 0)
material_override = SubResource("StandardMaterial3D_slide")
mesh = SubResource("BoxMesh_lintel")

[node name="PostLeftMesh" type="MeshInstance3D" parent="Hazards/Hazard_h02/PropVisual"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -2.8, 1.2, 0)
material_override = SubResource("StandardMaterial3D_slide")
mesh = SubResource("BoxMesh_post")

[node name="PostRightMesh" type="MeshInstance3D" parent="Hazards/Hazard_h02/PropVisual"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 2.8, 1.2, 0)
material_override = SubResource("StandardMaterial3D_slide")
mesh = SubResource("BoxMesh_post")
```

## Game/chunks/defs/chunk_05.tres
Heading: `Game/chunks/defs/chunk_05.tres`
```Code snippet
[gd_resource type="Resource" script_class="ChunkDefinition" load_steps=5 format=3]

[ext_resource type="Script" path="res://resources/chunk_definition.gd" id="1_def"]
[ext_resource type="Script" path="res://resources/chunk_socket.gd" id="2_sock"]

[sub_resource type="Resource" id="ChunkSocket_entry"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
road_half_width = 7.0
floor_y = 0.0

[sub_resource type="Resource" id="ChunkSocket_exit"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -56)
road_half_width = 7.0
floor_y = 0.0

[resource]
script = ExtResource("1_def")
chunk_id = &"chunk_05"
scene_path = "res://chunks/chunk_05.tscn"
length_m = 56.0
entry_socket = SubResource("ChunkSocket_entry")
exit_socket = SubResource("ChunkSocket_exit")
road_half_width = 7.0
entry_profile = &"open"
exit_profile = &"open"
difficulty_rating = 0.5
available_actions = PackedStringArray("VAULT", "SLIDE")
hazard_metadata = Array[Dictionary]([{
"id": "h01",
"kind": "vault",
"lane_x": 0.0,
"recovery_m": 8.0,
"required_action": "VAULT",
"telegraph_m": 15.0,
"width_m": 4.0,
"z_m": 16.0
}, {
"id": "h02",
"kind": "slide",
"lane_x": 0.0,
"recovery_m": 8.0,
"required_action": "SLIDE",
"telegraph_m": 15.0,
"width_m": 5.0,
"z_m": 40.0
}])
biome_id = &"greybox"
```

## Game/chunks/chunk_06.tscn
Heading: `Game/chunks/chunk_06.tscn`
```Code snippet
[gd_scene load_steps=10 format=3]

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_floor"]
albedo_color = Color(0.32, 0.34, 0.37, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_wall"]
albedo_color = Color(0.45, 0.48, 0.52, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_hazard"]
albedo_color = Color(0.74, 0.33, 0.3, 1)
roughness = 0.8

[sub_resource type="BoxShape3D" id="BoxShape3D_floor"]
size = Vector3(16, 1, 56)

[sub_resource type="BoxMesh" id="BoxMesh_floor"]
size = Vector3(16, 1, 56)

[sub_resource type="BoxShape3D" id="BoxShape3D_wall"]
size = Vector3(1, 3.5, 56)

[sub_resource type="BoxMesh" id="BoxMesh_wall"]
size = Vector3(1, 3.5, 56)

[sub_resource type="BoxShape3D" id="BoxShape3D_blocker"]
size = Vector3(3, 2, 0.8)

[sub_resource type="BoxMesh" id="BoxMesh_blocker"]
size = Vector3(3, 2, 0.8)

[node name="Chunk06" type="Node3D"]

[node name="EntrySocket" type="Marker3D" parent="."]

[node name="ExitSocket" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -56)

[node name="Geometry" type="StaticBody3D" parent="."]

[node name="FloorCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -28)
shape = SubResource("BoxShape3D_floor")

[node name="FloorMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -28)
material_override = SubResource("StandardMaterial3D_floor")
mesh = SubResource("BoxMesh_floor")

[node name="WallLeftCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -28)
shape = SubResource("BoxShape3D_wall")

[node name="WallLeftMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -28)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="WallRightCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -28)
shape = SubResource("BoxShape3D_wall")

[node name="WallRightMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -28)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="Hazards" type="Node3D" parent="."]

[node name="Hazard_h01" type="StaticBody3D" parent="Hazards"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -2.5, 1, -14)

[node name="CollisionShape3D" type="CollisionShape3D" parent="Hazards/Hazard_h01"]
shape = SubResource("BoxShape3D_blocker")

[node name="PropVisual" type="Node3D" parent="Hazards/Hazard_h01"]

[node name="MeshInstance3D" type="MeshInstance3D" parent="Hazards/Hazard_h01/PropVisual"]
material_override = SubResource("StandardMaterial3D_hazard")
mesh = SubResource("BoxMesh_blocker")

[node name="Hazard_h02" type="StaticBody3D" parent="Hazards"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 2.5, 1, -28)

[node name="CollisionShape3D" type="CollisionShape3D" parent="Hazards/Hazard_h02"]
shape = SubResource("BoxShape3D_blocker")

[node name="PropVisual" type="Node3D" parent="Hazards/Hazard_h02"]

[node name="MeshInstance3D" type="MeshInstance3D" parent="Hazards/Hazard_h02/PropVisual"]
material_override = SubResource("StandardMaterial3D_hazard")
mesh = SubResource("BoxMesh_blocker")

[node name="Hazard_h03" type="StaticBody3D" parent="Hazards"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -2, 1, -42)

[node name="CollisionShape3D" type="CollisionShape3D" parent="Hazards/Hazard_h03"]
shape = SubResource("BoxShape3D_blocker")

[node name="PropVisual" type="Node3D" parent="Hazards/Hazard_h03"]

[node name="MeshInstance3D" type="MeshInstance3D" parent="Hazards/Hazard_h03/PropVisual"]
material_override = SubResource("StandardMaterial3D_hazard")
mesh = SubResource("BoxMesh_blocker")
```

## Game/chunks/defs/chunk_06.tres
Heading: `Game/chunks/defs/chunk_06.tres`
```Code snippet
[gd_resource type="Resource" script_class="ChunkDefinition" load_steps=5 format=3]

[ext_resource type="Script" path="res://resources/chunk_definition.gd" id="1_def"]
[ext_resource type="Script" path="res://resources/chunk_socket.gd" id="2_sock"]

[sub_resource type="Resource" id="ChunkSocket_entry"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
road_half_width = 7.0
floor_y = 0.0

[sub_resource type="Resource" id="ChunkSocket_exit"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -56)
road_half_width = 7.0
floor_y = 0.0

[resource]
script = ExtResource("1_def")
chunk_id = &"chunk_06"
scene_path = "res://chunks/chunk_06.tscn"
length_m = 56.0
entry_socket = SubResource("ChunkSocket_entry")
exit_socket = SubResource("ChunkSocket_exit")
road_half_width = 7.0
entry_profile = &"open"
exit_profile = &"open"
difficulty_rating = 0.55
available_actions = PackedStringArray("DODGE")
hazard_metadata = Array[Dictionary]([{
"id": "h01",
"kind": "dodge",
"lane_x": -2.5,
"recovery_m": 8.0,
"required_action": "DODGE",
"telegraph_m": 14.0,
"width_m": 3.0,
"z_m": 14.0
}, {
"id": "h02",
"kind": "dodge",
"lane_x": 2.5,
"recovery_m": 8.0,
"required_action": "DODGE",
"telegraph_m": 14.0,
"width_m": 3.0,
"z_m": 28.0
}, {
"id": "h03",
"kind": "dodge",
"lane_x": -2.0,
"recovery_m": 8.0,
"required_action": "DODGE",
"telegraph_m": 14.0,
"width_m": 3.0,
"z_m": 42.0
}])
biome_id = &"greybox"
```

## Game/chunks/chunk_07.tscn
Heading: `Game/chunks/chunk_07.tscn`
```Code snippet
[gd_scene load_steps=10 format=3]

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_floor"]
albedo_color = Color(0.32, 0.34, 0.37, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_wall"]
albedo_color = Color(0.45, 0.48, 0.52, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_hazard"]
albedo_color = Color(0.78, 0.56, 0.22, 1)
roughness = 0.8

[sub_resource type="BoxShape3D" id="BoxShape3D_floor"]
size = Vector3(16, 1, 48)

[sub_resource type="BoxMesh" id="BoxMesh_floor"]
size = Vector3(16, 1, 48)

[sub_resource type="BoxShape3D" id="BoxShape3D_wall"]
size = Vector3(1, 3.5, 48)

[sub_resource type="BoxMesh" id="BoxMesh_wall"]
size = Vector3(1, 3.5, 48)

[sub_resource type="BoxShape3D" id="BoxShape3D_h01"]
size = Vector3(4, 0.85, 0.5)

[sub_resource type="BoxMesh" id="BoxMesh_h01"]
size = Vector3(4, 0.85, 0.5)

[node name="Chunk07" type="Node3D"]

[node name="EntrySocket" type="Marker3D" parent="."]

[node name="ExitSocket" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -48)

[node name="Geometry" type="StaticBody3D" parent="."]

[node name="FloorCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -24)
shape = SubResource("BoxShape3D_floor")

[node name="FloorMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -24)
material_override = SubResource("StandardMaterial3D_floor")
mesh = SubResource("BoxMesh_floor")

[node name="WallLeftCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -24)
shape = SubResource("BoxShape3D_wall")

[node name="WallLeftMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -24)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="WallRightCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -24)
shape = SubResource("BoxShape3D_wall")

[node name="WallRightMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -24)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="Hazards" type="Node3D" parent="."]

[node name="Hazard_h01" type="StaticBody3D" parent="Hazards"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.425, -8)

[node name="CollisionShape3D" type="CollisionShape3D" parent="Hazards/Hazard_h01"]
shape = SubResource("BoxShape3D_h01")

[node name="PropVisual" type="Node3D" parent="Hazards/Hazard_h01"]

[node name="MeshInstance3D" type="MeshInstance3D" parent="Hazards/Hazard_h01/PropVisual"]
material_override = SubResource("StandardMaterial3D_hazard")
mesh = SubResource("BoxMesh_h01")
```

## Game/chunks/defs/chunk_07.tres
Heading: `Game/chunks/defs/chunk_07.tres`
```Code snippet
[gd_resource type="Resource" script_class="ChunkDefinition" load_steps=5 format=3]

[ext_resource type="Script" path="res://resources/chunk_definition.gd" id="1_def"]
[ext_resource type="Script" path="res://resources/chunk_socket.gd" id="2_sock"]

[sub_resource type="Resource" id="ChunkSocket_entry"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
road_half_width = 7.0
floor_y = 0.0

[sub_resource type="Resource" id="ChunkSocket_exit"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -48)
road_half_width = 7.0
floor_y = 0.0

[resource]
script = ExtResource("1_def")
chunk_id = &"chunk_07"
scene_path = "res://chunks/chunk_07.tscn"
length_m = 48.0
entry_socket = SubResource("ChunkSocket_entry")
exit_socket = SubResource("ChunkSocket_exit")
road_half_width = 7.0
entry_profile = &"hazard_head"
exit_profile = &"open"
difficulty_rating = 0.6
available_actions = PackedStringArray("VAULT")
hazard_metadata = Array[Dictionary]([{
"id": "h01",
"kind": "vault",
"lane_x": 0.0,
"recovery_m": 8.0,
"required_action": "VAULT",
"telegraph_m": 8.0,
"width_m": 4.0,
"z_m": 8.0
}])
biome_id = &"greybox"
```

## Game/chunks/chunk_08.tscn
Heading: `Game/chunks/chunk_08.tscn`
```Code snippet
[gd_scene load_steps=10 format=3]

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_floor"]
albedo_color = Color(0.32, 0.34, 0.37, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_wall"]
albedo_color = Color(0.45, 0.48, 0.52, 1)
roughness = 0.85

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_hazard"]
albedo_color = Color(0.78, 0.56, 0.22, 1)
roughness = 0.8

[sub_resource type="BoxShape3D" id="BoxShape3D_floor"]
size = Vector3(16, 1, 48)

[sub_resource type="BoxMesh" id="BoxMesh_floor"]
size = Vector3(16, 1, 48)

[sub_resource type="BoxShape3D" id="BoxShape3D_wall"]
size = Vector3(1, 3.5, 48)

[sub_resource type="BoxMesh" id="BoxMesh_wall"]
size = Vector3(1, 3.5, 48)

[sub_resource type="BoxShape3D" id="BoxShape3D_h01"]
size = Vector3(4, 0.85, 0.5)

[sub_resource type="BoxMesh" id="BoxMesh_h01"]
size = Vector3(4, 0.85, 0.5)

[node name="Chunk08" type="Node3D"]

[node name="EntrySocket" type="Marker3D" parent="."]

[node name="ExitSocket" type="Marker3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -48)

[node name="Geometry" type="StaticBody3D" parent="."]

[node name="FloorCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -24)
shape = SubResource("BoxShape3D_floor")

[node name="FloorMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, -24)
material_override = SubResource("StandardMaterial3D_floor")
mesh = SubResource("BoxMesh_floor")

[node name="WallLeftCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -24)
shape = SubResource("BoxShape3D_wall")

[node name="WallLeftMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -7.5, 1.75, -24)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="WallRightCol" type="CollisionShape3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -24)
shape = SubResource("BoxShape3D_wall")

[node name="WallRightMesh" type="MeshInstance3D" parent="Geometry"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 7.5, 1.75, -24)
material_override = SubResource("StandardMaterial3D_wall")
mesh = SubResource("BoxMesh_wall")

[node name="Hazards" type="Node3D" parent="."]

[node name="Hazard_h01" type="StaticBody3D" parent="Hazards"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.425, -40)

[node name="CollisionShape3D" type="CollisionShape3D" parent="Hazards/Hazard_h01"]
shape = SubResource("BoxShape3D_h01")

[node name="PropVisual" type="Node3D" parent="Hazards/Hazard_h01"]

[node name="MeshInstance3D" type="MeshInstance3D" parent="Hazards/Hazard_h01/PropVisual"]
material_override = SubResource("StandardMaterial3D_hazard")
mesh = SubResource("BoxMesh_h01")
```

## Game/chunks/defs/chunk_08.tres
Heading: `Game/chunks/defs/chunk_08.tres`
```Code snippet
[gd_resource type="Resource" script_class="ChunkDefinition" load_steps=5 format=3]

[ext_resource type="Script" path="res://resources/chunk_definition.gd" id="1_def"]
[ext_resource type="Script" path="res://resources/chunk_socket.gd" id="2_sock"]

[sub_resource type="Resource" id="ChunkSocket_entry"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
road_half_width = 7.0
floor_y = 0.0

[sub_resource type="Resource" id="ChunkSocket_exit"]
script = ExtResource("2_sock")
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -48)
road_half_width = 7.0
floor_y = 0.0

[resource]
script = ExtResource("1_def")
chunk_id = &"chunk_08"
scene_path = "res://chunks/chunk_08.tscn"
length_m = 48.0
entry_socket = SubResource("ChunkSocket_entry")
exit_socket = SubResource("ChunkSocket_exit")
road_half_width = 7.0
entry_profile = &"open"
exit_profile = &"hazard_tail"
difficulty_rating = 0.65
available_actions = PackedStringArray("VAULT")
hazard_metadata = Array[Dictionary]([{
"id": "h01",
"kind": "vault",
"lane_x": 0.0,
"recovery_m": 8.0,
"required_action": "VAULT",
"telegraph_m": 15.0,
"width_m": 4.0,
"z_m": 40.0
}])
biome_id = &"greybox"
```

## Game/chunks/chunk_library.tres
Heading: `Game/chunks/chunk_library.tres`
```Code snippet
[gd_resource type="Resource" script_class="ChunkLibrary" load_steps=11 format=3]

[ext_resource type="Script" path="res://resources/chunk_library.gd" id="1_lib"]
[ext_resource type="Script" path="res://resources/chunk_definition.gd" id="2_def"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_01.tres" id="3_c01"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_02.tres" id="4_c02"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_03.tres" id="5_c03"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_04.tres" id="6_c04"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_05.tres" id="7_c05"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_06.tres" id="8_c06"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_07.tres" id="9_c07"]
[ext_resource type="Resource" path="res://chunks/defs/chunk_08.tres" id="10_c08"]

[resource]
script = ExtResource("1_lib")
chunks = Array[ExtResource("2_def")]([ExtResource("3_c01"), ExtResource("4_c02"), ExtResource("5_c03"), ExtResource("6_c04"), ExtResource("7_c05"), ExtResource("8_c06"), ExtResource("9_c07"), ExtResource("10_c08")])
```
