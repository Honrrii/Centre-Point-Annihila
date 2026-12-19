## What an NPC says. Lines are placeholders until Henry approves dialogue.
## Edit the .tres files in npc/dialogues/ in the Inspector or a text editor.
class_name DialogueLines
extends Resource

@export var speaker := ""
@export_multiline var lines: PackedStringArray = []
## When this world flag is set, lines_after replaces lines.
@export var after_flag: StringName = &""
@export_multiline var lines_after: PackedStringArray = []

func current() -> PackedStringArray:
	if after_flag != &"" and Game.has_flag(after_flag) and not lines_after.is_empty():
		return lines_after
	return lines
