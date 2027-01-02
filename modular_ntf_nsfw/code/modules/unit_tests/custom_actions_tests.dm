// Focused unit tests for the player-authored custom action system.
//
// Manual Fail() checks are used because this file is included through the NTF
// adult module bridge after the base test macros have been undefined (same
// convention as storage_tests.dm / scene_tests.dm).
//
// Covers: data normalization/clamping, HTML/text sanitization, templates,
// sound whitelist, placeholder substitution, export/import, erp_preferences
// persistence + sanitize roundtrip, editor save/update/reset/delete, owner
// checks, runtime can_perform/part checks, and controller resolution/menu/
// start/stop while keeping GLOB.sex_actions free of custom entries.

/datum/unit_test/ntf_custom_actions_data/Run()
	var/list/templates = nsfw_custom_get_templates()
	var/list/expected_template_ids = list("blank_partner", "blank_self", "handplay", "oral", "bodyplay", "penetration", "footplay")
	if(length(templates) != length(expected_template_ids))
		return Fail("Expected [length(expected_template_ids)] custom action templates, got [length(templates)].")
	for(var/template_id in expected_template_ids)
		var/datum/nsfw_custom_action_template/template = templates[template_id]
		if(!template)
			return Fail("Missing custom action template [template_id].")
		var/datum/nsfw_custom_action_data/draft = template.build_draft()
		if(!istype(draft) || draft.template_id != template_id || !length(draft.name))
			return Fail("Template [template_id] did not build a normalized draft.")
		if(draft.action_scope != NSFW_CUSTOM_SCOPE_PARTNER && draft.action_scope != NSFW_CUSTOM_SCOPE_SELF)
			return Fail("Template [template_id] draft had an invalid scope.")

	var/datum/nsfw_custom_action_template/handplay = templates["handplay"]
	var/datum/nsfw_custom_action_data/handplay_draft = handplay.build_draft()
	if(handplay_draft.required_user_part != NSFW_CUSTOM_PART_HANDS || handplay_draft.required_target_part != NSFW_CUSTOM_PART_ANY_GENITALS)
		return Fail("Hand Play template did not default to hands -> any genitals.")
	if(!handplay_draft.requires_free_hands || handplay_draft.target_arousal != 2 || handplay_draft.target_orgasm != 1.5)
		return Fail("Hand Play template lost its normal-content defaults.")
	var/datum/nsfw_custom_action_data/self_draft = templates["blank_self"].build_draft()
	if(self_draft.action_scope != NSFW_CUSTOM_SCOPE_SELF || self_draft.required_user_part != NSFW_CUSTOM_PART_HANDS)
		return Fail("Solo template did not default to self scope with hands.")
	var/datum/nsfw_custom_action_data/oral_draft = templates["oral"].build_draft()
	if(!oral_draft.gags_user || oral_draft.required_user_part != NSFW_CUSTOM_PART_MOUTH)
		return Fail("Oral template did not default to a gagged mouth giver.")
	var/datum/nsfw_custom_action_data/penetration_draft = templates["penetration"].build_draft()
	if(penetration_draft.required_user_part != NSFW_CUSTOM_PART_PENIS || penetration_draft.required_target_part != NSFW_CUSTOM_PART_VAGINA)
		return Fail("Penetration template did not default to penis -> vagina.")
	if(penetration_draft.active_climax_location != NSFW_CUSTOM_CLIMAX_LOCATION_INTO || penetration_draft.passive_climax_location != NSFW_CUSTOM_CLIMAX_LOCATION_SELF)
		return Fail("Penetration template lost its climax locations.")

	// Sound whitelist: known kinds pass, arbitrary asset paths are rejected.
	var/list/sound_kinds = nsfw_custom_get_sound_kinds()
	if(length(sound_kinds) != 13 || !sound_kinds["default"] || !sound_kinds["none"] || !sound_kinds["suck"] || !sound_kinds["insert"])
		return Fail("Custom action sound kind list was missing reference choices.")
	for(var/kind in list("default", "none", "suck", "slurp", "kiss", "lick", "gag", "slap", "clap", "rub", "grind", "breasts", "insert"))
		if(nsfw_custom_sanitize_sound_kind(kind) != kind)
			return Fail("Sound kind [kind] was not accepted.")
	if(nsfw_custom_sanitize_sound_kind("../../sound/evil.ogg") != "default")
		return Fail("An arbitrary asset path was accepted as a sound kind.")
	if(nsfw_custom_sanitize_sound_kind("sound/effects/rustle1.ogg") != "default")
		return Fail("A raw sound path was accepted as a sound kind.")

	// Normalization, clamping, HTML stripping and defaults.
	var/datum/nsfw_custom_action_data/data = new
	data.name = "  <b>Nice</b>  "
	data.action_scope = 99
	data.required_user_part = 999
	data.required_target_part = NSFW_CUSTOM_PART_MOUTH
	data.do_time_seconds = 99
	data.stamina_cost = -5
	data.user_arousal = 99
	data.target_pain = -2
	data.user_pain = 4
	data.target_orgasm = 3.5
	data.message_start = "<script>alert(1)</script> Hello & <b>bye</b>"
	data.message_tick = "   "
	data.sound_kind = "sound/evil.ogg"
	data.created = -1
	data.last_modified = "not a time"
	data.normalize()
	if(data.name != "Nice")
		return Fail("Name HTML/whitespace sanitation failed (got '[data.name]').")
	if(data.action_scope != NSFW_CUSTOM_SCOPE_PARTNER)
		return Fail("Invalid action scope did not fall back to Partner.")
	if(data.required_user_part != NSFW_CUSTOM_PART_NONE)
		return Fail("Invalid user part did not fall back to Unspecified.")
	if(data.required_target_part != NSFW_CUSTOM_PART_MOUTH)
		return Fail("Valid target part was not preserved.")
	if(data.do_time_seconds != NSFW_CUSTOM_ACTION_DO_TIME_MAX || data.stamina_cost != 0)
		return Fail("Do-time/stamina clamping failed.")
	if(data.user_arousal != NSFW_CUSTOM_ACTION_EFFECT_MAX || data.target_pain != 0 || data.user_pain != 4 || data.target_orgasm != 3.5)
		return Fail("Arousal/pain/orgasm clamping failed.")
	if(data.message_start != "alert(1) Hello & bye")
		return Fail("HTML message sanitation produced '[data.message_start]'.")
	if(!isnull(data.message_tick))
		return Fail("Whitespace-only message was not cleared.")
	if(data.sound_kind != "default")
		return Fail("Invalid sound kind did not fall back to default.")
	if(!isnull(data.created) || !isnull(data.last_modified))
		return Fail("Malformed timestamps were not cleared.")
	if(nsfw_custom_to_bool("0") != FALSE || nsfw_custom_to_bool("false") != FALSE || nsfw_custom_to_bool("1") != TRUE || nsfw_custom_to_bool(0) != FALSE)
		return Fail("Boolean coercion failed for common client values.")

	var/long_name = ""
	for(var/name_index in 1 to 120)
		long_name += "n"
	data.name = long_name
	var/long_message = ""
	for(var/message_index in 1 to 600)
		long_message += "m"
	data.message_start = long_message
	data.normalize()
	if(length(data.name) != NSFW_CUSTOM_ACTION_NAME_MAX_LENGTH)
		return Fail("Name was not clamped to [NSFW_CUSTOM_ACTION_NAME_MAX_LENGTH] characters (got [length(data.name)]).")
	if(length(data.message_start) != NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH)
		return Fail("Message was not clamped to [NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH] characters (got [length(data.message_start)]).")

	// IDs are generated in a safe character set and sanitized on load.
	var/generated_id = nsfw_custom_generate_id()
	if(!length(generated_id) || nsfw_custom_sanitize_id(generated_id) != generated_id)
		return Fail("Generated custom action id was not a safe id: [generated_id].")
	if(nsfw_custom_sanitize_id(" bad id! ") != "badid")
		return Fail("Custom action id sanitizer did not strip unsafe characters.")
	if(!isnull(nsfw_custom_sanitize_id("   ")))
		return Fail("Custom action id sanitizer accepted an empty id.")

	// Export/import roundtrip keeps every normalized field.
	data.id = "action_test_1"
	data.name = "Roundtrip"
	data.action_scope = NSFW_CUSTOM_SCOPE_SELF
	data.required_user_part = NSFW_CUSTOM_PART_MOUTH
	data.required_target_part = NSFW_CUSTOM_PART_ANY_GENITALS
	data.require_same_tile = TRUE
	data.require_grab = TRUE
	data.requires_free_hands = TRUE
	data.gags_user = TRUE
	data.gags_target = TRUE
	data.do_time_seconds = 4.5
	data.stamina_cost = 2.5
	data.user_arousal = 1.5
	data.target_arousal = 2.5
	data.message_finish = "{user} finishes {name}."
	data.sound_kind = "slurp"
	data.created = 1234
	data.last_modified = 5678
	data.normalize()
	var/list/exported = data.export_to_save()
	var/datum/nsfw_custom_action_data/imported = new
	if(!imported.import_from_save(exported))
		return Fail("export_to_save() data could not be imported.")
	if(imported.id != "action_test_1" || imported.name != "Roundtrip" || imported.action_scope != NSFW_CUSTOM_SCOPE_SELF)
		return Fail("Import roundtrip lost identity/scope.")
	if(imported.required_user_part != NSFW_CUSTOM_PART_MOUTH || imported.required_target_part != NSFW_CUSTOM_PART_ANY_GENITALS)
		return Fail("Import roundtrip lost required parts.")
	if(imported.do_time_seconds != 4.5 || imported.stamina_cost != 2.5 || imported.target_arousal != 2.5)
		return Fail("Import roundtrip lost numeric fields.")
	if(!imported.require_same_tile || !imported.require_grab || !imported.requires_free_hands || !imported.gags_user || !imported.gags_target)
		return Fail("Import roundtrip lost boolean flags.")
	if(imported.message_finish != "{user} finishes {name}." || imported.sound_kind != "slurp")
		return Fail("Import roundtrip lost messages/sound.")
	if(imported.created != 1234 || imported.last_modified != 5678)
		return Fail("Import roundtrip lost timestamps.")
	if(imported.import_from_save("not a list"))
		return Fail("import_from_save() accepted a non-list value.")

	// Placeholder substitution, fallback messages and HTML encoding.
	var/turf/test_turf = run_loc_floor_bottom_left
	var/turf/east_turf = get_step(test_turf, EAST)
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/partner = allocate(/mob/living/carbon/human, east_turf)
	actor.name = "Alice"
	partner.name = "Bob"
	actor.stat = CONSCIOUS
	partner.stat = CONSCIOUS
	actor.gender = MALE
	partner.gender = FEMALE
	if(!actor.sexcon || !partner.sexcon)
		return Fail("Allocated humans did not receive sex controllers.")
	actor.sexcon.force = SEX_FORCE_HIGH
	actor.sexcon.speed = SEX_SPEED_HIGH

	var/datum/nsfw_custom_action_data/render_data = new
	render_data.name = "Test Action"
	render_data.required_user_part = NSFW_CUSTOM_PART_HANDS
	render_data.required_target_part = NSFW_CUSTOM_PART_BODY
	render_data.message_tick = "{user} uses {user_their} {user_part} on {target}'s {target_part} at a {speed} pace with {force} force for {name}."
	render_data.normalize()
	var/datum/sex_action/nsfw_custom/render_action = new /datum/sex_action/nsfw_custom(render_data)
	var/rendered = render_action.get_custom_message(render_action.message_tick, actor, partner, "fallback")
	if(!findtext(rendered, "[actor]") || !findtext(rendered, "[partner]"))
		return Fail("Message placeholders did not include both participants.")
	if(!findtext(rendered, actor.p_their()) || !findtext(rendered, "hands") || !findtext(rendered, "body"))
		return Fail("Pronoun/part placeholders were not substituted: [rendered]")
	if(!findtext(rendered, "quick") || !findtext(rendered, "rough") || !findtext(rendered, "Test Action"))
		return Fail("Speed/force/name placeholders were not substituted: [rendered]")
	var/fallback_rendered = render_action.get_custom_message(null, actor, partner, "{user} fallback {name}")
	if(fallback_rendered != "Alice fallback Test Action")
		return Fail("Fallback message rendering produced '[fallback_rendered]'.")
	var/datum/nsfw_custom_action_data/amp_data = new
	amp_data.message_start = "A & B"
	amp_data.normalize()
	var/datum/sex_action/nsfw_custom/amp_action = new /datum/sex_action/nsfw_custom(amp_data)
	var/amp_rendered = amp_action.get_custom_message(amp_action.message_start, actor, partner, "fallback")
	if(amp_rendered != "A &amp; B")
		return Fail("Rendered message was not HTML-encoded (got '[amp_rendered]').")

	// Trivial scene metadata for custom actions.
	var/datum/nsfw_custom_action_data/oral_scene_data = new
	oral_scene_data.required_user_part = NSFW_CUSTOM_PART_MOUTH
	oral_scene_data.required_target_part = NSFW_CUSTOM_PART_PENIS
	oral_scene_data.normalize()
	var/datum/sex_action/nsfw_custom/oral_scene_action = new /datum/sex_action/nsfw_custom(oral_scene_data)
	if(oral_scene_action.get_scene_interaction() != SEX_SCENE_INTERACTION_ORAL)
		return Fail("Custom mouth -> penis action did not map to the oral scene interaction.")
	if(oral_scene_action.get_scene_user_role() != SEX_SCENE_ROLE_GIVER || oral_scene_action.get_scene_target_role() != SEX_SCENE_ROLE_RECEIVER)
		return Fail("Custom oral action did not map giver/receiver roles.")
	var/datum/nsfw_custom_action_data/penetration_scene_data = new
	penetration_scene_data.required_user_part = NSFW_CUSTOM_PART_PENIS
	penetration_scene_data.required_target_part = NSFW_CUSTOM_PART_VAGINA
	penetration_scene_data.normalize()
	var/datum/sex_action/nsfw_custom/penetration_scene_action = new /datum/sex_action/nsfw_custom(penetration_scene_data)
	if(penetration_scene_action.get_scene_interaction() != SEX_SCENE_INTERACTION_PENETRATION)
		return Fail("Custom penis -> vagina action did not map to the penetration scene interaction.")
	if(penetration_scene_action.get_scene_user_slot() != SEX_SCENE_SLOT_PENIS || penetration_scene_action.get_scene_target_slot() != SEX_SCENE_SLOT_VAGINA)
		return Fail("Custom penetration action did not map its body slots.")

