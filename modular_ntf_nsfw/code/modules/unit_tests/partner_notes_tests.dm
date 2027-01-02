// Checks for the module-only partner notes store (reference save_manager replacement).

/datum/unit_test/ntf_partner_notes
	focus = FALSE

/datum/unit_test/ntf_partner_notes/Run()
	var/datum/preferences/prefs = new
	prefs.ensure_erp_preferences()
	if(length(prefs.nsfw_get_notes_about("SomeTarget")))
		return Fail("Fresh preferences already had notes.")

	if(prefs.nsfw_set_note_about("SomeTarget", "", "content", TRUE))
		return Fail("Empty note title was accepted.")
	if(prefs.nsfw_set_note_about("SomeTarget", "Title", "", TRUE))
		return Fail("Empty note content was accepted.")

	if(!prefs.nsfw_set_note_about("SomeTarget", "First", "Hello there", TRUE))
		return Fail("Could not add a valid note.")
	var/list/notes = prefs.nsfw_get_notes_about("sometarget")
	if(!islist(notes["First"]))
		return Fail("Note was not stored under the ckey-normalized target.")
	var/first_content = notes["First"]["content"]
	if(first_content != "Hello there")
		return Fail("Note content was not stored correctly ([first_content]).")
	if(!length(notes["First"]["created"]))
		return Fail("Note did not record a creation stamp.")
	var/first_created = notes["First"]["created"]

	if(prefs.nsfw_set_note_about("SomeTarget", "First", "replacement", TRUE))
		return Fail("Duplicate note title was accepted.")
	if(!prefs.nsfw_set_note_about("SomeTarget", "First", "updated content", FALSE))
		return Fail("Note edit failed.")
	notes = prefs.nsfw_get_notes_about("SomeTarget")
	if(notes["First"]["content"] != "updated content")
		return Fail("Note edit did not update content.")
	if(notes["First"]["created"] != first_created)
		return Fail("Note edit changed the creation stamp.")
	if(prefs.nsfw_set_note_about("SomeTarget", "Missing", "content", FALSE))
		return Fail("Editing a missing note did not fail.")

	if(!prefs.nsfw_remove_note_about("SomeTarget", "First"))
		return Fail("Could not remove an existing note.")
	if(prefs.nsfw_remove_note_about("SomeTarget", "First"))
		return Fail("Removing a missing note succeeded.")
	if(length(prefs.nsfw_get_notes_about("SomeTarget")))
		return Fail("Removed note remained stored.")

	// Sanitization preserves valid notes and strips malformed entries.
	var/list/raw = list(
		"TargetA" = list(
			"Good" = list("content" = "keep", "created" = "1", "last_modified" = "2"),
			"Empty" = list("content" = "   ", "created" = "1"),
			"Bad" = "not a list",
		),
		"TargetB" = "not a list",
	)
	var/list/cleaned = nsfw_sanitize_partner_notes(raw)
	if(!islist(cleaned["targeta"]) || !islist(cleaned["targeta"]["Good"]))
		return Fail("Sanitizer dropped a valid note.")
	if(cleaned["targeta"]["Good"]["content"] != "keep")
		return Fail("Sanitizer altered valid note content.")
	if(cleaned["targeta"]["Empty"] || cleaned["targeta"]["Bad"] || cleaned["targetb"])
		return Fail("Sanitizer kept malformed note data.")

	// ERP sanitization preserves partner notes alongside kinks/custom actions.
	prefs.erp_preferences["partner_notes"] = raw
	prefs.sanitize_erp_preferences()
	if(!islist(prefs.erp_preferences["partner_notes"]) || !islist(prefs.erp_preferences["partner_notes"]["targeta"]))
		return Fail("sanitize_erp_preferences() dropped partner notes.")

	// Controller UI entry builder (no client needed for pure formatting).
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/list/entries = actor.sexcon.build_note_ui_entries(list(
		"Alpha" = list("content" = "Body", "created" = "1", "last_modified" = "2"),
	))
	if(length(entries) != 1)
		return Fail("build_note_ui_entries() returned [length(entries)] entries.")
	if(entries[1]["title"] != "Alpha" || entries[1]["content"] != "Body")
		return Fail("Note UI entry had the wrong title/content.")
