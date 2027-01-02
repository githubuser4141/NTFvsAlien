// Editor backend for player-authored custom actions: draft state, field
// validation, save/update/delete/reset, and the SexPrefs "Custom Actions" tab
// data payload. Ported from Rivermist-Hollow-Vanderlin.
//
// Reference:
//   .rivermist-ref/code/datums/sex/sex_scene_controller_custom_actions.dm
//   .rivermist-ref/code/datums/sex/sex_scene_controller_tgui.dm
//
// The editor is a /datum/preferences concern in NTF because SexPrefs is the
// preference UI. UI actions are routed through handle_sex_preferences_ui_action
// (defined in modules/client/sex_preferences.dm), which performs the owner
// check, snapshots erp_preferences, calls save_preferences() and rolls back on
// failure. None of the handlers below call save_preferences() themselves.

#define NSFW_CUSTOM_UI_SELECT_TEMPLATE "customActionSelectTemplate"
#define NSFW_CUSTOM_UI_SELECT_SAVED "customActionSelectSaved"
#define NSFW_CUSTOM_UI_RESET "customActionReset"
#define NSFW_CUSTOM_UI_SET_FIELD "customActionSetField"
#define NSFW_CUSTOM_UI_SAVE "customActionSave"
#define NSFW_CUSTOM_UI_DELETE "customActionDelete"
#define NSFW_CUSTOM_UI_IMPORT "customActionImport"

/datum/preferences
	/// "template" or "custom" while the custom action editor holds a draft.
	var/custom_action_editor_mode = null
	/// Template id or saved action id backing the draft.
	var/custom_action_editor_key = null
	/// Mutable editor draft; only written to erp_preferences on save.
	var/datum/nsfw_custom_action_data/custom_action_editor_draft = null

/// Action names accepted by handle_custom_action_ui_action(); mirrored in
/// modular_ntf_nsfw/tgui/interfaces/SexPrefs.tsx.
/datum/preferences/proc/get_custom_action_ui_action_names()
	return list(
		NSFW_CUSTOM_UI_SELECT_TEMPLATE,
		NSFW_CUSTOM_UI_SELECT_SAVED,
		NSFW_CUSTOM_UI_RESET,
		NSFW_CUSTOM_UI_SET_FIELD,
		NSFW_CUSTOM_UI_SAVE,
		NSFW_CUSTOM_UI_DELETE,
		NSFW_CUSTOM_UI_IMPORT,
	)

/// Whether [action] belongs to the custom-action editor rather than legacy
/// sex/kink/ERP preference toggles.
/datum/preferences/proc/is_custom_actions_ui_action(action)
	return istext(action) && (action in get_custom_action_ui_action_names())

/datum/preferences/proc/get_custom_scope_options()
	return list(
		"Partner" = NSFW_CUSTOM_SCOPE_PARTNER,
		"Solo" = NSFW_CUSTOM_SCOPE_SELF,
	)

/datum/preferences/proc/get_custom_part_options()
	return list(
		"Unspecified" = NSFW_CUSTOM_PART_NONE,
		"Mouth" = NSFW_CUSTOM_PART_MOUTH,
		"Penis" = NSFW_CUSTOM_PART_PENIS,
		"Vagina" = NSFW_CUSTOM_PART_VAGINA,
		"Anus" = NSFW_CUSTOM_PART_ANUS,
		"Breasts" = NSFW_CUSTOM_PART_BREASTS,
		"Testicles" = NSFW_CUSTOM_PART_TESTICLES,
		"Hands" = NSFW_CUSTOM_PART_HANDS,
		"Feet" = NSFW_CUSTOM_PART_FEET,
		"Thighs" = NSFW_CUSTOM_PART_THIGHS,
		"Body" = NSFW_CUSTOM_PART_BODY,
		"Any genitals" = NSFW_CUSTOM_PART_ANY_GENITALS,
	)

/datum/preferences/proc/get_custom_climax_options()
	return list(
		"Default" = null,
		"On body" = NSFW_CUSTOM_CLIMAX_LOCATION_ONTO,
		"Inside" = NSFW_CUSTOM_CLIMAX_LOCATION_INTO,
		"Oral" = NSFW_CUSTOM_CLIMAX_LOCATION_ORAL,
		"On self" = NSFW_CUSTOM_CLIMAX_LOCATION_SELF,
	)

