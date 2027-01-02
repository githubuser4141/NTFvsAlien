// ERP preference datums. Adapted from Rivermist-Hollow-Vanderlin for NTF's
// savefile-based preference storage.
// Reference paths:
//   .rivermist-ref/code/datums/sex/preferences/_base.dm
//   .rivermist-ref/code/datums/sex/preferences/boolean/_base.dm
//   .rivermist-ref/code/datums/sex/preferences/bitflag/_base.dm
//   .rivermist-ref/code/datums/sex/preferences/boolean/misc.dm
//   .rivermist-ref/code/datums/sex/preferences/boolean/antag_interactions.dm
//   .rivermist-ref/code/datums/sex/preferences/bitflag/horny_mobs.dm
//   .rivermist-ref/code/datums/sex/preferences/bitflag/horny_mob_types.dm

/// Every concrete ERP preference type, built once at init so the storage, the
/// UI and the lookup helpers always agree on the same set of preferences.
GLOBAL_LIST_INIT(erp_preference_types, build_erp_preference_types())

/proc/build_erp_preference_types()
	. = list()
	for(var/pref_type in subtypesof(/datum/erp_preference))
		var/datum/erp_preference/pref = pref_type
		if(initial(pref.abstract_type) == pref_type)
			continue
		. += pref_type
	return .

/// Concrete ERP preference paths, rebuilding if the global list is not ready.
/proc/get_erp_preference_types()
	if(!islist(GLOB.erp_preference_types))
		return build_erp_preference_types()
	return GLOB.erp_preference_types

/// Resolves a concrete preference typepath or its "[type]" string key. Returns
/// null for unknown or abstract preference types. This keeps every lookup
/// typepath-compatible while savefiles and TGUI payloads can use plain strings.
/proc/resolve_erp_preference_type(pref_type)
	if(ispath(pref_type, /datum/erp_preference))
		return (pref_type in get_erp_preference_types()) ? pref_type : null
	if(!istext(pref_type))
		return null
	var/resolved = text2path(pref_type)
	if(ispath(resolved, /datum/erp_preference) && (resolved in get_erp_preference_types()))
		return resolved
	return null

/datum/erp_preference
	/// Typepath of the abstract base of this preference's hierarchy. A
	/// preference whose abstract_type equals its own typepath is abstract and
	/// skipped during discovery; concrete preferences inherit their parent's
	/// abstract_type.
	var/abstract_type = /datum/erp_preference
	/// User-facing name of the preference.
	var/name = "ERP Preference"
	/// Description shown to the user.
	var/description = ""
	/// Default used when the preference is missing from storage.
	var/default_value = FALSE
	/// Category used to group the preference in the UI.
	var/category = "General"
	/// Belongs to character creation; cannot be changed once the character has spawned.
	var/locked_after_spawn = FALSE

/// The default value. Subtypes sanitize on read, so this may stay raw.
/datum/erp_preference/proc/get_default_value()
	return default_value

/// Raw stored value for this preference, or null when it was never saved.
/// Accepts both canonical "[type]" string keys and legacy typepath keys.
/datum/erp_preference/proc/get_stored_value(list/stored_preferences)
	if(!islist(stored_preferences))
		return null
	var/string_key = "[type]"
	if(string_key in stored_preferences)
		return stored_preferences[string_key]
	if(type in stored_preferences)
		return stored_preferences[type]
	return null

/// Reads the preference from a stored preference list. Missing storage and
/// malformed values fall back to the preference default.
/datum/erp_preference/proc/get_value_from_list(list/stored_preferences)
	var/stored_value = get_stored_value(stored_preferences)
	if(isnull(stored_value))
		return sanitize_value(get_default_value())
	return sanitize_value(stored_value)

/// Reads the preference from a /datum/preferences datum.
/datum/erp_preference/proc/get_value(datum/preferences/prefs)
	return get_value_from_list(prefs?.ensure_erp_preferences())