/datum/unit_test/ntf_custom_actions_preferences/Run()
	var/datum/preferences/prefs = new
	if(length(prefs.get_saved_custom_action_data()))
		return Fail("Fresh preferences already had custom actions.")
	var/list/default_ui = prefs.sex_preferences_ui_data(null)
	var/list/default_payload = default_ui["customActions"]
	if(!islist(default_payload) || !islist(default_ui["custom"]))
		return Fail("sex_preferences_ui_data() did not expose customActions/custom.")
	if(!islist(default_payload["templates"]) || length(default_payload["templates"]) != 7)
		return Fail("Custom Actions UI payload did not list all 7 templates.")
	if(!islist(default_payload["part_options"]) || length(default_payload["part_options"]) != 12)
		return Fail("Custom Actions UI payload did not list all 12 part options.")
	if(!islist(default_payload["sound_options"]) || length(default_payload["sound_options"]) != 13)
		return Fail("Custom Actions UI payload did not list all 13 sound options.")
	if(default_payload["editor"] != null)
		return Fail("Fresh preferences should not have an editor draft.")

	// Owner check: no client/parent means UI editing is refused.
	if(prefs.handle_custom_action_ui_action(null, NSFW_CUSTOM_UI_RESET, list()))
		return Fail("Custom action UI handler accepted a null user.")

	// Create from template, edit fields, and save.
	if(!prefs.select_custom_action_template("handplay"))
		return Fail("Could not select the handplay template.")
	if(!prefs.set_custom_action_field("name", "My Handplay"))
		return Fail("Could not set the custom action name.")
	prefs.set_custom_action_field("sound_kind", "rub")
	prefs.set_custom_action_field("target_arousal", 99)
	prefs.set_custom_action_field("message_start", "<b>Hello</b> {user} & {target}")
	prefs.set_custom_action_field("require_grab", TRUE)
	if(prefs.set_custom_action_field("name", "   "))
		return Fail("Empty custom action name was accepted.")
	if(prefs.set_custom_action_field("sound_kind", "evil.ogg"))
		return Fail("Unknown custom action sound kind was accepted.")
	if(prefs.set_custom_action_field("id", "hacked"))
		return Fail("Client was allowed to set a custom action id.")
	if(prefs.set_custom_action_field("created", 1))
		return Fail("Client was allowed to set a custom action timestamp.")
	if(prefs.custom_action_editor_draft.name != "My Handplay" || prefs.custom_action_editor_draft.target_arousal != 10)
		return Fail("Editor draft did not clamp/keep the submitted fields.")
	if(prefs.custom_action_editor_draft.message_start != "Hello {user} & {target}")
		return Fail("Editor message field did not strip HTML.")
	if(!prefs.custom_action_editor_draft.require_grab)
		return Fail("Editor toggle did not apply.")
	if(!prefs.save_custom_action_draft())
		return Fail("Could not save the custom action draft.")
	var/list/saved = prefs.get_saved_custom_action_data()
	if(length(saved) != 1)
		return Fail("Save did not store exactly one custom action (got [length(saved)]).")
	var/action_id = prefs.custom_action_editor_key
	if(!length(action_id) || action_id != prefs.custom_action_editor_draft.id)
		return Fail("Saved draft did not receive/keep an id.")
	var/datum/nsfw_custom_action_data/saved_action = saved[action_id]
	if(!istype(saved_action) || saved_action.name != "My Handplay" || saved_action.sound_kind != "rub")
		return Fail("Saved action did not roundtrip through erp_preferences.")
	if(saved_action.target_arousal != 10 || !saved_action.require_grab)
		return Fail("Saved action lost clamped/boolean values.")
	if(!islist(prefs.erp_preferences["custom_actions"]) || !islist(prefs.erp_preferences["custom_actions"][action_id]))
		return Fail("Custom action was not stored in the erp_preferences custom_actions list.")
	if(prefs.custom_action_editor_mode != "custom")
		return Fail("Saving did not switch the editor to custom mode.")

	// The saved action is listed in the UI payload.
	var/list/saved_ui = prefs.sex_preferences_ui_data(null)
	var/list/saved_payload = saved_ui["customActions"]
	if(!islist(saved_payload["saved"]) || length(saved_payload["saved"]) != 1)
		return Fail("Saved custom action did not appear in the UI payload.")
	if(saved_payload["saved"][1]["id"] != action_id || saved_payload["saved"][1]["name"] != "My Handplay")
		return Fail("Saved custom action UI entry was malformed.")
	if(!islist(saved_payload["editor"]) || !saved_payload["editor"]["is_saved"] || saved_payload["editor"]["name"] != "My Handplay")
		return Fail("Editor payload did not reflect the saved draft.")

	// Update the saved action.
	prefs.set_custom_action_field("name", "Updated Handplay")
	if(!prefs.save_custom_action_draft())
		return Fail("Could not update the saved custom action.")
	saved = prefs.get_saved_custom_action_data()
	if(length(saved) != 1 || saved[action_id].name != "Updated Handplay")
		return Fail("Updating the draft did not update the existing action in place.")
	if(!prefs.custom_action_editor_draft.created)
		return Fail("Saved action did not receive a creation timestamp.")
	var/created_time = prefs.custom_action_editor_draft.created

	// Reset restores the saved state; selecting a template + reset restores defaults.
	prefs.set_custom_action_field("name", "Changed But Not Saved")
	if(!prefs.reset_custom_action_draft() || prefs.custom_action_editor_draft.name != "Updated Handplay")
		return Fail("Reset did not restore the saved action draft.")
	if(prefs.custom_action_editor_draft.created != created_time)
		return Fail("Reset lost the saved action's creation timestamp.")
	if(!prefs.select_custom_action_template("blank_self"))
		return Fail("Could not select the solo template after editing.")
	prefs.set_custom_action_field("name", "Solo Changed")
	if(!prefs.reset_custom_action_draft() || prefs.custom_action_editor_draft.name != "Solo Action")
		return Fail("Reset did not restore the selected template draft.")

	// Sanitize roundtrip preserves scalar prefs, kinks, and valid custom actions.
	prefs.sanitize_erp_preferences()
	saved = prefs.get_saved_custom_action_data()
	if(length(saved) != 1 || saved[action_id].name != "Updated Handplay")
		return Fail("sanitize_erp_preferences() dropped or changed a saved custom action.")
	prefs.ensure_erp_preferences()
	if(!islist(prefs.erp_preferences["custom_actions"]))
		return Fail("ensure_erp_preferences() dropped custom action storage.")

	// Delete the saved action. Re-select it first so the editor is pointed at the
	// action being deleted (the template reset above moved it to blank_self).
	if(!prefs.select_saved_custom_action(action_id))
		return Fail("Could not re-select the saved action before deleting it.")
	if(!prefs.delete_custom_action(action_id))
		return Fail("Could not delete the saved custom action.")
	if(length(prefs.get_saved_custom_action_data()))
		return Fail("Deleted custom action remained in storage.")
	if(prefs.custom_action_editor_draft || prefs.custom_action_editor_mode || prefs.custom_action_editor_key)
		return Fail("Deleting the edited action did not clear the editor draft.")

	// Malformed storage sanitization: HTML, bad types, missing ids, unknown fields.
	var/datum/preferences/sanitize_prefs = new
	sanitize_prefs.set_erp_pref(/datum/erp_preference/boolean/allow_gender_bender, TRUE)
	sanitize_prefs.set_kink_preference(KINK_BONDAGE, TRUE, 3, "keep me")
	sanitize_prefs.erp_preferences["custom_actions"] = list(
		"good_action" = list(
			"id" = "good_action",
			"name" = "<i>Good</i>",
			"action_scope" = 99,
			"required_user_part" = NSFW_CUSTOM_PART_PENIS,
			"required_target_part" = NSFW_CUSTOM_PART_VAGINA,
			"do_time_seconds" = 999,
			"stamina_cost" = 99,
			"user_arousal" = -5,
			"target_arousal" = 99,
			"message_start" = "<b>Hi</b>",
			"sound_kind" = "bad/path",
		),
		"bad_entry" = "not a list",
		"bad id!!" = list("name" = "Second", "action_scope" = NSFW_CUSTOM_SCOPE_SELF),
	)
	sanitize_prefs.sanitize_erp_preferences()
	var/list/cleaned_custom = sanitize_prefs.erp_preferences["custom_actions"]
	if(!islist(cleaned_custom) || length(cleaned_custom) != 2)
		return Fail("sanitize_erp_preferences() did not clean malformed custom action storage (got [islist(cleaned_custom) ? length(cleaned_custom) : "non-list"]).")
	var/list/cleaned_good = cleaned_custom["good_action"]
	if(!islist(cleaned_good) || cleaned_good["name"] != "Good" || cleaned_good["message_start"] != "Hi")
		return Fail("Malformed custom action text did not sanitize correctly.")
	if(cleaned_good["action_scope"] != NSFW_CUSTOM_SCOPE_PARTNER || cleaned_good["do_time_seconds"] != 10 || cleaned_good["stamina_cost"] != 10)
		return Fail("Malformed custom action numbers did not clamp correctly.")
	if(cleaned_good["required_user_part"] != NSFW_CUSTOM_PART_PENIS || cleaned_good["required_target_part"] != NSFW_CUSTOM_PART_VAGINA)
		return Fail("Valid custom action parts were not preserved.")
	if(cleaned_good["sound_kind"] != "default")
		return Fail("Invalid stored sound kind did not sanitize to default.")
	if(!cleaned_custom["badid"] || cleaned_custom["badid"]["name"] != "Second")
		return Fail("Unsafe storage key was not sanitized into a safe id.")
	if(cleaned_custom["bad_entry"])
		return Fail("Malformed non-list custom action entry survived sanitization.")
	if(sanitize_prefs.erp_preferences["/datum/erp_preference/boolean/allow_gender_bender"] != TRUE)
		return Fail("Sanitizing custom actions disturbed a scalar ERP preference.")
	var/list/cleaned_kinks = sanitize_prefs.erp_preferences["kinks"]
	if(!islist(cleaned_kinks) || !islist(cleaned_kinks["Bondage"]) || cleaned_kinks["Bondage"]["enabled"] != TRUE || cleaned_kinks["Bondage"]["notes"] != "keep me")
		return Fail("Sanitizing custom actions disturbed kink storage.")
	sanitize_prefs.ensure_erp_preferences()
	if(!islist(sanitize_prefs.erp_preferences["custom_actions"]) || !islist(sanitize_prefs.erp_preferences["kinks"]))
		return Fail("ensure_erp_preferences() dropped custom actions or kinks.")

	// Storage cap: excess actions are truncated by sanitize.
	var/list/too_many = list()
	for(var/index in 1 to (NSFW_CUSTOM_ACTION_MAX_COUNT + 8))
		too_many["action_[index]"] = list("name" = "Action [index]")
	sanitize_prefs.erp_preferences["custom_actions"] = too_many
	sanitize_prefs.sanitize_erp_preferences()
	if(length(sanitize_prefs.erp_preferences["custom_actions"]) != NSFW_CUSTOM_ACTION_MAX_COUNT)
		return Fail("sanitize_erp_preferences() did not cap custom actions at [NSFW_CUSTOM_ACTION_MAX_COUNT].")

	// Editor cap: adding a new action at the limit is refused.
	var/datum/preferences/cap_prefs = new
	var/list/cap_storage = cap_prefs.get_custom_action_storage()
	for(var/index in 1 to NSFW_CUSTOM_ACTION_MAX_COUNT)
		cap_storage["action_[index]"] = list("name" = "Cap [index]")
	cap_prefs.select_custom_action_template("blank_partner")
	if(cap_prefs.save_custom_action_draft())
		return Fail("Editor allowed saving a new custom action beyond the cap.")

