// Player-authored custom actions: data model, templates, sanitization and
// preference storage. Ported from Rivermist-Hollow-Vanderlin for NTF.
//
// Reference:
//   .rivermist-ref/code/datums/sex/custom_actions.dm
//   .rivermist-ref/code/datums/sex/sex_scene_controller_custom_actions.dm
//
// Design notes:
//   * Types are namespaced under /datum/nsfw_custom_action_* and
//     /datum/sex_action/nsfw_custom so they cannot collide with base/NTF
//     typepaths or leak per-player entries into GLOB.sex_actions.
//   * Per-character custom actions live in
//     erp_preferences["custom_actions"] as id -> serialized dict and use the
//     existing prefs load/save/cache path.
//   * Stored text is plain text: HTML is decoded/stripped, control characters
//     removed and lengths clamped. The runtime HTML-encodes again before
//     substituting placeholders.
//   * Sound choices resolve only to existing module/base clips.
//   * No save_manager, remote contexts, arbitrary proc/asset paths or stress
//     hooks are used; these are normal adult roleplay actions.

#define NSFW_CUSTOM_ACTION_PREFIX "custom:"
#define NSFW_CUSTOM_ACTION_MAX_COUNT 32
#define NSFW_CUSTOM_ACTION_NAME_MAX_LENGTH 64
#define NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH 400
#define NSFW_CUSTOM_ACTION_ID_MAX_LENGTH 64
#define NSFW_CUSTOM_ACTION_DO_TIME_MIN 0.5
#define NSFW_CUSTOM_ACTION_DO_TIME_MAX 10
#define NSFW_CUSTOM_ACTION_STAMINA_MAX 10
#define NSFW_CUSTOM_ACTION_EFFECT_MAX 10

#define NSFW_CUSTOM_SCOPE_PARTNER 1
#define NSFW_CUSTOM_SCOPE_SELF 2

#define NSFW_CUSTOM_PART_NONE 0
#define NSFW_CUSTOM_PART_MOUTH 1
#define NSFW_CUSTOM_PART_PENIS 2
#define NSFW_CUSTOM_PART_VAGINA 3
#define NSFW_CUSTOM_PART_ANUS 4
#define NSFW_CUSTOM_PART_BREASTS 5
#define NSFW_CUSTOM_PART_TESTICLES 6
#define NSFW_CUSTOM_PART_HANDS 7
#define NSFW_CUSTOM_PART_FEET 8
#define NSFW_CUSTOM_PART_THIGHS 9
#define NSFW_CUSTOM_PART_BODY 10
#define NSFW_CUSTOM_PART_ANY_GENITALS 11

#define NSFW_CUSTOM_CLIMAX_LOCATION_ONTO "onto"
#define NSFW_CUSTOM_CLIMAX_LOCATION_INTO "into"
#define NSFW_CUSTOM_CLIMAX_LOCATION_ORAL "oral"
#define NSFW_CUSTOM_CLIMAX_LOCATION_SELF "self"

/// Build order for the built-in templates and validation of saved template ids.
/proc/nsfw_custom_template_order()
	return list("blank_partner", "blank_self", "handplay", "oral", "bodyplay", "penetration", "footplay")

/// Sound choices for custom actions: saved kind -> editor label, in picker order.
/proc/nsfw_custom_build_sound_kinds()
	return list(
		"default" = "Default",
		"none" = "None",
		"suck" = "Suck",
		"slurp" = "Slurp",
		"kiss" = "Kiss",
		"lick" = "Lick",
		"gag" = "Gag",
		"slap" = "Slap",
		"clap" = "Clap",
		"rub" = "Rub",
		"grind" = "Grind",
		"breasts" = "Breasts",
		"insert" = "Insert",
	)

GLOBAL_LIST_INIT(nsfw_custom_action_sound_kinds, nsfw_custom_build_sound_kinds())

/proc/nsfw_custom_get_sound_kinds()
	if(!islist(GLOB.nsfw_custom_action_sound_kinds))
		GLOB.nsfw_custom_action_sound_kinds = nsfw_custom_build_sound_kinds()
	return GLOB.nsfw_custom_action_sound_kinds

