// /datum/preferences storage and UI payload for the ERP preference framework,
// adapted from Rivermist-Hollow-Vanderlin to NTF's savefile preferences.
// Reference paths:
//   .rivermist-ref/code/modules/client/preferences/preferences_erp.dm
//   .rivermist-ref/code/modules/client/preferences/datums/list/erp_preferences.dm
//   .rivermist-ref/modular_rmh/modular/character_creator/character_creator.dm

/datum/preferences
	/// ERP preference values keyed by "[pref_type]" strings. Values are scalar
	/// (boolean or integer) so savefile serialization never sees typepaths.
	/// The "kinks" key holds the per-character kink preference list.
	var/list/erp_preferences = list()
	/// Bumped whenever an ERP preference changes; mob caches compare it.
	var/erp_preferences_revision = 0

/// Ensures every concrete ERP preference exists in storage, migrating any
/// legacy typepath keys to canonical string keys and filling in defaults.
/// Kink storage is preserved untouched; use ensure_kink_preferences() for it.
/datum/preferences/proc/ensure_erp_preferences()
	if(!islist(erp_preferences))
		erp_preferences = list()
	for(var/pref_type in get_erp_preference_types())
		var/key = "[pref_type]"
		if(pref_type in erp_preferences)
			if(!(key in erp_preferences))
				erp_preferences[key] = erp_preferences[pref_type]
			erp_preferences -= pref_type
		if(!(key in erp_preferences) || isnull(erp_preferences[key]))
			var/datum/erp_preference/pref = new pref_type()
			erp_preferences[key] = pref.get_default_value()
	return erp_preferences

/// Normalizes stored ERP preferences and kink preferences: only known concrete
/// preference types and available kinks are kept, keyed by canonical strings,
/// with sanitized scalar values. Bumps the cache revision when anything
/// actually changed.
/datum/preferences/proc/sanitize_erp_preferences()
	if(!islist(erp_preferences))
		erp_preferences = list()
	var/list/known_types = get_erp_preference_types()
	var/list/cleaned = list()
	var/changed = FALSE
	for(var/pref_type in known_types)
		var/key = "[pref_type]"
		var/datum/erp_preference/pref = new pref_type()
		var/raw_value = pref.get_stored_value(erp_preferences)
		if(isnull(raw_value))
			raw_value = pref.get_default_value()
		var/sanitized = pref.sanitize_value(raw_value)
		cleaned[key] = sanitized
		if(!(key in erp_preferences) || erp_preferences[key] != sanitized)
			changed = TRUE

	// Kinks are stored alongside the scalar preferences under "kinks". They
	// go through the same load/save path, so sanitize them here and never drop
	// the "kinks" key when rebuilding the preference list.
	var/list/raw_kinks = erp_preferences["kinks"]
	var/list/cleaned_kinks = list()
	if(!islist(raw_kinks))
		raw_kinks = list()
		changed = TRUE
	if(islist(GLOB.available_kinks))
		for(var/kink_name in GLOB.available_kinks)
			var/datum/kink/kink = GLOB.available_kinks[kink_name]
			if(!istype(kink))
				continue
			var/list/raw_data = raw_kinks[kink.name]
			if(!islist(raw_data))
				// Accept a reference KINK_* alias as the stored key and
				// migrate it to the canonical kink name.
				for(var/alias_name in kink.aliases)
					if(islist(raw_kinks[alias_name]))
						raw_data = raw_kinks[alias_name]
						changed = TRUE
						break
			var/list/cleaned_data = get_default_kink_preference_data()
			if(islist(raw_data))
				var/raw_enabled = raw_data["enabled"]
				var/raw_intensity = raw_data["intensity"]
				var/raw_notes = raw_data["notes"]
				cleaned_data["enabled"] = sanitize_kink_enabled(raw_enabled)
				cleaned_data["intensity"] = sanitize_kink_intensity(raw_intensity)
				cleaned_data["notes"] = sanitize_kink_notes(raw_notes)
				if(length(raw_data) != length(cleaned_data) || cleaned_data["enabled"] != raw_enabled || cleaned_data["intensity"] != raw_intensity || cleaned_data["notes"] != raw_notes)
					changed = TRUE
			else
				changed = TRUE
			cleaned_kinks[kink.name] = cleaned_data
	if(length(raw_kinks) != length(cleaned_kinks))
		changed = TRUE
	cleaned["kinks"] = cleaned_kinks

	// Player-authored custom actions share the ERP load/save path under
	// "custom_actions". Preserve and sanitize them here so loading/saving kinks
	// or scalar preferences never drops the player's action library.
	var/list/raw_custom_actions = erp_preferences["custom_actions"]
	var/list/cleaned_custom_actions = nsfw_custom_sanitize_storage(raw_custom_actions)
	if(!islist(raw_custom_actions) || length(raw_custom_actions) != length(cleaned_custom_actions))
		changed = TRUE
	cleaned["custom_actions"] = cleaned_custom_actions

	// Partner notes share the ERP load/save path under "partner_notes".
	var/list/raw_partner_notes = erp_preferences["partner_notes"]
	var/list/cleaned_partner_notes = nsfw_sanitize_partner_notes(raw_partner_notes)
	if(!islist(raw_partner_notes) || length(raw_partner_notes) != length(cleaned_partner_notes))
		changed = TRUE
	cleaned["partner_notes"] = cleaned_partner_notes

	if(length(erp_preferences) != length(cleaned))
		changed = TRUE
	erp_preferences = cleaned
	if(changed)
		mark_erp_preferences_dirty()
	return erp_preferences