/datum/preferences/proc/build_custom_option_pairs(list/options)
	var/list/out = list()
	for(var/label in options)
		out += list(list("name" = label, "value" = options[label]))
	return out

/datum/preferences/proc/get_custom_sound_option_pairs()
	var/list/out = list()
	var/list/sound_kinds = nsfw_custom_get_sound_kinds()
	for(var/kind in sound_kinds)
		out += list(list("name" = sound_kinds[kind], "value" = kind))
	return out

/datum/preferences/proc/nsfw_custom_format_timestamp(value)
	if(isnull(value))
		return null
	return time2text(value, "MM/DD/YY hh:mm")

/// TGUI payload for the Custom Actions tab. A "custom" alias is included for
/// reference parity; SexPrefs.tsx reads customActions.
/datum/preferences/proc/get_custom_actions_ui_data()
	var/list/templates_out = list()
	var/list/templates = nsfw_custom_get_templates()
	for(var/template_id in nsfw_custom_template_order())
		var/datum/nsfw_custom_action_template/template = templates[template_id]
		if(!template)
			continue
		templates_out += list(list(
			"id" = template_id,
			"name" = template.template_name,
			"summary" = template.template_summary,
			"selected" = (custom_action_editor_mode == "template" && custom_action_editor_key == template_id),
		))

	var/list/saved_out = list()
	var/list/saved = get_saved_custom_action_data()
	for(var/action_id in saved)
		var/datum/nsfw_custom_action_data/action_data = saved[action_id]
		if(!action_data)
			continue
		saved_out += list(list(
			"id" = action_id,
			"name" = action_data.name,
			"summary" = nsfw_custom_get_action_summary(action_data),
			"selected" = (custom_action_editor_mode == "custom" && custom_action_editor_key == action_id),
		))

	var/list/editor = null
	if(custom_action_editor_draft)
		custom_action_editor_draft.normalize()
		var/datum/nsfw_custom_action_data/draft = custom_action_editor_draft
		editor = list(
			"is_saved" = (custom_action_editor_mode == "custom" && length(draft.id)),
			"id" = draft.id,
			"name" = draft.name,
			"scope" = draft.action_scope,
			"user_part" = draft.required_user_part,
			"target_part" = draft.required_target_part,
			"filter_summary" = nsfw_custom_get_filter_summary(draft),
			"require_same_tile" = draft.require_same_tile,
			"require_grab" = draft.require_grab,
			"requires_free_hands" = draft.requires_free_hands,
			"gags_user" = draft.gags_user,
			"gags_target" = draft.gags_target,
			"do_time_seconds" = draft.do_time_seconds,
			"stamina_cost" = draft.stamina_cost,
			"user_arousal" = draft.user_arousal,
			"user_pain" = draft.user_pain,
			"user_orgasm" = draft.user_orgasm,
			"target_arousal" = draft.target_arousal,
			"target_pain" = draft.target_pain,
			"target_orgasm" = draft.target_orgasm,
			"message_start" = draft.message_start,
			"message_tick" = draft.message_tick,
			"message_finish" = draft.message_finish,
			"message_climax_active" = draft.message_climax_active,
			"message_climax_passive" = draft.message_climax_passive,
			"active_climax_location" = draft.active_climax_location,
			"passive_climax_location" = draft.passive_climax_location,
			"sound_kind" = draft.sound_kind,
			"created_text" = nsfw_custom_format_timestamp(draft.created),
			"modified_text" = nsfw_custom_format_timestamp(draft.last_modified),
		)

	var/list/payload = list(
		"templates" = templates_out,
		"saved" = saved_out,
		"scope_options" = build_custom_option_pairs(get_custom_scope_options()),
		"part_options" = build_custom_option_pairs(get_custom_part_options()),
		"climax_options" = build_custom_option_pairs(get_custom_climax_options()),
		"sound_options" = get_custom_sound_option_pairs(),
		"editor" = editor,
		"max_name_length" = NSFW_CUSTOM_ACTION_NAME_MAX_LENGTH,
		"max_message_length" = NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH,
		"max_count" = NSFW_CUSTOM_ACTION_MAX_COUNT,
		"export_text" = get_custom_actions_export_text(),
	)
	return payload