/proc/nsfw_custom_is_valid_template_id(value)
	return istext(value) && (value in nsfw_custom_template_order())

// --- Templates -----------------------------------------------------------------------------------

/datum/nsfw_custom_action_template
	/// Typepath marking this hierarchy's abstract base; concrete templates
	/// inherit this value so discovery can skip the base itself.
	var/abstract_type = /datum/nsfw_custom_action_template
	var/template_id = null
	var/template_name = "Custom Action"
	var/template_summary = "Start from a blank draft."

/datum/nsfw_custom_action_template/proc/build_draft()
	var/datum/nsfw_custom_action_data/draft = new
	draft.template_id = template_id
	draft.name = template_name
	apply_to(draft)
	draft.normalize()
	return draft

/datum/nsfw_custom_action_template/proc/apply_to(datum/nsfw_custom_action_data/draft)
	return

/datum/nsfw_custom_action_template/blank_partner
	template_id = "blank_partner"
	template_name = "Partner Action"
	template_summary = "A clean slate for actions aimed at another participant."

/datum/nsfw_custom_action_template/blank_partner/apply_to(datum/nsfw_custom_action_data/draft)
	draft.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	draft.required_user_part = NSFW_CUSTOM_PART_HANDS
	draft.required_target_part = NSFW_CUSTOM_PART_BODY
	draft.requires_free_hands = TRUE
	draft.message_start = "{user} starts {name} with {target}."
	draft.message_tick = "{user} keeps {name} going."
	draft.message_finish = "{user} stops {name}."

/datum/nsfw_custom_action_template/blank_self
	template_id = "blank_self"
	template_name = "Solo Action"
	template_summary = "A clean slate for actions you perform on yourself."

/datum/nsfw_custom_action_template/blank_self/apply_to(datum/nsfw_custom_action_data/draft)
	draft.action_scope = NSFW_CUSTOM_SCOPE_SELF
	draft.required_user_part = NSFW_CUSTOM_PART_HANDS
	draft.required_target_part = NSFW_CUSTOM_PART_ANY_GENITALS
	draft.requires_free_hands = TRUE
	draft.message_start = "{user} starts {name}."
	draft.message_tick = "{user} keeps {name} going."
	draft.message_finish = "{user} stops {name}."

/datum/nsfw_custom_action_template/handplay
	template_id = "handplay"
	template_name = "Hand Play"
	template_summary = "Hands on a partner's sensitive parts."

/datum/nsfw_custom_action_template/handplay/apply_to(datum/nsfw_custom_action_data/draft)
	draft.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	draft.required_user_part = NSFW_CUSTOM_PART_HANDS
	draft.required_target_part = NSFW_CUSTOM_PART_ANY_GENITALS
	draft.requires_free_hands = TRUE
	draft.target_arousal = 2
	draft.target_orgasm = 1.5
	draft.user_arousal = 0.6
	draft.user_orgasm = 0.25
	draft.message_start = "{user} starts working {target}'s {target_part} with {user_their} hands."
	draft.message_tick = "{user} keeps teasing {target}'s {target_part} with {force} strokes."
	draft.message_finish = "{user} lets go of {target}'s {target_part}."

/datum/nsfw_custom_action_template/oral
	template_id = "oral"
	template_name = "Oral Play"
	template_summary = "Mouth on a partner's genitals."

/datum/nsfw_custom_action_template/oral/apply_to(datum/nsfw_custom_action_data/draft)
	draft.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	draft.required_user_part = NSFW_CUSTOM_PART_MOUTH
	draft.required_target_part = NSFW_CUSTOM_PART_ANY_GENITALS
	draft.gags_user = TRUE
	draft.target_arousal = 2.2
	draft.target_orgasm = 2
	draft.user_arousal = 1
	draft.user_orgasm = 0.25
	draft.message_start = "{user} lowers {user_their} mouth onto {target}'s {target_part}."
	draft.message_tick = "{user} keeps pleasuring {target}'s {target_part} with {user_their} mouth."
	draft.message_finish = "{user} lifts {user_their} mouth away from {target}."
	draft.active_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_SELF
	draft.passive_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_ORAL