/// Writes the preference through /datum/preferences/set_erp_pref().
/datum/erp_preference/proc/set_value(datum/preferences/prefs, value)
	if(!prefs)
		return FALSE
	return prefs.set_erp_pref(type, value)

/// Coerces a stored or submitted value into the scalar form saved on disk.
/datum/erp_preference/proc/sanitize_value(value)
	return value

/// "boolean" or "bitflag"; used by the TGUI data builder.
/datum/erp_preference/proc/get_ui_kind()
	return "unknown"

/// UI payload key for this preference's typepath.
/datum/erp_preference/proc/get_type_key()
	return "[type]"

/// Why this preference cannot change right now, or null when it can.
/datum/erp_preference/proc/get_edit_lock_reason(mob/user, datum/preferences/prefs)
	if(locked_after_spawn)
		return "[name] is set in character creation and cannot change after spawning."
	return prefs?.get_erp_preference_edit_lock_reason(user)

/datum/erp_preference/boolean
	abstract_type = /datum/erp_preference/boolean

/datum/erp_preference/boolean/sanitize_value(value)
	if(istext(value))
		value = text2num(value)
	return value ? TRUE : FALSE

/datum/erp_preference/boolean/get_ui_kind()
	return "boolean"

/datum/erp_preference/bitflag
	abstract_type = /datum/erp_preference/bitflag
	/// Associative list of user-facing flag name -> bit value.
	var/list/flags = list()
	/// Optional associative list of user-facing flag name -> tooltip text.
	var/list/flag_descriptions = list()

/datum/erp_preference/bitflag/get_ui_kind()
	return "bitflag"

/// Bitwise OR of every valid flag bit for this preference.
/datum/erp_preference/bitflag/proc/get_allowed_flags_mask()
	. = NONE
	for(var/flag_name in flags)
		var/flag_bit = flags[flag_name]
		if(isnum(flag_bit))
			. |= flag_bit

/datum/erp_preference/bitflag/sanitize_value(value)
	if(istext(value))
		value = text2num(value)
	if(!isnum(value))
		return default_value & get_allowed_flags_mask()
	return round(value) & get_allowed_flags_mask()

/// UI payload for every flag in this bitflag preference.
/datum/erp_preference/bitflag/proc/get_flag_ui_data(value)
	var/list/flag_data = list()
	for(var/flag_name in flags)
		var/flag_bit = flags[flag_name]
		flag_data += list(list(
			"name" = flag_name,
			"description" = flag_descriptions[flag_name] || "",
			"bit" = flag_bit,
			"enabled" = !!(value & flag_bit),
		))
	return flag_data

// General preferences.

/datum/erp_preference/boolean/allow_gender_bender
	name = "Allow Gender Bender"
	description = "Whether you're allowing others to change your sex using magic and other means"
	default_value = FALSE
	category = "General"

/datum/erp_preference/boolean/allow_horny_leeches
	name = "Horny Leeches"
	description = "Enables the horny leeches interactions"
	default_value = FALSE
	category = "General"

/datum/erp_preference/boolean/allow_forced_lactation
	name = "Forced Lactation"
	description = "If your breasts can be forced to lactate through potions or other means"
	default_value = TRUE
	category = "General"

/datum/erp_preference/boolean/allow_fluid_potions
	name = "Fluid Potions"
	description = "If potions can boost, reduce, stop or swap the fluids your body makes"
	default_value = TRUE
	category = "General"

/datum/erp_preference/boolean/allow_heat_cycles
	name = "Heat Cycles"
	description = "If your species or a curse can put you into heat or rut. The Heat Cycles quirk works either way"
	default_value = TRUE
	category = "General"

/datum/erp_preference/boolean/allow_belly_inflation
	name = "Belly Inflation"
	description = "If fluids in your vagina or anus can visibly inflate your belly"
	default_value = TRUE
	category = "General"

/datum/erp_preference/boolean/always_show_nsfw_flavor
	name = "Always show nsfw flavor"
	description = "If you want your nsfw flavor to be shown even when clothed"
	default_value = FALSE
	category = "General"

