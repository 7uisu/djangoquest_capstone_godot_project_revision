extends Node

## Comic Strip Cutscene Template (3 Columns x 2 Rows = 6 Panels)
## Fully editable in the Godot 2D editor:
## - Drop images into each Panel's 'PanelImage' TextureRect
## - Edit or move top-left CaptionBox (narration rectangle)
## - Edit or move CloudDialogueBox (speech/thought bubble)
## - Bottom DialogueBox is already positioned for visual preview and cutscenes

@export_group("Preview Settings")
## Show sample dialogue text in bottom DialogueBox when previewing scene (F6)
@export var show_preview_dialogue_on_run: bool = true
@export var preview_speaker_name: String = "Narrator"
@export_multiline var preview_dialogue_text: String = "Template preview: each panel is editable directly in the Godot editor.\nClick any panel's PanelImage to drop your art, or drag dialogue bubbles freely."

@onready var dialogue_box: CanvasLayer = get_node_or_null("DialogueBox")


func _ready() -> void:
	if not Engine.is_editor_hint() and dialogue_box:
		if show_preview_dialogue_on_run:
			# Keep dialogue box visible for testing / standalone preview
			dialogue_box.visible = true
			var panel := dialogue_box.get_node_or_null("Panel") as Control
			if panel:
				panel.visible = true
			if dialogue_box.has_method("start_dialogue"):
				dialogue_box.start_dialogue([
					{
						"name": preview_speaker_name,
						"text": preview_dialogue_text
					}
				])


## Convenience helper to set an image on any panel by index (1 to 6) from script
func set_panel_image(panel_index: int, texture: Texture2D) -> void:
	var path := "ComicGrid/Panel%d" % panel_index
	var panel_node := get_node_or_null(path)
	if panel_node and "polygon" in panel_node:
		panel_node.texture = texture
	else:
		var img_rect := get_node_or_null(path + "/PanelImage") as TextureRect
		if img_rect:
			img_rect.texture = texture


## Convenience helper to set narration text on any panel by index (1 to 6)
func set_panel_caption(panel_index: int, text: String) -> void:
	var path := "ComicGrid/Panel%d/CaptionBox/Margin/CaptionLabel" % panel_index
	var lbl := get_node_or_null(path) as Label
	if lbl:
		lbl.text = text


## Convenience helper to set cloud bubble text on any panel by index (1 to 6)
func set_panel_cloud_text(panel_index: int, text: String) -> void:
	var path := "ComicGrid/Panel%d/CloudDialogueBox/Margin/CloudLabel" % panel_index
	var lbl := get_node_or_null(path) as Label
	if lbl:
		lbl.text = text