/datum/unit_test/ntf_custom_actions_runtime/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/turf/east_turf = get_step(test_turf, EAST)
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, east_turf)
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	actor.gender = MALE
	actor.cock = "human"
	actor.cock_size = 3
	actor.testicles = "pair"
	actor.testicles_size = 2
	target.gender = FEMALE
	target.cock = null
	target.testicles = null
	target.vagina = "human"
	target.boobs = "pair"
	target.boobs_size = 3
	target.ass = "pair"
	target.ass_size = 2
	if(!actor.sexcon || !target.sexcon)
		return Fail("Allocated humans did not receive sex controllers.")

	var/datum/preferences/prefs = new
	if(!prefs.select_custom_action_template("handplay"))
		return Fail("Could not build the handplay custom action for runtime tests.")
	prefs.set_custom_action_field("name", "Test Handplay")
	prefs.set_custom_action_field("sound_kind", "none")
	prefs.set_custom_action_field("stamina_cost", 5)
	if(!prefs.save_custom_action_draft())
		return Fail("Could not save the runtime handplay action.")
	var/action_id = prefs.custom_action_editor_key
	var/action_ref = nsfw_custom_make_ref(action_id)
	if(!length(action_id) || !length(action_ref))
		return Fail("Runtime test action did not receive a usable ref.")
	if(!actor.cache_erp_preferences_from_prefs(prefs))
		return Fail("Could not cache test preferences on the actor.")

	// Per-player custom actions must never be registered in GLOB.sex_actions.
	for(var/action_type in GLOB.sex_actions)
		if(ispath(action_type, /datum/sex_action/nsfw_custom))
			return Fail("A custom action type leaked into GLOB.sex_actions.")
	if(GLOB.sex_actions[/datum/sex_action/nsfw_custom])
		return Fail("The abstract /datum/sex_action/nsfw_custom was registered as a player action.")

	// Controller ref canonicalization/resolution.
	actor.sexcon.set_target(target)
	if(actor.sexcon.canonicalize_action_ref(action_ref) != action_ref)
		return Fail("Controller did not canonicalize the custom:<id> ref.")
	if(actor.sexcon.canonicalize_action_ref(action_id) != action_ref)
		return Fail("Controller did not canonicalize a bare saved action id.")
	if(actor.sexcon.canonicalize_action_ref("custom:does_not_exist"))
		return Fail("Controller accepted an unknown custom action id.")
	var/datum/sex_action/nsfw_custom/resolved_action = actor.sexcon.resolve_action(action_ref)
	if(!istype(resolved_action, /datum/sex_action/nsfw_custom))
		return Fail("Controller did not resolve the custom ref to a runtime action.")
	if(resolved_action.custom_action_id != action_id || resolved_action.name != "Test Handplay")
		return Fail("Resolved runtime action did not carry the saved custom data.")
	if(!actor.sexcon.can_perform_action(action_ref))
		return Fail("Handplay custom action was not performable for a bare adjacent target.")

	// Anatomy/part gating: a partner with no usable genitals is unavailable.
	target.gender = NEUTER
	target.cock = null
	target.testicles = null
	target.vagina = null
	target.boobs = null
	target.ass = null
	target.ass_size = 0
	if(actor.sexcon.can_perform_action(action_ref))
		return Fail("Handplay custom action was performable on a target with no genitals.")
	if(!resolved_action.is_unavailable_due_to_parts(actor, target))
		return Fail("Missing target genitals were not reported as a parts failure.")
	target.gender = FEMALE
	target.cock = null
	target.testicles = null
	target.vagina = "human"
	target.boobs = "pair"
	target.boobs_size = 3
	target.ass = "pair"
	target.ass_size = 2

	// Runtime perform: target-side and user-side effects, stamina, messages.
	actor.sexcon.set_target(target)
	actor.sexcon.current_action = action_ref
	actor.sexcon.custom_runtime_action = null
	var/target_arousal_before = target.sexcon.arousal
	var/actor_arousal_before = actor.sexcon.arousal
	var/target_orgasm_before = target.sexcon.orgasm_progress
	var/stamina_before = actor.getStaminaLoss()
	resolved_action.on_perform(actor, target)
	if(target.sexcon.arousal <= target_arousal_before)
		return Fail("Custom action did not arouse the target.")
	if(actor.sexcon.arousal <= actor_arousal_before)
		return Fail("Custom action did not apply the configured user arousal.")
	if(target.sexcon.orgasm_progress <= target_orgasm_before)
		return Fail("Custom action did not add target orgasm progress.")
	if(actor.getStaminaLoss() <= stamina_before)
		return Fail("Custom action did not apply its configured stamina cost once per cycle.")
	actor.sexcon.current_action = null

	// Self-scope action: only the actor is a valid target; performs on self.
	if(!prefs.select_custom_action_template("blank_self"))
		return Fail("Could not build the solo custom action.")
	prefs.set_custom_action_field("name", "Self Touch")
	prefs.set_custom_action_field("sound_kind", "none")
	prefs.set_custom_action_field("stamina_cost", 0)
	prefs.set_custom_action_field("user_arousal", 1.5)
	if(!prefs.save_custom_action_draft())
		return Fail("Could not save the solo custom action.")
	var/self_id = prefs.custom_action_editor_key
	var/self_ref = nsfw_custom_make_ref(self_id)
	if(!actor.cache_erp_preferences_from_prefs(prefs))
		return Fail("Could not refresh cached preferences for the solo action.")
	actor.gender = FEMALE
	actor.cock = null
	actor.testicles = null
	actor.vagina = "human"
	actor.boobs = "pair"
	actor.boobs_size = 3
	actor.ass = "pair"
	actor.ass_size = 2
	var/datum/sex_action/nsfw_custom/self_action = actor.sexcon.resolve_action(self_ref)
	if(!istype(self_action, /datum/sex_action/nsfw_custom))
		return Fail("Solo custom action did not resolve.")
	if(!self_action.shows_on_menu(actor, actor) || self_action.shows_on_menu(actor, target))
		return Fail("Solo custom action menu visibility was not self-only.")
	if(!self_action.can_perform(actor, actor) || self_action.can_perform(actor, target))
		return Fail("Solo custom action perform check was not self-only.")
	actor.sexcon.set_target(actor)
	actor.sexcon.current_action = self_ref
	actor.sexcon.custom_runtime_action = null
	var/self_arousal_before = actor.sexcon.arousal
	self_action.on_perform(actor, actor)
	if(actor.sexcon.arousal <= self_arousal_before)
		return Fail("Solo custom action did not apply its user arousal to the actor.")
	actor.sexcon.current_action = null
	actor.sexcon.set_target(target)

	// Controller menu + start/stop with a saved custom ref. A short do_time keeps
	// the background loop brief; we stop immediately and yield so it can exit.
	actor.gender = MALE
	actor.cock = "human"
	actor.testicles = "pair"
	actor.vagina = null
	actor.boobs = null
	actor.ass = null
	actor.ass_size = 0
	if(!prefs.select_custom_action_template("blank_partner"))
		return Fail("Could not build the controller start/stop action.")
	prefs.set_custom_action_field("name", "Loop Test")
	prefs.set_custom_action_field("sound_kind", "none")
	prefs.set_custom_action_field("stamina_cost", 0)
	prefs.set_custom_action_field("do_time_seconds", 0.5)
	if(!prefs.save_custom_action_draft())
		return Fail("Could not save the controller start/stop action.")
	var/loop_id = prefs.custom_action_editor_key
	var/loop_ref = nsfw_custom_make_ref(loop_id)
	if(!actor.cache_erp_preferences_from_prefs(prefs))
		return Fail("Could not refresh cached preferences for the start/stop test.")
	actor.sexcon.set_target(target)
	actor.sexcon.current_action = null
	actor.sexcon.custom_runtime_action = null
	actor.sexcon.try_start_action(loop_ref)
	if(actor.sexcon.current_action != loop_ref)
		return Fail("try_start_action() did not set the custom action ref as current_action.")
	if(!istype(actor.sexcon.custom_runtime_action, /datum/sex_action/nsfw_custom))
		return Fail("try_start_action() did not cache a runtime custom action instance.")
	if(actor.sexcon.custom_runtime_action.custom_action_id != loop_id)
		return Fail("Cached runtime custom action had the wrong id.")
	if(actor.sexcon.resolve_action(loop_ref) != actor.sexcon.custom_runtime_action)
		return Fail("resolve_action() did not return the cached runtime instance while active.")
	if(!actor.sexcon.scene_action)
		return Fail("Starting a custom action did not register its runtime scene action.")

	var/list/menu_data = actor.sexcon.ui_data(actor)
	if(menu_data["currentAction"] != "Loop Test")
		return Fail("ui_data() did not expose the custom action's currentAction name.")
	var/found_loop_entry = FALSE
	for(var/list/action_entry in menu_data["actions"])
		if(action_entry["ref"] != loop_ref)
			continue
		found_loop_entry = TRUE
		if(!action_entry["enabled"] || !action_entry["active"] || action_entry["name"] != "Loop Test")
			return Fail("Custom action menu entry did not report its enabled/active state.")
		break
	if(!found_loop_entry)
		return Fail("Custom action was missing from the MobInteraction menu data.")

	actor.sexcon.stop_current_action()
	if(actor.sexcon.current_action != null)
		return Fail("stop_current_action() did not clear the custom action ref.")
	if(actor.sexcon.custom_runtime_action != null)
		return Fail("stop_current_action() did not clear the cached runtime instance.")
	if(actor.sexcon.scene_action != null)
		return Fail("stop_current_action() did not unregister the scene action.")
	sleep(5) // let the short action loop wake, observe current_action == null, and exit