/datum/erp_preference/boolean/allow_player_erp_when_disconnected
	name = "Allow ERP While Disconnected"
	description = "If other players can start and continue sex interactions with your character while you are disconnected"
	default_value = FALSE
	category = "General"

/datum/erp_preference/boolean/allow_reach_under_armor
	name = "Reach Under My Armor"
	description = "If players, you included, can touch and use what your armor covers. Mobs always strip armor first"
	default_value = FALSE
	category = "General"

/datum/erp_preference/boolean/panel_status_follows_examine
	name = "Status Follows Examine"
	description = "On: the panel's status lines list what examine shows. Off: they use the older rule, which only reads body coverage and underwear"
	default_value = TRUE
	category = "General"

/datum/erp_preference/boolean/auto_clench
	name = "Auto-Clench In Combat Mode"
	description = "Automatically resist sex actions performed on you while combat mode is on. Costs stamina each attempt."
	default_value = FALSE
	category = "General"

// Reference: modular_rmh/modular/aftermath/aftermath_prefs.dm. It only affects
// the player who sets it, so it is editable at any time (the base pref already
// returns null from get_edit_lock_reason() unless explicitly locked).
/datum/erp_preference/boolean/come_undone
	name = "Come Undone Easily"
	description = "On: any climax of yours can bring on the harsh aftereffects (the Undoing), however tender the sex. Off: only a brutal or unrelenting pace, a partner in combat mode, and monsters bring them on"
	default_value = FALSE
	category = "General"

// Mob preferences.

/datum/erp_preference/boolean/allow_mob_oviposition
	name = "Allow mob oviposition"
	description = "If you want mobs to perform oviposition when possible"
	default_value = TRUE
	category = "Mobs"

/datum/erp_preference/boolean/allow_inside_hatching
	name = "Hatchlings may hatch inside me"
	description = "If eggs whose kind can hatch inside their host may do so in you; otherwise they are laid first"
	default_value = TRUE
	category = "Mobs"

/datum/erp_preference/boolean/allow_mob_breeding
	name = "Allow mob breeding"
	description = "If you want mobs to breed you when possible"
	default_value = FALSE
	category = "Mobs"

/datum/erp_preference/boolean/nonmatching_horny_mobs_are_nonlethal
	name = "Out-of-scope horny mobs disarm"
	description = "If enabled, horny mobs outside your enabled mob prefs will try to disarm or subdue you instead of damaging you."
	default_value = TRUE
	category = "Mobs"

/datum/erp_preference/bitflag/horny_mobs
	name = "Horny AI Preferences"
	description = "Choose whether male and/or female horny mobs may target you."
	default_value = NONE
	category = "Mobs"
	flags = list(
		"Allow Males" = HORNY_MOBS_TAG_MALES,
		"Allow Females" = HORNY_MOBS_TAG_FEMALES,
	)
	flag_descriptions = list(
		"Allow Males" = "Male mobs will try to couple with you.",
		"Allow Females" = "Female mobs will try to couple with you.",
	)

