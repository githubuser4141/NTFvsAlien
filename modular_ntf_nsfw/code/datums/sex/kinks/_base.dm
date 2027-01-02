// Kink definition framework, adapted from Rivermist-Hollow-Vanderlin.
// Reference paths:
//   .rivermist-ref/code/datums/sex/kinks/_base.dm
//   .rivermist-ref/code/datums/sex/kinks/*.dm
//   .rivermist-ref/code/datums/sex/sex_procs.dm (has_kink)
//
// Kinks are stored per character inside /datum/preferences.erp_preferences
// under the "kinks" list; see modular_ntf_nsfw/code/modules/client/erp_preferences.dm.
// This file only defines the kink metadata/behaviour datums and the lookup
// helpers. NTF has no stress or multi-participant scene system yet, so kink
// processing hooks exist for future ports but no default kink starts processing.

GLOBAL_LIST_INIT(available_kinks, generate_kink_list())

/datum/kink
	/// Typepath of the abstract base of this kink hierarchy. A kink whose
	/// abstract_type equals its own typepath is abstract and skipped during
	/// discovery; concrete kinks inherit this parent value.
	var/abstract_type = /datum/kink
	var/name = "Unknown Kink"
	var/description = "No description available."
	var/category = "General"
	/// Display intensity metadata from the reference kink definition (1-5).
	var/intensity = 1
	var/enabled = TRUE
	var/notes = ""
	var/kink_flags = NONE
	var/list/tracked_mobs
	/// Alternate names accepted by resolve_kink_name()/has_kink(). A few
	/// reference KINK_* constants do not match their kink's display name.
	var/list/aliases = list()

/datum/kink/New(kink_name, kink_desc, kink_category, kink_intensity)
	if(kink_name)
		name = kink_name
	if(kink_desc)
		description = kink_desc
	if(kink_category)
		category = kink_category
	if(kink_intensity)
		intensity = clamp(kink_intensity, KINK_INTENSITY_MIN, KINK_INTENSITY_MAX)
	if(kink_flags & KINK_PROCESS)
		START_PROCESSING(SSobj, src)

/datum/kink/process()
	if(!length(tracked_mobs))
		return
	for(var/mob/living/tracked_mob as anything in tracked_mobs)
		if(QDELETED(tracked_mob))
			continue
		// NTF has no multi-participant sex_scene yet; an active sexcon action
		// is the closest equivalent to being in a scene.
		if(!tracked_mob.sexcon || !tracked_mob.sexcon.current_action)
			continue
		on_process(tracked_mob)

/datum/kink/proc/apply_kink(mob/target)
	return

/datum/kink/proc/on_process(mob/living/target)
	return

/// Builds GLOB.available_kinks: canonical kink name -> kink datum instance.
/proc/generate_kink_list()
	var/list/kinks = list()
	for(var/kink_type in subtypesof(/datum/kink))
		var/datum/kink/kink_prototype = kink_type
		if(initial(kink_prototype.abstract_type) == kink_type)
			continue
		var/datum/kink/kink = new kink_type
		kinks[kink.name] = kink
	return kinks

/// Coerces a stored or submitted kink "enabled" value to TRUE/FALSE.
/proc/sanitize_kink_enabled(value)
	if(istext(value))
		value = text2num(value)
	if(!isnum(value))
		return FALSE
	return value ? TRUE : FALSE

/// Clamps a stored or submitted kink intensity to 1-5. Invalid or missing
/// values fall back to the default intensity (1).
/proc/sanitize_kink_intensity(value)
	var/level = isnum(value) ? value : (istext(value) ? text2num(value) : null)
	if(!isnum(level))
		return KINK_INTENSITY_MIN
	return clamp(round(level), KINK_INTENSITY_MIN, KINK_INTENSITY_MAX)

/// Strips simple HTML and limits kink notes to KINK_NOTES_MAX_LENGTH, matching
/// the reference sanitizer. Non-text stored values become an empty string.
/proc/sanitize_kink_notes(value)
	if(!istext(value))
		return ""
	return trim(STRIP_HTML_SIMPLE("[value]", KINK_NOTES_MAX_LENGTH))

/// Resolves a canonical kink name or a reference KINK_* alias to the canonical
/// kink name, or null when the name is unknown.
/proc/resolve_kink_name(kink_name)
	if(!istext(kink_name) || !length(kink_name) || !islist(GLOB.available_kinks))
		return null
	if(GLOB.available_kinks[kink_name])
		return kink_name
	for(var/canonical_name in GLOB.available_kinks)
		var/datum/kink/kink = GLOB.available_kinks[canonical_name]
		if(istype(kink) && (kink_name in kink.aliases))
			return canonical_name
	return null
