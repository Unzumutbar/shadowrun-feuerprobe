extends SceneTree

# Writes the licences of everything that is part of the finished game.
# --headless --path fps --script res://tools/lizenzen.gd -- to=<file>
const RULE := "\n\n================================================================\n"

func _initialize():
	var to := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("to="):
			to = arg.trim_prefix("to=")
	var file := FileAccess.open(to,FileAccess.WRITE)
	if file==null:
		push_error("No place for the licences: "+to)
		quit(1)
		return
	file.store_string("Feuerprobe benutzt die Godot Engine, GodotSteam und die Steamworks-Bibliothek\nvon Valve (steam_api64.dll, Copyright Valve Corporation). Steam ist eine Marke\nder Valve Corporation.\n")
	file.store_string("\nDieses Spiel ist privates Fan-Material und wird nicht verkauft. Shadowrun ist eine\nMarke von The Topps Company, Das Schwarze Auge erscheint bei Ulisses Spiele. Namen\nund Motive aus beiden Welten gehören ihren Rechteinhabern.\n")
	file.store_string(RULE+"GODOT ENGINE\n\n"+Engine.get_license_text().strip_edges())
	file.store_string(RULE+"GODOTSTEAM\n\n"+FileAccess.get_file_as_string("res://addons/godotsteam/license.md").strip_edges())
	file.store_string(RULE+"BESTANDTEILE DER GODOT ENGINE\n")
	for part in Engine.get_copyright_info():
		file.store_string("\n"+part.name+"\n")
		for piece in part.parts:
			file.store_string("  Copyright "+"\n  Copyright ".join(piece.copyright)+"\n  Lizenz: "+piece.license+"\n")
	var texts := Engine.get_license_info()
	for title in texts:
		file.store_string(RULE+title+"\n\n"+texts[title].strip_edges())
	file.store_string("\n")
	file.close()
	quit()