/datum/nsfw_custom_action_template/bodyplay
	template_id = "bodyplay"
	template_name = "Body Play"
	template_summary = "Broad touching, rubbing, or teasing across the body."

/datum/nsfw_custom_action_template/bodyplay/apply_to(datum/nsfw_custom_action_data/draft)
	draft.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	draft.required_user_part = NSFW_CUSTOM_PART_HANDS
	draft.required_target_part = NSFW_CUSTOM_PART_BODY
	draft.requires_free_hands = TRUE
	draft.target_arousal = 0.8
	draft.target_orgasm = 0.6
	draft.user_arousal = 0.4
	draft.message_start = "{user} starts running {user_their} hands over {target}'s body."
	draft.message_tick = "{user} keeps tracing {target}'s body with {force} touches."
	draft.message_finish = "{user} eases {user_their} hands away from {target}."

/datum/nsfw_custom_action_template/penetration
	template_id = "penetration"
	template_name = "Penetration"
	template_summary = "A penis-focused thrusting template."

/datum/nsfw_custom_action_template/penetration/apply_to(datum/nsfw_custom_action_data/draft)
	draft.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	draft.required_user_part = NSFW_CUSTOM_PART_PENIS
	draft.required_target_part = NSFW_CUSTOM_PART_VAGINA
	draft.target_arousal = 2.5
	draft.target_orgasm = 2.2
	draft.user_arousal = 1.5
	draft.user_orgasm = 1.2
	draft.message_start = "{user} presses {user_their} {user_part} against {target}'s {target_part}."
	draft.message_tick = "{user} keeps thrusting into {target} at a {speed} pace."
	draft.message_finish = "{user} pulls back and stops {name}."
	draft.active_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_INTO
	draft.passive_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_SELF

/datum/nsfw_custom_action_template/footplay
	template_id = "footplay"
	template_name = "Foot Play"
	template_summary = "Feet teasing or stimulating a partner."

/datum/nsfw_custom_action_template/footplay/apply_to(datum/nsfw_custom_action_data/draft)
	draft.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	draft.required_user_part = NSFW_CUSTOM_PART_FEET
	draft.required_target_part = NSFW_CUSTOM_PART_ANY_GENITALS
	draft.target_arousal = 1.5
	draft.target_orgasm = 1.2
	draft.user_arousal = 0.5
	draft.message_start = "{user} hooks {user_their} feet around {target}'s {target_part}."
	draft.message_tick = "{user} keeps teasing {target}'s {target_part} with slow, deliberate footwork."
	draft.message_finish = "{user} slips {user_their} feet away from {target}."

GLOBAL_LIST_INIT(nsfw_custom_action_templates, nsfw_custom_build_templates())

/proc/nsfw_custom_build_templates()
	. = list()
	for(var/template_type in subtypesof(/datum/nsfw_custom_action_template))
		var/datum/nsfw_custom_action_template/template_prototype = template_type
		if(initial(template_prototype.abstract_type) == template_type)
			continue
		var/datum/nsfw_custom_action_template/template = new template_type()
		if(!length(template.template_id))
			continue
		.[template.template_id] = template
	return .

/proc/nsfw_custom_get_templates()
	if(!islist(GLOB.nsfw_custom_action_templates))
		GLOB.nsfw_custom_action_templates = nsfw_custom_build_templates()
	return GLOB.nsfw_custom_action_templates

// --- Data datum ----------------------------------------------------------------------------------

/datum/nsfw_custom_action_data
	var/id = null
	var/template_id = null
	var/name = "Custom Action"
	var/action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	var/required_user_part = NSFW_CUSTOM_PART_HANDS
	var/required_target_part = NSFW_CUSTOM_PART_BODY
	var/require_same_tile = FALSE
	var/require_grab = FALSE
	var/requires_free_hands = FALSE
	var/gags_user = FALSE
	var/gags_target = FALSE
	var/do_time_seconds = 3.3
	var/stamina_cost = 0.5
	var/user_arousal = 0
	var/user_pain = 0
	var/user_orgasm = 0
	var/target_arousal = 0
	var/target_pain = 0
	var/target_orgasm = 0
	var/message_start = null
	var/message_tick = null
	var/message_finish = null
	var/message_climax_active = null
	var/message_climax_passive = null
	var/active_climax_location = null
	var/passive_climax_location = null
	/// Key in GLOB.nsfw_custom_action_sound_kinds.
	var/sound_kind = "default"
	var/created = null
	var/last_modified = null

