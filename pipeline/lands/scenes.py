"""Writes the scene of each land across the sea. They differ only in the land they
name; each needs a file of its own because things left lying are kept by scene.

    python3 pipeline/lands/scenes.py
"""
import os

from chart import OPEN, ROOT

SCENE = '''[gd_scene format=3]

[ext_resource type="Script" path="res://world/lands/land_level.gd" id="level"]
[ext_resource type="PackedScene" path="res://player/player.tscn" id="player"]
[ext_resource type="PackedScene" path="res://player/camera_rig.tscn" id="camera"]
[ext_resource type="Script" path="res://ui/hud.gd" id="hud"]
[ext_resource type="Script" path="res://ui/character_panel.gd" id="panel"]
[ext_resource type="Script" path="res://world/lands/land_air.gd" id="air"]
[ext_resource type="Script" path="res://world/bellhaven/hours.gd" id="hours"]
[ext_resource type="Script" path="res://world/bellhaven/env004/quality.gd" id="quality"]
[ext_resource type="Script" path="res://world/lands/far_land.gd" id="land"]

[sub_resource type="Environment" id="Environment_land"]
background_mode = 2
ambient_light_source = 3
ambient_light_energy = 0.9
tonemap_mode = 4
ssao_enabled = true
ssao_intensity = 1.6
glow_enabled = true
glow_intensity = 0.6
glow_bloom = 0.05
fog_enabled = true
fog_light_color = Color(0.8117647, 0.84705883, 0.8392157, 1)
fog_density = 0.0045
fog_aerial_perspective = 0.4

[node name="%(node)s" type="Node3D" node_paths=PackedStringArray("player", "camera_rig", "hud", "character_panel")]
script = ExtResource("level")
player = NodePath("Player")
camera_rig = NodePath("CameraRig")
hud = NodePath("Hud")
character_panel = NodePath("Hud/CharacterPanel")

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("Environment_land")

[node name="Sun" type="DirectionalLight3D" parent="."]
shadow_enabled = true

[node name="Player" parent="." instance=ExtResource("player")]

[node name="CameraRig" parent="." instance=ExtResource("camera")]
target_path = NodePath("../Player")

[node name="Hud" type="CanvasLayer" parent="."]
script = ExtResource("hud")

[node name="CharacterPanel" type="PanelContainer" parent="Hud"]
script = ExtResource("panel")

[node name="Surroundings" type="Node3D" parent="."]
script = ExtResource("air")

[node name="GoldenHours" type="Node3D" parent="."]
script = ExtResource("hours")

[node name="Quality" type="Node" parent="."]
script = ExtResource("quality")

[node name="Region" type="Node3D" parent="."]
script = ExtResource("land")
land_id = &"%(id)s"
'''

for land in OPEN:
    if land == "bellhaven":
        continue
    folder = os.path.join(ROOT, "game", "world", "lands", land)
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, land + ".tscn"), "w") as f:
        f.write(SCENE % {"id": land, "node": "".join(w.title() for w in land.split("_"))})