/// Coarse structural JSON check so obviously invalid pasted text is rejected
/// before BYOND's json_decode can emit a runtime. (json_decode has no catch in
/// DM; this catches missing wrappers, unbalanced brackets, and unterminated
/// strings without pretending to be a full parser.)
/proc/nsfw_custom_json_looks_valid(text)
	var/trimmed = trim(text)
	if(!length(trimmed))
		return FALSE
	var/first = copytext(trimmed, 1, 2)
	var/last = copytext(trimmed, length(trimmed), length(trimmed) + 1)
	if(!((first == "{" && last == "}") || (first == "\[" && last == "\]")))
		return FALSE
	var/in_string = FALSE
	var/escaped = FALSE
	var/braces = 0
	var/brackets = 0
	for(var/i in 1 to length(trimmed))
		var/ch = copytext(trimmed, i, i + 1)
		if(in_string)
			if(escaped)
				escaped = FALSE
			else if(ch == "\\")
				escaped = TRUE
			else if(ch == "\"")
				in_string = FALSE
			continue
		if(ch == "\"")
			in_string = TRUE
		else if(ch == "{")
			braces++
		else if(ch == "}")
			braces--
			if(braces < 0)
				return FALSE
		else if(ch == "\[")
			brackets++
		else if(ch == "\]")
			brackets--
			if(brackets < 0)
				return FALSE
	return !in_string && braces == 0 && brackets == 0

/// Text export payload for the Custom Actions tab. The exported JSON contains
/// every saved action's normalized save dictionary; import assigns fresh IDs so
/// sharing text between characters never overwrites an existing action.
/datum/preferences/proc/get_custom_actions_export_text()
	var/list/actions_out = list()
	var/list/saved = get_saved_custom_action_data()
	for(var/action_id in saved)
		var/datum/nsfw_custom_action_data/action_data = saved[action_id]
		if(action_data)
			actions_out += list(action_data.export_to_save())
	return json_encode(list(
		"format" = "ntf_custom_actions",
		"version" = 1,
		"actions" = actions_out,
	))

/// Imports action dictionaries from a JSON text blob. Accepts the export
/// wrapper ({"actions": [...]}) or a bare list of action dictionaries. Each
/// imported action gets a fresh ID, is normalized through the same sanitizers
/// as the editor, and respects the per-character action cap.
/datum/preferences/proc/import_custom_actions(text, mob/user = null)
	if(!istext(text) || !length(trim(text)))
		if(user)
			to_chat(user, span_warning("Paste some exported custom-action text first."))
		return FALSE
	if(length(text) > 200000)
		if(user)
			to_chat(user, span_warning("That custom-action text is too large to import."))
		return FALSE
	if(!nsfw_custom_json_looks_valid(text))
		if(user)
			to_chat(user, span_warning("That text is not valid custom-action JSON."))
		return FALSE
	var/decoded = json_decode(text)
	if(!islist(decoded))
		if(user)
			to_chat(user, span_warning("That text is not valid custom-action JSON."))
		return FALSE
	var/list/raw_actions
	if(islist(decoded["actions"]))
		raw_actions = decoded["actions"]
	else
		raw_actions = decoded

	var/list/saved = get_saved_custom_action_data()
	var/imported = 0
	var/skipped_limit = 0
	var/skipped_invalid = 0
	for(var/raw_entry in raw_actions)
		var/list/raw_action = null
		if(islist(raw_entry))
			raw_action = raw_entry
		else if(islist(raw_actions[raw_entry]))
			raw_action = raw_actions[raw_entry]
		if(!islist(raw_action))
			skipped_invalid++
			continue
		var/raw_name = raw_action["name"]
		if(!istext(raw_name) || !length(trim(raw_name)))
			skipped_invalid++
			continue
		if(length(saved) >= NSFW_CUSTOM_ACTION_MAX_COUNT)
			skipped_limit++
			continue
		var/datum/nsfw_custom_action_data/action_data = new
		if(!action_data.import_from_save(raw_action))
			skipped_invalid++
			continue
		action_data.id = nsfw_custom_generate_id()
		while(saved[action_data.id])
			action_data.id = nsfw_custom_generate_id()
		action_data.created = world.realtime
		action_data.last_modified = world.realtime
		action_data.normalize()
		saved[action_data.id] = action_data
		imported++

	if(imported > 0)
		set_saved_custom_action_data(saved)
	if(user)
		if(imported > 0)
			var/extra = ""
			if(skipped_limit)
				extra += " [skipped_limit] skipped at the action cap."
			if(skipped_invalid)
				extra += " [skipped_invalid] invalid entries skipped."
			var/plural = (imported == 1) ? "" : "s"
			to_chat(user, span_notice("Imported [imported] custom action[plural]. [extra]"))
		else
			to_chat(user, span_warning("No custom actions could be imported from that text."))
	return imported > 0