/datum/nsfw_custom_action_data/proc/copy()
	var/datum/nsfw_custom_action_data/copy = new
	copy.id = id
	copy.template_id = template_id
	copy.name = name
	copy.action_scope = action_scope
	copy.required_user_part = required_user_part
	copy.required_target_part = required_target_part
	copy.require_same_tile = require_same_tile
	copy.require_grab = require_grab
	copy.requires_free_hands = requires_free_hands
	copy.gags_user = gags_user
	copy.gags_target = gags_target
	copy.do_time_seconds = do_time_seconds
	copy.stamina_cost = stamina_cost
	copy.user_arousal = user_arousal
	copy.user_pain = user_pain
	copy.user_orgasm = user_orgasm
	copy.target_arousal = target_arousal
	copy.target_pain = target_pain
	copy.target_orgasm = target_orgasm
	copy.message_start = message_start
	copy.message_tick = message_tick
	copy.message_finish = message_finish
	copy.message_climax_active = message_climax_active
	copy.message_climax_passive = message_climax_passive
	copy.active_climax_location = active_climax_location
	copy.passive_climax_location = passive_climax_location
	copy.sound_kind = sound_kind
	copy.created = created
	copy.last_modified = last_modified
	return copy

/// Normalizes and clamps every field. Safe to call on raw or client-supplied data.
/datum/nsfw_custom_action_data/proc/normalize()
	id = nsfw_custom_sanitize_id(id)
	template_id = nsfw_custom_sanitize_template_id(template_id)
	name = nsfw_custom_sanitize_text(name, NSFW_CUSTOM_ACTION_NAME_MAX_LENGTH)
	if(!length(name))
		name = "Custom Action"

	action_scope = nsfw_custom_sanitize_scope(action_scope)
	required_user_part = nsfw_custom_sanitize_part(required_user_part)
	required_target_part = nsfw_custom_sanitize_part(required_target_part)
	require_same_tile = nsfw_custom_to_bool(require_same_tile)
	require_grab = nsfw_custom_to_bool(require_grab)
	requires_free_hands = nsfw_custom_to_bool(requires_free_hands)
	gags_user = nsfw_custom_to_bool(gags_user)
	gags_target = nsfw_custom_to_bool(gags_target)
	do_time_seconds = clamp(nsfw_custom_text2num(do_time_seconds, 3.3), NSFW_CUSTOM_ACTION_DO_TIME_MIN, NSFW_CUSTOM_ACTION_DO_TIME_MAX)
	stamina_cost = clamp(nsfw_custom_text2num(stamina_cost, 0.5), 0, NSFW_CUSTOM_ACTION_STAMINA_MAX)
	user_arousal = clamp(nsfw_custom_text2num(user_arousal, 0), 0, NSFW_CUSTOM_ACTION_EFFECT_MAX)
	user_pain = clamp(nsfw_custom_text2num(user_pain, 0), 0, NSFW_CUSTOM_ACTION_EFFECT_MAX)
	user_orgasm = clamp(nsfw_custom_text2num(user_orgasm, 0), 0, NSFW_CUSTOM_ACTION_EFFECT_MAX)
	target_arousal = clamp(nsfw_custom_text2num(target_arousal, 0), 0, NSFW_CUSTOM_ACTION_EFFECT_MAX)
	target_pain = clamp(nsfw_custom_text2num(target_pain, 0), 0, NSFW_CUSTOM_ACTION_EFFECT_MAX)
	target_orgasm = clamp(nsfw_custom_text2num(target_orgasm, 0), 0, NSFW_CUSTOM_ACTION_EFFECT_MAX)
	message_start = nsfw_custom_sanitize_text(message_start, NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH)
	message_tick = nsfw_custom_sanitize_text(message_tick, NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH)
	message_finish = nsfw_custom_sanitize_text(message_finish, NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH)
	message_climax_active = nsfw_custom_sanitize_text(message_climax_active, NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH)
	message_climax_passive = nsfw_custom_sanitize_text(message_climax_passive, NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH)
	active_climax_location = nsfw_custom_sanitize_climax_location(active_climax_location)
	passive_climax_location = nsfw_custom_sanitize_climax_location(passive_climax_location)
	sound_kind = nsfw_custom_sanitize_sound_kind(sound_kind)
	created = nsfw_custom_sanitize_timestamp(created)
	last_modified = nsfw_custom_sanitize_timestamp(last_modified)