/// Sets one ERP preference and bumps the revision so mob caches refresh.
/// Accepts a concrete typepath or its "[type]" string key.
/datum/preferences/proc/set_erp_pref(pref_type, value)
	var/resolved = resolve_erp_preference_type(pref_type)
	if(!resolved)
		return FALSE
	var/datum/erp_preference/pref = new resolved()
	ensure_erp_preferences()
	erp_preferences -= resolved
	erp_preferences["[resolved]"] = pref.sanitize_value(value)
	mark_erp_preferences_dirty()
	return TRUE

/// Bumps the cache revision and refreshes the owning mob's ERP cache.
/datum/preferences/proc/mark_erp_preferences_dirty()
	erp_preferences_revision++
	if(!parent)
		return
	var/mob/owner = parent.mob
	if(!isliving(owner))
		return
	var/mob/living/living_owner = owner
	living_owner.invalidate_erp_preference_cache()

/// ERP preferences are editable at any time in the NTF module. The hook exists
/// so a lock can be added later without changing the UI or datum callers.
/datum/preferences/proc/get_erp_preference_edit_lock_reason(mob/user)
	return null

/// Builds the TGUI payload for the Adult Preferences area, grouped by category.
/datum/preferences/proc/get_erp_preferences_ui_data(mob/user)
	ensure_erp_preferences()
	var/lock_reason = get_erp_preference_edit_lock_reason(user)
	var/list/categories = list()
	for(var/pref_type in get_erp_preference_types())
		var/datum/erp_preference/pref = new pref_type()
		if(!categories[pref.category])
			categories[pref.category] = list()
		categories[pref.category] += list(get_erp_preference_ui_entry(pref, lock_reason))
	var/list/groups = list()
	for(var/category in list("General", "Mobs", "Antagonists"))
		if(categories[category])
			groups += list(list("category" = category, "preferences" = categories[category]))
			categories -= category
	for(var/category in categories)
		groups += list(list("category" = category, "preferences" = categories[category]))
	return groups

/// Serializes one preference into the TGUI payload shape consumed by SexPrefs.tsx.
/datum/preferences/proc/get_erp_preference_ui_entry(datum/erp_preference/pref, lock_reason = null)
	var/value = pref.get_value_from_list(erp_preferences)
	var/list/entry = list(
		"type" = "[pref.type]",
		"name" = pref.name,
		"description" = pref.description,
		"category" = pref.category,
		"kind" = pref.get_ui_kind(),
		"value" = value,
		"editable" = !lock_reason,
	)
	if(lock_reason)
		entry["lockReason"] = lock_reason
	if(istype(pref, /datum/erp_preference/bitflag))
		var/datum/erp_preference/bitflag/bitflag_pref = pref
		entry["flags"] = bitflag_pref.get_flag_ui_data(value)
	return entry