// --- Draft lifecycle -----------------------------------------------------------------------------

/datum/preferences/proc/select_custom_action_template(template_id)
	var/list/templates = nsfw_custom_get_templates()
	var/datum/nsfw_custom_action_template/template = templates[template_id]
	if(!template)
		return FALSE
	custom_action_editor_mode = "template"
	custom_action_editor_key = template_id
	custom_action_editor_draft = template.build_draft()
	return TRUE

/datum/preferences/proc/select_saved_custom_action(action_id)
	var/list/saved = get_saved_custom_action_data()
	var/resolved_id = nsfw_custom_resolve_id(action_id, saved)
	var/datum/nsfw_custom_action_data/action_data = saved[resolved_id]
	if(!action_data)
		return FALSE
	custom_action_editor_mode = "custom"
	custom_action_editor_key = resolved_id
	custom_action_editor_draft = action_data.copy()
	return TRUE

/datum/preferences/proc/reset_custom_action_draft()
	if(custom_action_editor_mode == "custom" && custom_action_editor_key)
		return select_saved_custom_action(custom_action_editor_key)
	if(custom_action_editor_mode == "template" && custom_action_editor_key)
		return select_custom_action_template(custom_action_editor_key)
	custom_action_editor_draft = null
	custom_action_editor_mode = null
	custom_action_editor_key = null
	return TRUE

/// Saves the current draft as a new action or updates the existing saved action.
/// The UI dispatcher persists prefs and rolls back erp_preferences on failure.
/datum/preferences/proc/save_custom_action_draft(mob/user = null)
	if(!custom_action_editor_draft)
		return FALSE
	custom_action_editor_draft.normalize()

	var/list/saved = get_saved_custom_action_data()
	var/is_new_action = !length(custom_action_editor_draft.id)
	var/datum/nsfw_custom_action_data/existing_action = is_new_action ? null : saved[custom_action_editor_draft.id]
	if(!existing_action)
		if(length(saved) >= NSFW_CUSTOM_ACTION_MAX_COUNT)
			if(user)
				to_chat(user, span_warning("You have reached the limit of [NSFW_CUSTOM_ACTION_MAX_COUNT] custom actions."))
			return FALSE
		var/new_id = nsfw_custom_generate_id()
		while(saved[new_id])
			new_id = nsfw_custom_generate_id()
		custom_action_editor_draft.id = new_id
		custom_action_editor_draft.created = world.realtime
	else
		if(existing_action.created)
			custom_action_editor_draft.created = existing_action.created
		else if(!custom_action_editor_draft.created)
			custom_action_editor_draft.created = world.realtime
	custom_action_editor_draft.last_modified = world.realtime
	saved[custom_action_editor_draft.id] = custom_action_editor_draft.copy()
	set_saved_custom_action_data(saved)

	custom_action_editor_mode = "custom"
	custom_action_editor_key = custom_action_editor_draft.id
	var/datum/nsfw_custom_action_data/stored_action = saved[custom_action_editor_draft.id]
	custom_action_editor_draft = stored_action ? stored_action.copy() : null
	if(user)
		to_chat(user, span_notice("[is_new_action ? "Saved" : "Updated"] custom action '[custom_action_editor_draft?.name || "Custom Action"]'."))
	return TRUE

/datum/preferences/proc/delete_custom_action(action_id, mob/user = null)
	if(isnull(action_id))
		return FALSE
	var/list/saved = get_saved_custom_action_data()
	var/resolved_id = nsfw_custom_resolve_id(action_id, saved)
	var/datum/nsfw_custom_action_data/deleted_action = saved[resolved_id]
	if(!deleted_action)
		return FALSE
	saved.Remove(resolved_id)
	set_saved_custom_action_data(saved)
	if(custom_action_editor_key == resolved_id)
		custom_action_editor_mode = null
		custom_action_editor_key = null
		custom_action_editor_draft = null
	if(user)
		to_chat(user, span_notice("Deleted custom action '[deleted_action.name]'."))
	return TRUE

