// Partner notes, adapted from Rivermist's save_manager-backed notes
// (code/datums/sex/sex_scene_controller.dm and _tgui.dm).
//
// NTF has no /datum/save_manager. Notes therefore live in this character's
// existing ERP preferences under "partner_notes", keyed by target ckey and
// note title. They follow the same save path as kinks and custom actions and
// never touch the reference save system.

#define NSFW_NOTE_TITLE_MAX 128
#define NSFW_NOTE_CONTENT_MAX 2000

/// Per-preferences notes store: target ckey -> (title -> note data).
/datum/preferences/proc/nsfw_get_partner_notes_store()
	ensure_erp_preferences()
	if(!islist(erp_preferences["partner_notes"]))
		erp_preferences["partner_notes"] = list()
	return erp_preferences["partner_notes"]

/// Notes this character wrote about [target_ckey] (normalized ckey).
/datum/preferences/proc/nsfw_get_notes_about(target_ckey)
	var/list/store = nsfw_get_partner_notes_store()
	if(!islist(store))
		return list()
	var/list/notes = store[ckey(target_ckey)]
	return islist(notes) ? notes : list()

/// Snapshot used to roll back a failed save.
/datum/preferences/proc/nsfw_snapshot_partner_notes()
	var/list/store = nsfw_get_partner_notes_store()
	return deepCopyList(store)

/datum/preferences/proc/nsfw_restore_partner_notes(list/snapshot)
	ensure_erp_preferences()
	erp_preferences["partner_notes"] = islist(snapshot) ? deepCopyList(snapshot) : list()
	mark_erp_preferences_dirty()

/// Normalizes stored notes, dropping malformed entries and bounding text.
// Notes are plain text (no HTML stripping): React escapes them on display.
/proc/nsfw_sanitize_partner_notes(raw_notes)
	var/list/cleaned = list()
	if(!islist(raw_notes))
		return cleaned
	for(var/raw_key in raw_notes)
		var/target_key = ckey("[raw_key]")
		if(!length(target_key) || !islist(raw_notes[raw_key]))
			continue
		var/list/raw_target_notes = raw_notes[raw_key]
		var/list/cleaned_target_notes = list()
		for(var/raw_title in raw_target_notes)
			var/note_title = trim(copytext("[raw_title]", 1, NSFW_NOTE_TITLE_MAX + 1))
			var/list/raw_note = raw_target_notes[raw_title]
			if(!length(note_title) || !islist(raw_note))
				continue
			var/raw_content = raw_note["content"]
			var/note_content = trim(copytext("[raw_content]", 1, NSFW_NOTE_CONTENT_MAX + 1))
			if(!length(note_content))
				continue
			var/raw_created = raw_note["created"]
			var/raw_modified = raw_note["last_modified"]
			cleaned_target_notes[note_title] = list(
				"content" = note_content,
				"created" = raw_created ? "[raw_created]" : "",
				"last_modified" = raw_modified ? "[raw_modified]" : "",
			)
		if(length(cleaned_target_notes))
			cleaned[target_key] = cleaned_target_notes
	return cleaned

/// Saves/updates one note. Returns TRUE on success, FALSE on validation failure.
/// The caller is responsible for save_preferences() (and rollback on failure).
/datum/preferences/proc/nsfw_set_note_about(target_ckey, note_title, note_content, is_new = TRUE)
	var/clean_key = ckey(target_ckey)
	var/clean_title = trim(copytext("[note_title]", 1, NSFW_NOTE_TITLE_MAX + 1))
	var/clean_content = trim(copytext("[note_content]", 1, NSFW_NOTE_CONTENT_MAX + 1))
	if(!length(clean_key) || !length(clean_title) || !length(clean_content))
		return FALSE
	var/list/store = nsfw_get_partner_notes_store()
	if(!islist(store[clean_key]))
		store[clean_key] = list()
	var/list/notes = store[clean_key]
	var/stamp = "[world.realtime]"
	if(is_new)
		if(notes[clean_title])
			return FALSE
		notes[clean_title] = list(
			"content" = clean_content,
			"created" = stamp,
			"last_modified" = stamp,
		)
	else
		if(!notes[clean_title])
			return FALSE
		var/list/existing = notes[clean_title]
		existing["content"] = clean_content
		existing["last_modified"] = stamp
	mark_erp_preferences_dirty()
	return TRUE

/// Removes one note. Returns TRUE when a note was removed.
/datum/preferences/proc/nsfw_remove_note_about(target_ckey, note_title)
	var/clean_key = ckey(target_ckey)
	var/clean_title = trim("[note_title]")
	var/list/store = nsfw_get_partner_notes_store()
	if(!islist(store[clean_key]) || !store[clean_key][clean_title])
		return FALSE
	store[clean_key] -= clean_title
	if(!length(store[clean_key]))
		store -= clean_key
	mark_erp_preferences_dirty()
	return TRUE