/// Serializes into the savefile-safe dict stored under erp_preferences["custom_actions"].
/datum/nsfw_custom_action_data/proc/export_to_save()
	normalize()
	return list(
		"id" = id,
		"template_id" = template_id,
		"name" = name,
		"action_scope" = action_scope,
		"required_user_part" = required_user_part,
		"required_target_part" = required_target_part,
		"require_same_tile" = require_same_tile,
		"require_grab" = require_grab,
		"requires_free_hands" = requires_free_hands,
		"gags_user" = gags_user,
		"gags_target" = gags_target,
		"do_time_seconds" = do_time_seconds,
		"stamina_cost" = stamina_cost,
		"user_arousal" = user_arousal,
		"user_pain" = user_pain,
		"user_orgasm" = user_orgasm,
		"target_arousal" = target_arousal,
		"target_pain" = target_pain,
		"target_orgasm" = target_orgasm,
		"message_start" = message_start,
		"message_tick" = message_tick,
		"message_finish" = message_finish,
		"message_climax_active" = message_climax_active,
		"message_climax_passive" = message_climax_passive,
		"active_climax_location" = active_climax_location,
		"passive_climax_location" = passive_climax_location,
		"sound_kind" = sound_kind,
		"created" = created,
		"last_modified" = last_modified,
	)

/// Loads a savefile-safe dict. [fallback_id] is the storage key, used when the
/// serialized dict has no id of its own. Every value is normalized afterwards.
/datum/nsfw_custom_action_data/proc/import_from_save(list/data, fallback_id = null)
	if(!islist(data))
		return FALSE
	var/raw_id = data["id"]
	if(isnull(raw_id) || !length("[raw_id]"))
		raw_id = fallback_id
	id = raw_id
	template_id = data["template_id"]
	name = data["name"]
	action_scope = data["action_scope"]
	required_user_part = data["required_user_part"]
	required_target_part = data["required_target_part"]
	require_same_tile = data["require_same_tile"]
	require_grab = data["require_grab"]
	requires_free_hands = data["requires_free_hands"]
	gags_user = data["gags_user"]
	gags_target = data["gags_target"]
	do_time_seconds = data["do_time_seconds"]
	stamina_cost = data["stamina_cost"]
	user_arousal = data["user_arousal"]
	user_pain = data["user_pain"]
	user_orgasm = data["user_orgasm"]
	target_arousal = data["target_arousal"]
	target_pain = data["target_pain"]
	target_orgasm = data["target_orgasm"]
	message_start = data["message_start"]
	message_tick = data["message_tick"]
	message_finish = data["message_finish"]
	message_climax_active = data["message_climax_active"]
	message_climax_passive = data["message_climax_passive"]
	active_climax_location = data["active_climax_location"]
	passive_climax_location = data["passive_climax_location"]
	sound_kind = data["sound_kind"]
	created = data["created"]
	last_modified = data["last_modified"]
	normalize()
	return TRUE

// --- Sanitizers and labels -----------------------------------------------------------------------

/proc/nsfw_custom_text2num(value, fallback = 0)
	if(isnum(value))
		return value
	if(isnull(value))
		return fallback
	var/number = text2num("[value]")
	if(isnull(number))
		return fallback
	return number

/proc/nsfw_custom_to_bool(value)
	if(isnum(value))
		return value ? TRUE : FALSE
	if(istext(value))
		var/text = lowertext(trim(value))
		if(text in list("", "0", "false", "no", "off"))
			return FALSE
		return TRUE
	return value ? TRUE : FALSE