/datum/erp_preference/bitflag/horny_mob_types
	name = "Horny Mob Types"
	description = "Choose which horny mob families may target you when Horny AI is enabled."
	default_value = HORNY_MOB_TYPE_ALL
	category = "Mobs"
	flags = list(
		"Humanoids" = HORNY_MOB_TYPE_HUMANOIDS,
		"Spiders" = HORNY_MOB_TYPE_SPIDERS,
		"Bog Bugs" = HORNY_MOB_TYPE_BOG_BUGS,
		"Trolls" = HORNY_MOB_TYPE_TROLLS,
		"Wild beasts" = HORNY_MOB_TYPE_BEASTS,
		"Aquatic" = HORNY_MOB_TYPE_AQUATIC,
		"Lamias" = HORNY_MOB_TYPE_LAMIAS,
		"Minotaurs" = HORNY_MOB_TYPE_MINOTAURS,
		"Lycans" = HORNY_MOB_TYPE_LYCANS,
		"Lizards" = HORNY_MOB_TYPE_LIZARDS,
		"Undead" = HORNY_MOB_TYPE_UNDEAD,
		"Tentacles" = HORNY_MOB_TYPE_TENTACLES,
		"Maneaters" = HORNY_MOB_TYPE_MANEATERS,
		"Elementals" = HORNY_MOB_TYPE_ELEMENTALS,
		"Infernals" = HORNY_MOB_TYPE_INFERNALS,
		"Fae" = HORNY_MOB_TYPE_FAE,
		"Abyssal" = HORNY_MOB_TYPE_ABYSSAL,
	)
	flag_descriptions = list(
		"Humanoids" = "Humanlike horny NPCs such as orcs, goblins, bums, and other humanoid hostiles may target you.",
		"Spiders" = "Horny spiders and mire spiders may target you.",
		"Bog Bugs" = "Horny bog bugs may target you.",
		"Trolls" = "Horny trolls and bog trolls may target you.",
		"Wild beasts" = "Horny wild beasts such as wolves, bears, boars, sharks and giant rats may target you.",
		"Aquatic" = "Horny aquatic creatures such as carp may target you.",
		"Lamias" = "Horny lamias may target you.",
		"Minotaurs" = "Horny minotaurs may target you.",
		"Lycans" = "Horny lycans may target you.",
		"Lizards" = "Horny lizards like gators may target you.",
		"Undead" = "Horny undead, restless spirits and draggers may target you.",
		"Tentacles" = "Horny tentacle creatures and kraken arms may target you.",
		"Maneaters" = "Maneaters and the plant tendrils living inside them may target you.",
		"Elementals" = "Earthen elementals, from crawlers to the great colossi, may target you.",
		"Infernals" = "Fiends, imps and infernal watchers may target you.",
		"Fae" = "Dryads, sylphs, sprites and glimmerwings may target you.",
		"Abyssal" = "Deep ones, dream fiends and the Duke of the Deep may target you.",
	)

// Antagonist-interaction preferences. Opted-out characters read as "warded
// souls" in-game; these prefs decide whether lewd-antagonist mechanics may
// target the character.

/datum/erp_preference/boolean/lust_magic_targetable
	name = "Lust Magic Targetable"
	description = "Whether lust magic (succubus and similar lewd antagonists, or someone else's Mage Hand) can target you"
	default_value = TRUE
	category = "Antagonists"

/datum/erp_preference/boolean/enthrallable
	name = "Can Be Enthralled"
	description = "Whether lewd antagonists can bind your will to theirs"
	default_value = TRUE
	category = "Antagonists"

/datum/erp_preference/boolean/antag_pregnancy
	name = "Antagonist Pregnancy"
	description = "Whether antagonists, such as a gnoll pack holding you captive, can impregnate you through their rites"
	default_value = TRUE
	category = "Antagonists"

/datum/erp_preference/boolean/fatal_drain_ok
	name = "Draining May Kill Me"
	description = "Whether lewd antagonist draining effects are allowed to be lethal (fatal outcomes are always explicit opt-in)"
	default_value = FALSE
	category = "Antagonists"

/datum/erp_preference/boolean/marked_by_gnolls
	name = "Marked by Gnolls"
	description = "Warning: gnoll packs will seek you out. When they pick a quarry to hunt, they pick you first, and gnolls can see your mark. Defeat rules apply when they catch you."
	default_value = FALSE
	category = "Antagonists"

/datum/erp_preference/boolean/marked_by_werewolves
	name = "Marked by Werewolves"
	description = "Warning: werewolves will seek you out. They can sniff out where you are from the start of the round, and can see your mark. Defeat rules apply when they catch you."
	default_value = FALSE
	category = "Antagonists"

/datum/erp_preference/boolean/marked_by_succubi
	name = "Marked by Succubi"
	description = "Warning: succubi will seek you out. Your name shows on their list of marked prey, and they can see your mark. Defeat rules apply when they catch you."
	default_value = FALSE
	category = "Antagonists"