/// Applies a boolean or bitflag toggle from the TGUI. Does not save; the caller
/// snapshots storage, saves, and rolls back if the save fails.
/datum/preferences/proc/handle_erp_preference_ui_action(mob/user, action, list/params)
	if(!user || !parent || user.client != parent)
		return FALSE
	var/pref_type = resolve_erp_preference_type(params?["preference"])
	if(!pref_type)
		return FALSE
	if(action == SEXPREF_ACTION_TOGGLE_ERP_PREFERENCE)
		if(!ispath(pref_type, /datum/erp_preference/boolean))
			return FALSE
		var/datum/erp_preference/boolean/boolean_pref = new pref_type()
		var/current_bool_value = boolean_pref.get_value_from_list(ensure_erp_preferences())
		return set_erp_pref(pref_type, !current_bool_value)
	if(action == SEXPREF_ACTION_TOGGLE_ERP_FLAG)
		if(!ispath(pref_type, /datum/erp_preference/bitflag))
			return FALSE
		var/datum/erp_preference/bitflag/bitflag_pref = new pref_type()
		var/flag_bit = params?["flag"]
		if(istext(flag_bit))
			flag_bit = text2num(flag_bit)
		if(!isnum(flag_bit))
			return FALSE
		flag_bit = round(flag_bit)
		var/allowed_mask = bitflag_pref.get_allowed_flags_mask()
		if(flag_bit <= 0 || (flag_bit & allowed_mask) != flag_bit)
			return FALSE
		var/current_flag_value = bitflag_pref.get_value_from_list(ensure_erp_preferences())
		return set_erp_pref(pref_type, current_flag_value ^ flag_bit)
	return FALSE

// --- Kink preferences ---------------------------------------------------------------------------

/// Default storage for one kink entry. Reference parity: disabled, intensity 1.
/datum/preferences/proc/get_default_kink_preference_data()
	return list(
		"enabled" = FALSE,
		"intensity" = 1,
		"notes" = "",
	)

/// Ensures erp_preferences["kinks"] exists and has an entry for every available
/// kink (filling defaults for missing entries), then returns the kink list.
/datum/preferences/proc/ensure_kink_preferences()
	var/list/stored_preferences = ensure_erp_preferences()
	var/list/kink_prefs = stored_preferences["kinks"]
	if(!islist(kink_prefs))
		kink_prefs = list()
		stored_preferences["kinks"] = kink_prefs
	if(islist(GLOB.available_kinks))
		for(var/kink_name in GLOB.available_kinks)
			var/datum/kink/kink = GLOB.available_kinks[kink_name]
			if(!istype(kink))
				continue
			if(!islist(kink_prefs[kink.name]))
				kink_prefs[kink.name] = get_default_kink_preference_data()
	return kink_prefs

/// Sets one kink from the panel or a caller; a null field keeps its stored
/// value. Accepts a canonical kink name or a reference KINK_* alias. Returns
/// FALSE for an unknown kink, otherwise TRUE (and bumps the ERP revision).
/datum/preferences/proc/set_kink_preference(kink_name, enabled, intensity, notes)
	var/resolved_name = resolve_kink_name(kink_name)
	if(!resolved_name)
		return FALSE
	var/list/kink_prefs = ensure_kink_preferences()
	var/list/kink_data = kink_prefs[resolved_name]
	if(!islist(kink_data))
		kink_data = get_default_kink_preference_data()
		kink_prefs[resolved_name] = kink_data
	if(!isnull(enabled))
		kink_data["enabled"] = sanitize_kink_enabled(enabled)
	if(!isnull(intensity))
		var/level = isnum(intensity) ? intensity : (istext(intensity) ? text2num(intensity) : null)
		// Reference parity: invalid intensity values are ignored instead of
		// resetting the stored level. Valid values are rounded and clamped.
		if(isnum(level))
			kink_data["intensity"] = clamp(round(level), KINK_INTENSITY_MIN, KINK_INTENSITY_MAX)
	if(!isnull(notes))
		kink_data["notes"] = sanitize_kink_notes(notes)
	mark_erp_preferences_dirty()
	return TRUE