/// Plain-text sanitizer: decodes entities, removes HTML tags and angle brackets,
/// strips control characters, trims and clamps length. Returns null when empty.
/proc/nsfw_custom_sanitize_text(value, max_length = NSFW_CUSTOM_ACTION_MESSAGE_MAX_LENGTH)
	if(isnull(value))
		return null
	var/text = "[value]"
	if(!length(text))
		return null
	// Decode first so entity-encoded tags are also removed; stored text is plain
	// text and the runtime HTML-encodes it again when substituting placeholders.
	text = html_decode(text)
	var/static/regex/html_tag = regex(@"<[^>]*>", "g")
	text = html_tag.Replace(text, "")
	text = GLOB.angular_brackets.Replace(text, "")
	var/static/regex/control_chars = regex(@"[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]", "g")
	text = control_chars.Replace(text, "")
	text = trim(text)
	if(!length(text))
		return null
	if(length(text) > max_length)
		text = copytext(text, 1, max_length + 1)
	text = trim(text)
	if(!length(text))
		return null
	return text

/proc/nsfw_custom_sanitize_scope(value)
	var/scope = round(nsfw_custom_text2num(value, NSFW_CUSTOM_SCOPE_PARTNER))
	if(scope == NSFW_CUSTOM_SCOPE_SELF)
		return NSFW_CUSTOM_SCOPE_SELF
	return NSFW_CUSTOM_SCOPE_PARTNER

/proc/nsfw_custom_sanitize_part(value)
	var/part = round(nsfw_custom_text2num(value, NSFW_CUSTOM_PART_NONE))
	switch(part)
		if(NSFW_CUSTOM_PART_NONE, NSFW_CUSTOM_PART_MOUTH, NSFW_CUSTOM_PART_PENIS, NSFW_CUSTOM_PART_VAGINA, NSFW_CUSTOM_PART_ANUS, NSFW_CUSTOM_PART_BREASTS, NSFW_CUSTOM_PART_TESTICLES, NSFW_CUSTOM_PART_HANDS, NSFW_CUSTOM_PART_FEET, NSFW_CUSTOM_PART_THIGHS, NSFW_CUSTOM_PART_BODY, NSFW_CUSTOM_PART_ANY_GENITALS)
			return part
	return NSFW_CUSTOM_PART_NONE

/proc/nsfw_custom_sanitize_climax_location(location)
	if(isnull(location))
		return null
	var/text = lowertext(trim("[location]"))
	if(text in list(NSFW_CUSTOM_CLIMAX_LOCATION_ONTO, NSFW_CUSTOM_CLIMAX_LOCATION_INTO, NSFW_CUSTOM_CLIMAX_LOCATION_ORAL, NSFW_CUSTOM_CLIMAX_LOCATION_SELF))
		return text
	return null

/// The saved sound choice when it is a known one, "default" for anything else.
/proc/nsfw_custom_sanitize_sound_kind(kind)
	var/list/sound_kinds = nsfw_custom_get_sound_kinds()
	if(istext(kind) && (kind in sound_kinds))
		return kind
	return "default"

/proc/nsfw_custom_sanitize_template_id(value)
	if(nsfw_custom_is_valid_template_id(value))
		return value
	return null

/proc/nsfw_custom_sanitize_id(value)
	if(isnull(value))
		return null
	var/text = trim("[value]")
	if(!length(text))
		return null
	text = html_decode(text)
	var/static/regex/bad_chars = regex(@"[^A-Za-z0-9_-]", "g")
	text = bad_chars.Replace(text, "")
	if(length(text) > NSFW_CUSTOM_ACTION_ID_MAX_LENGTH)
		text = copytext(text, 1, NSFW_CUSTOM_ACTION_ID_MAX_LENGTH + 1)
	if(!length(text))
		return null
	return text

/proc/nsfw_custom_sanitize_timestamp(value)
	if(isnum(value))
		return value >= 0 ? value : null
	if(istext(value))
		var/number = text2num(value)
		if(!isnull(number) && number >= 0)
			return number
	return null