/// Target's ckey for note storage, or null for NPCs/unknown bodies.
/mob/living/proc/nsfw_note_ckey()
	if(ckey)
		return ckey(ckey)
	if(mind?.key)
		return ckey(mind.key)
	return null

/// UI payload for MobInteraction: own notes about the target, plus any notes
/// the target wrote about themselves (reference reads both directions).
/datum/sex_controller/proc/get_notes_ui_data()
	var/list/yours = list()
	var/list/theirs = list()
	var/can_edit = FALSE
	var/target_key = null
	if(user && target && target != user && !QDELETED(target))
		target_key = target.nsfw_note_ckey()
		var/datum/preferences/prefs = user.client?.prefs
		if(prefs && target_key)
			can_edit = TRUE
			var/list/own_notes = prefs.nsfw_get_notes_about(target_key)
			yours = build_note_ui_entries(own_notes)
		var/datum/preferences/target_prefs = target.client?.prefs
		if(target_prefs && target_key)
			var/list/self_notes = target_prefs.nsfw_get_notes_about(target_key)
			theirs = build_note_ui_entries(self_notes)
	return list(
		"targetKey" = target_key,
		"canEdit" = can_edit,
		"yours" = yours,
		"theirs" = theirs,
	)

/datum/sex_controller/proc/build_note_ui_entries(list/notes)
	var/list/entries = list()
	if(!islist(notes))
		return entries
	for(var/note_title in notes)
		var/list/note = notes[note_title]
		if(!islist(note))
			continue
		var/note_content = note["content"]
		var/note_created = note["created"]
		var/note_modified = note["last_modified"]
		entries += list(list(
			"title" = "[note_title]",
			"content" = note_content ? "[note_content]" : "",
			"created" = note_created ? "[note_created]" : "",
			"lastModified" = note_modified ? "[note_modified]" : "",
		))
	return entries

/// Handles note_add / note_edit / note_remove from MobInteraction. Saves through
/// the normal preferences path and rolls back the note store on save failure.
/datum/sex_controller/proc/handle_note_ui_action(action, list/params)
	if(!user || !target || target == user || !user.client?.prefs)
		return FALSE
	var/target_key = target.nsfw_note_ckey()
	if(!target_key)
		to_chat(user, span_warning("I can't keep notes about someone with no player identity."))
		return TRUE
	var/datum/preferences/prefs = user.client.prefs
	var/list/snapshot = prefs.nsfw_snapshot_partner_notes()
	switch(action)
		if("note_add")
			var/raw_title = params["title"]
			var/raw_content = params["content"]
			var/title = trim(istext(raw_title) ? raw_title : "")
			var/content = trim(istext(raw_content) ? raw_content : "")
			if(!length(title) || !length(content))
				to_chat(user, span_warning("Both a title and content are required."))
				return TRUE
			if(length(prefs.nsfw_get_notes_about(target_key)) >= 64)
				to_chat(user, span_warning("I already have too many notes about them."))
				return TRUE
			if(!prefs.nsfw_set_note_about(target_key, title, content, TRUE))
				to_chat(user, span_warning("A note with that title already exists."))
				return TRUE
			if(!prefs.save_preferences())
				prefs.nsfw_restore_partner_notes(snapshot)
				to_chat(user, span_warning("Failed to save the note."))
				return TRUE
			to_chat(user, span_notice("Note saved."))
			return TRUE
		if("note_edit")
			var/raw_title = params["title"]
			var/raw_content = params["content"]
			var/title = trim(istext(raw_title) ? raw_title : "")
			var/content = trim(istext(raw_content) ? raw_content : "")
			if(!length(title) || !length(content))
				to_chat(user, span_warning("Both a title and content are required."))
				return TRUE
			if(!prefs.nsfw_set_note_about(target_key, title, content, FALSE))
				to_chat(user, span_warning("Note not found."))
				return TRUE
			if(!prefs.save_preferences())
				prefs.nsfw_restore_partner_notes(snapshot)
				to_chat(user, span_warning("Failed to save the note."))
				return TRUE
			to_chat(user, span_notice("Note updated."))
			return TRUE
		if("note_remove")
			var/raw_title = params["title"]
			var/title = trim(istext(raw_title) ? raw_title : "")
			if(!length(title) || !prefs.nsfw_remove_note_about(target_key, title))
				to_chat(user, span_warning("Note not found."))
				return TRUE
			if(!prefs.save_preferences())
				prefs.nsfw_restore_partner_notes(snapshot)
				to_chat(user, span_warning("Failed to save the removal."))
				return TRUE
			to_chat(user, span_notice("Note removed."))
			return TRUE
	return FALSE