/// Applies one client-supplied editor field. Field ids are whitelisted, values
/// are sanitized/clamped, and id/created/last_modified/template_id are never
/// client-settable.
/datum/preferences/proc/set_custom_action_field(field_id, value)
	if(!custom_action_editor_draft || !istext(field_id))
		return FALSE
	var/static/list/text_field_limits = list(
		"name" = NSFW_CUSTOM_ACTION_NAME_MAX_LENGTH,
		"message_start" = NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH,
		"message_tick" = NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH,
		"message_finish" = NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH,
		"message_climax_active" = NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH,
		"message_climax_passive" = NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH,
	)
	// UI field id -> draft var name.
	var/static/list/number_fields = list(
		"scope" = "action_scope",
		"user_part" = "required_user_part",
		"target_part" = "required_target_part",
		"do_time_seconds" = "do_time_seconds",
		"stamina_cost" = "stamina_cost",
		"user_arousal" = "user_arousal",
		"user_pain" = "user_pain",
		"user_orgasm" = "user_orgasm",
		"target_arousal" = "target_arousal",
		"target_pain" = "target_pain",
		"target_orgasm" = "target_orgasm",
	)
	var/static/list/toggle_fields = list(
		"require_same_tile",
		"require_grab",
		"requires_free_hands",
		"gags_user",
		"gags_target",
	)
	var/static/list/climax_fields = list(
		"active_climax_location",
		"passive_climax_location",
	)

	if(field_id in text_field_limits)
		var/new_text = nsfw_custom_sanitize_text(value, text_field_limits[field_id])
		if(field_id == "name" && !length(new_text))
			return FALSE
		custom_action_editor_draft.vars[field_id] = new_text
	else if(field_id in number_fields)
		custom_action_editor_draft.vars[number_fields[field_id]] = nsfw_custom_text2num(value, 0)
	else if(field_id in toggle_fields)
		if(isnull(value))
			custom_action_editor_draft.vars[field_id] = !nsfw_custom_to_bool(custom_action_editor_draft.vars[field_id])
		else
			custom_action_editor_draft.vars[field_id] = nsfw_custom_to_bool(value)
	else if(field_id in climax_fields)
		custom_action_editor_draft.vars[field_id] = nsfw_custom_sanitize_climax_location(value)
	else if(field_id == "sound_kind")
		if(!istext(value) || !(value in nsfw_custom_get_sound_kinds()))
			return FALSE
		custom_action_editor_draft.sound_kind = value
	else
		return FALSE

	custom_action_editor_draft.normalize()
	return TRUE

// --- UI action routing ---------------------------------------------------------------------------

/// Owner-checked entry point used by handle_sex_preferences_ui_action() and the
/// character creator action bridge. Does not save; the caller persists prefs and
/// rolls back erp_preferences on save failure.
/datum/preferences/proc/handle_custom_action_ui_action(mob/user, action, list/params)
	if(!user || !parent || user.client != parent)
		return FALSE
	if(!is_custom_actions_ui_action(action))
		return FALSE
	return apply_custom_action_ui_action(action, params, user)

/// Dispatches an already owner-checked custom-action editor action. Kept
/// separate so unit tests can exercise the editor without a live client.
/datum/preferences/proc/apply_custom_action_ui_action(action, list/params, mob/user = null)
	var/list/safe_params = islist(params) ? params : list()
	switch(action)
		if(NSFW_CUSTOM_UI_SELECT_TEMPLATE)
			return select_custom_action_template(safe_params["template"])
		if(NSFW_CUSTOM_UI_SELECT_SAVED)
			return select_saved_custom_action(safe_params["action"])
		if(NSFW_CUSTOM_UI_RESET)
			return reset_custom_action_draft()
		if(NSFW_CUSTOM_UI_SET_FIELD)
			return set_custom_action_field(safe_params["field"], safe_params["value"])
		if(NSFW_CUSTOM_UI_SAVE)
			return save_custom_action_draft(user)
		if(NSFW_CUSTOM_UI_DELETE)
			return delete_custom_action(safe_params["action"], user)
		if(NSFW_CUSTOM_UI_IMPORT)
			return import_custom_actions(safe_params["text"], user)
	return FALSE
