extends "res://tests/test_base.gd"
## The settings of the project and the builds fit together, and nothing still points to NewHaven: this game must never
## download its updates or replace its app on a phone.

func run() -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var version := str(ProjectSettings.get_setting("application/config/version"))
	check(presets.contains('version/name="%s"' % version), "Android has the version of the game (%s)" % version)
	check(presets.contains('package/unique_name="io.github.slota145.zombierevenge"'), "own Android app")
	check(updater.RELEASE_URL == "https://github.com/slota145/ZombieRevenge/releases/download/nightly/", "own updates")
	for path: String in ["export_presets.cfg", "project.godot", "src/core/updater.gd", "tools/build.sh", "tools/ci/publish.sh"]:
		var lines := FileAccess.get_file_as_string("res://" + path).split("\n")
		var found := false
		for line: String in lines:
			found = found or (line.to_lower().contains("newhaven") and not line.begins_with("##"))
		check(not lines.is_empty() and not found, "nothing of NewHaven in " + path)