/proc/nsfw_custom_generate_id()
	// world.realtime can stringify in scientific notation (e.g. 8.5e+09) and
	// world.time can be fractional (e.g. 203.5) on half-decisecond tick lags.
	// Round both to an integer so generated ids always pass sanitize_id().
	// Callers retry on the unlikely collision.
	return "custom_[round(world.time)]_[rand(100000, 999999)]"

/proc/nsfw_custom_make_ref(action_id)
	if(isnull(action_id) || !length("[action_id]"))
		return null
	return "[NSFW_CUSTOM_ACTION_PREFIX][action_id]"

/proc/nsfw_custom_is_action_ref(action_ref)
	return istext(action_ref) && findtext(action_ref, NSFW_CUSTOM_ACTION_PREFIX) == 1

/proc/nsfw_custom_extract_id(action_ref)
	if(!nsfw_custom_is_action_ref(action_ref))
		return null
	return copytext(action_ref, length(NSFW_CUSTOM_ACTION_PREFIX) + 1)

/proc/nsfw_custom_get_scope_label(scope)
	switch(scope)
		if(NSFW_CUSTOM_SCOPE_SELF)
			return "Solo"
	return "Partner"

/proc/nsfw_custom_get_part_label(part)
	switch(part)
		if(NSFW_CUSTOM_PART_MOUTH)
			return "Mouth"
		if(NSFW_CUSTOM_PART_PENIS)
			return "Penis"
		if(NSFW_CUSTOM_PART_VAGINA)
			return "Vagina"
		if(NSFW_CUSTOM_PART_ANUS)
			return "Anus"
		if(NSFW_CUSTOM_PART_BREASTS)
			return "Breasts"
		if(NSFW_CUSTOM_PART_TESTICLES)
			return "Testicles"
		if(NSFW_CUSTOM_PART_HANDS)
			return "Hands"
		if(NSFW_CUSTOM_PART_FEET)
			return "Feet"
		if(NSFW_CUSTOM_PART_THIGHS)
			return "Thighs"
		if(NSFW_CUSTOM_PART_BODY)
			return "Body"
		if(NSFW_CUSTOM_PART_ANY_GENITALS)
			return "Any genitals"
	return "Unspecified"

/proc/nsfw_custom_get_climax_location_label(location)
	if(isnull(location) || !length("[location]"))
		return "Default"
	switch("[location]")
		if(NSFW_CUSTOM_CLIMAX_LOCATION_ONTO)
			return "On body"
		if(NSFW_CUSTOM_CLIMAX_LOCATION_INTO)
			return "Inside"
		if(NSFW_CUSTOM_CLIMAX_LOCATION_ORAL)
			return "Oral"
		if(NSFW_CUSTOM_CLIMAX_LOCATION_SELF)
			return "On self"
	return "Default"

/proc/nsfw_custom_get_sound_label(kind)
	var/list/sound_kinds = nsfw_custom_get_sound_kinds()
	if(istext(kind) && sound_kinds[kind])
		return sound_kinds[kind]
	return "Default"

/proc/nsfw_custom_get_action_summary(datum/nsfw_custom_action_data/action_data)
	if(!action_data)
		return ""
	return "[nsfw_custom_get_scope_label(action_data.action_scope)] | [nsfw_custom_get_part_label(action_data.required_user_part)] -> [nsfw_custom_get_part_label(action_data.required_target_part)]"

/proc/nsfw_custom_get_filter_summary(datum/nsfw_custom_action_data/action_data)
	if(!action_data)
		return ""
	return "[nsfw_custom_get_part_label(action_data.required_user_part)] -> [nsfw_custom_get_part_label(action_data.required_target_part)]"

// --- Storage helpers -----------------------------------------------------------------------------

