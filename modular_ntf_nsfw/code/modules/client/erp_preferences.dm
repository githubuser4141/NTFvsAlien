// /datum/preferences storage and UI payload for the ERP preference framework,
// adapted from Rivermist-Hollow-Vanderlin to NTF's savefile preferences.
// Reference paths:
//   .rivermist-ref/code/modules/client/preferences/preferences_erp.dm
//   .rivermist-ref/code/modules/client/preferences/datums/list/erp_preferences.dm
//   .rivermist-ref/modular_rmh/modular/character_creator/character_creator.dm

/datum/preferences
	/// ERP preference values keyed by "[pref_type]" strings. Values are scalar
	/// (boolean or integer) so savefile serialization never sees typepaths.
	var/list/erp_preferences = list()
	/// Bumped whenever an ERP preference changes; mob caches compare it.
	var/erp_preferences_revision = 0

/// Ensures every concrete ERP preference exists in storage, migrating any
/// legacy typepath keys to canonical string keys and filling in defaults.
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

/// Normalizes stored ERP preferences: only known concrete preference types are
/// kept, keyed by "[type]" strings, with sanitized scalar values. Marks the
/// cache revision dirty when anything actually changed.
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
	if(length(erp_preferences) != length(cleaned))
		changed = TRUE
	else
		for(var/existing_key in erp_preferences)
			if(!(existing_key in cleaned))
				changed = TRUE
				break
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
	for(var/category in list("General", "Mobs"))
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