/// Builds the TGUI payload for the Kinks tab: one group per kink category with
/// name/description/enabled/intensity/notes for every available kink.
/datum/preferences/proc/get_kink_preferences_ui_data()
	var/list/kink_prefs = ensure_kink_preferences()
	var/list/category_map = list()
	if(islist(GLOB.available_kinks))
		for(var/kink_name in GLOB.available_kinks)
			var/datum/kink/kink = GLOB.available_kinks[kink_name]
			if(!istype(kink))
				continue
			if(!category_map[kink.category])
				category_map[kink.category] = list()
			var/list/kink_data = kink_prefs[kink.name]
			if(!islist(kink_data))
				kink_data = get_default_kink_preference_data()
			category_map[kink.category] += list(list(
				"name" = kink.name,
				"description" = kink.description,
				"enabled" = sanitize_kink_enabled(kink_data["enabled"]),
				"intensity" = sanitize_kink_intensity(kink_data["intensity"]),
				"notes" = sanitize_kink_notes(kink_data["notes"]),
			))
	var/list/categories = list()
	for(var/category in list("General", "Domination", "Submission", "Roleplay", "Fetish"))
		if(category_map[category])
			categories += list(list("name" = category, "kinks" = category_map[category]))
			category_map -= category
	for(var/category in category_map)
		categories += list(list("name" = category, "kinks" = category_map[category]))
	return categories

/// Applies a kink toggle, intensity change, or notes update from the TGUI. Does
/// not save; the caller snapshots storage, saves, and rolls back on failure.
/datum/preferences/proc/handle_erp_kink_ui_action(mob/user, action, list/params)
	if(!user || !parent || user.client != parent)
		return FALSE
	var/kink_name = params?["kink"]
	if(!istext(kink_name))
		kink_name = params?["kink_name"]
	var/resolved_name = resolve_kink_name(kink_name)
	if(!resolved_name)
		return FALSE
	var/list/kink_prefs = ensure_kink_preferences()
	var/list/kink_data = kink_prefs[resolved_name]
	if(!islist(kink_data))
		kink_data = get_default_kink_preference_data()
		kink_prefs[resolved_name] = kink_data
	switch(action)
		if(SEXPREF_ACTION_TOGGLE_KINK)
			return set_kink_preference(resolved_name, !sanitize_kink_enabled(kink_data["enabled"]), null, null)
		if(SEXPREF_ACTION_SET_KINK_INTENSITY)
			var/raw_intensity = params?["intensity"]
			var/level = isnum(raw_intensity) ? raw_intensity : (istext(raw_intensity) ? text2num(raw_intensity) : null)
			if(!isnum(level))
				return FALSE
			return set_kink_preference(resolved_name, null, clamp(round(level), KINK_INTENSITY_MIN, KINK_INTENSITY_MAX), null)
		if(SEXPREF_ACTION_SET_KINK_NOTES)
			var/new_notes = params?["notes"]
			if(!istext(new_notes))
				return FALSE
			return set_kink_preference(resolved_name, null, null, new_notes)
	return FALSE

/// NTF equivalent of the reference /datum/preferences/apply_character_kinks().
/// Caches this preferences datum's ERP/kink list on the spawned character so
/// mob.has_kink() works immediately (including clientless bodies and preview
/// mannequins), then applies enabled kinks through apply_kink() for future
/// kinks that define behaviour. NTF's 12 ported kinks are metadata-only and
/// read their enabled/intensity/notes through has_kink(), so no per-character
/// copy is required for them; the copies mirror the reference structure.
/datum/preferences/proc/apply_character_kinks(mob/living/carbon/human/character)
	if(QDELETED(character))
		return FALSE
	sanitize_erp_preferences()
	var/list/stored_preferences = ensure_erp_preferences()
	var/list/kink_prefs = stored_preferences["kinks"]
	if(!islist(kink_prefs))
		return FALSE
	character.cache_erp_preferences_from_prefs(src)
	for(var/kink_name in kink_prefs)
		var/list/kink_data = kink_prefs[kink_name]
		if(!islist(kink_data) || sanitize_kink_enabled(kink_data["enabled"]) != TRUE)
			continue
		var/datum/kink/kink = GLOB.available_kinks[kink_name]
		if(!istype(kink))
			continue
		var/datum/kink/character_kink = new kink.type()
		character_kink.enabled = TRUE
		character_kink.intensity = sanitize_kink_intensity(kink_data["intensity"])
		character_kink.notes = sanitize_kink_notes(kink_data["notes"])
		LAZYADD(character_kink.tracked_mobs, character)
		character_kink.apply_kink(character)
	return TRUE