/// Resolves a saved custom action id from a raw id, "custom:<id>" ref, or
/// URL/space-encoded variant. Returns the matching stored key or null.
/proc/nsfw_custom_resolve_id(action_id, list/saved_actions)
	if(isnull(action_id) || !islist(saved_actions))
		return null
	var/raw_id = "[action_id]"
	if(nsfw_custom_is_action_ref(raw_id))
		raw_id = nsfw_custom_extract_id(raw_id)
	if(isnull(raw_id) || !length(raw_id))
		return null
	if(raw_id in saved_actions)
		return raw_id
	var/decoded_id = url_decode(raw_id)
	if(decoded_id in saved_actions)
		return decoded_id
	var/plus_id = replacetext(raw_id, " ", "+")
	if(plus_id in saved_actions)
		return plus_id
	var/space_id = replacetext(raw_id, "+", " ")
	if(space_id in saved_actions)
		return space_id
	return null

/// Imports the raw erp_preferences["custom_actions"] storage list into normalized
/// data datums. Invalid entries are skipped, duplicate ids receive fresh ids,
/// and the result is capped at [max_count].
/proc/nsfw_custom_import_storage(raw, max_count = NSFW_CUSTOM_ACTION_MAX_COUNT)
	var/list/imported = list()
	if(!islist(raw))
		return imported
	for(var/key in raw)
		if(length(imported) >= max_count)
			break
		var/list/entry = raw[key]
		if(!islist(entry))
			continue
		var/datum/nsfw_custom_action_data/action_data = new
		if(!action_data.import_from_save(entry, key))
			continue
		var/action_id = action_data.id
		if(!length(action_id))
			action_id = nsfw_custom_generate_id()
		if(imported[action_id])
			var/new_id = nsfw_custom_generate_id()
			while(imported[new_id])
				new_id = nsfw_custom_generate_id()
			action_id = new_id
		action_data.id = action_id
		imported[action_id] = action_data
	return imported

/// Exports data datums back to the serialized id -> dict storage shape.
/proc/nsfw_custom_export_storage(list/datum/nsfw_custom_action_data/actions)
	var/list/exported = list()
	if(!islist(actions))
		return exported
	for(var/action_id in actions)
		var/datum/nsfw_custom_action_data/action_data = actions[action_id]
		if(!istype(action_data))
			continue
		action_data.normalize()
		var/clean_id = action_data.id
		if(!length(clean_id))
			clean_id = nsfw_custom_generate_id()
		if(exported[clean_id])
			var/new_id = nsfw_custom_generate_id()
			while(exported[new_id])
				new_id = nsfw_custom_generate_id()
			clean_id = new_id
		action_data.id = clean_id
		exported[clean_id] = action_data.export_to_save()
	return exported

/// Full sanitize/normalize pass for erp_preferences["custom_actions"].
/proc/nsfw_custom_sanitize_storage(raw, max_count = NSFW_CUSTOM_ACTION_MAX_COUNT)
	return nsfw_custom_export_storage(nsfw_custom_import_storage(raw, max_count))

/// Returns the raw custom-action storage list, creating it if missing.
/datum/preferences/proc/get_custom_action_storage()
	if(!islist(erp_preferences))
		erp_preferences = list()
	if(!islist(erp_preferences["custom_actions"]))
		erp_preferences["custom_actions"] = list()
	return erp_preferences["custom_actions"]

/// Returns saved custom actions as id -> /datum/nsfw_custom_action_data.
/datum/preferences/proc/get_saved_custom_action_data()
	return nsfw_custom_import_storage(get_custom_action_storage())

/// Replaces erp_preferences["custom_actions"] with the serialized [actions] map
/// and bumps the ERP revision so mob caches refresh. Does not call
/// save_preferences(); the UI dispatcher saves and rolls back on failure.
/datum/preferences/proc/set_saved_custom_action_data(list/datum/nsfw_custom_action_data/actions)
	if(!islist(erp_preferences))
		erp_preferences = list()
	var/list/exported = nsfw_custom_export_storage(actions)
	if(length(exported) > NSFW_CUSTOM_ACTION_MAX_COUNT)
		var/list/limited = list()
		for(var/action_id in exported)
			if(length(limited) >= NSFW_CUSTOM_ACTION_MAX_COUNT)
				break
			limited[action_id] = exported[action_id]
		exported = limited
	erp_preferences["custom_actions"] = exported
	mark_erp_preferences_dirty()
	return exported
