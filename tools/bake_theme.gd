extends SceneTree
## Zapisuje motyw zbudowany z domyślnej palety do assets/ui/ui_theme.tres, żeby edytor
## Godota pokazywał sceny w tym samym stylu co gra. Uruchom po zmianie UiThemeBuilder
## albo domyślnej palety:
##   godot --headless --path . -s tools/bake_theme.gd

func _init() -> void:
	var config := load("res://data/ui/ui_config.tres") as UiConfig
	var palette := config.default_palette
	var theme := UiThemeBuilder.build(palette, config.default_frame_style, palette.accent)
	var err := ResourceSaver.save(theme, "res://assets/ui/ui_theme.tres")
	print("ui_theme.tres zapisany: ", error_string(err))
	quit(0 if err == OK else 1)
