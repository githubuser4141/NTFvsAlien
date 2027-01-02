// Consent-aware "horny" AI family profiles for NTF's hostile simple animals.
//
// Adapted from sheetofseaweed/Rivermist-Hollow-Vanderlin:
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_profile.dm
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_profile_variants.dm
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_text.dm
//
// NTF has no Vanderlin AI-controller framework, organ slots or sex-scene
// objects. A profile is therefore a singleton table of wording and act
// selection used by /datum/horny_ai. Profiles keep no mob references, so the
// same instance is shared by every animal of a family.

/// Every built profile singleton, keyed by type.
GLOBAL_LIST_EMPTY(horny_ai_profiles_by_type)
/// Family-root profile singletons, keyed by "[family_flag]"; NONE is the fallback.
GLOBAL_LIST_EMPTY(horny_ai_profiles_by_flag)

/// Builds one singleton per profile type. Family roots are indexed by flag.
/proc/build_horny_ai_profiles()
	if(length(GLOB.horny_ai_profiles_by_type))
		return
	var/datum/horny_family_profile/fallback = new /datum/horny_family_profile
	GLOB.horny_ai_profiles_by_type[/datum/horny_family_profile] = fallback
	GLOB.horny_ai_profiles_by_flag["[NONE]"] = fallback
	for(var/profile_type in subtypesof(/datum/horny_family_profile))
		var/datum/horny_family_profile/profile = new profile_type
		GLOB.horny_ai_profiles_by_type[profile_type] = profile
		if(profile.is_family_root)
			GLOB.horny_ai_profiles_by_flag["[profile.family_flag]"] = profile

/// The root profile for a family flag, falling back to the generic profile.
/proc/get_horny_family_profile(family_flag)
	build_horny_ai_profiles()
	return GLOB.horny_ai_profiles_by_flag["[family_flag]"] || GLOB.horny_ai_profiles_by_flag["[NONE]"]

/// The singleton of a specific profile type, or null when that type is unknown.
/proc/get_horny_family_profile_by_type(profile_type)
	build_horny_ai_profiles()
	return GLOB.horny_ai_profiles_by_type[profile_type]

/// Resolves the profile that describes [hunter]. Hostile animals can set
/// horny_profile_type for a subtype-specific variant; otherwise the family root
/// is used. Non-animal callers get the generic fallback profile.
/proc/get_horny_profile_for_hunter(mob/living/hunter)
	if(!isliving(hunter))
		return get_horny_family_profile(NONE)
	var/mob/living/simple_animal/hostile/hostile = hunter
	if(istype(hostile))
		if(hostile.horny_profile_type)
			var/datum/horny_family_profile/variant = get_horny_family_profile_by_type(hostile.horny_profile_type)
			if(variant)
				return variant
		return get_horny_family_profile(hostile.horny_family_flag)
	return get_horny_family_profile(NONE)

/// Adds [weight] copies of [action_type] to a weighted choice list.
/proc/add_weighted_horny_ai_action(list/choices, action_type, weight = 1)
	if(!islist(choices) || !action_type)
		return
	for(var/i in 1 to weight)
		choices += action_type

/// The shared act list used by the NTF animal families. Every entry is an
/// old-style /datum/sex_action/npc subtype hidden from the player menu.
/proc/add_standard_horny_act_choices(list/choices, mob/living/hunter, mob/living/target)
	if(!islist(choices) || !hunter || !target)
		return
	var/hunter_has_penis = hunter.sexcon_has_penis(FALSE)
	var/hunter_has_vagina = hunter.sexcon_has_vagina(FALSE)
	var/target_has_penis = target.sexcon_has_penis(FALSE)
	var/target_has_vagina = target.sexcon_has_vagina(FALSE)
	if(hunter_has_penis)
		if(target_has_vagina)
			add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_vaginal_sex, 3)
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_anal_sex, 2)
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_throat_sex, 2)
		// The target's hand is used; this stays available to every animal that
		// has a penis, so the ported handjob act is reachable from the AI.
		if(ishuman(target))
			add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_handjob, 1)
	if(hunter_has_vagina && target_has_penis)
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_vaginal_ride_sex, 3)
	// Always-available fallback so a scene can still start if nothing else fits.
	add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_body_rub, 2)

/// Builds the weighted act choice list for [hunter] against [target] using the
/// hunter's family profile. Returns a list of /datum/sex_action/npc typepaths.
/proc/get_horny_actor_act_choices(mob/living/hunter, mob/living/target)
	var/list/choices = list()
	if(!hunter || !target)
		return choices
	var/datum/horny_family_profile/profile = get_horny_profile_for_hunter(hunter)
	if(!profile)
		profile = get_horny_family_profile(NONE)
	profile.add_act_choices(choices, hunter, target)
	return choices

/// Per-family wording, timing and act selection for horny AI. Singletons.
/datum/horny_family_profile
	/// Short internal name, used in comments/debugging only.
	var/profile_name = "creature"
	/// HORNY_MOB_TYPE_* this profile serves; NONE is the generic fallback.
	var/family_flag = NONE
	/// TRUE for family-root profiles indexed by family_flag.
	var/is_family_root = TRUE
	/// Telegraph delay before the hunter starts walking toward its target.
	var/notice_time = 1.5 SECONDS
	/// Minimum gap between target scans while idle.
	var/scan_cooldown = 5 SECONDS
	/// Cooldown after a hunt is aborted or fails.
	var/abort_cooldown = 15 SECONDS
	/// Sated cooldown after a scene reaches a climax.
	var/sated_duration = 60 SECONDS
	/// How far the hunter will notice a new target.
	var/hunt_range = 12
	/// Distance at which an existing hunt is abandoned.
	var/lose_range = 15
	/// How often a scene may be restarted after an interruption.
	var/max_scene_restarts = 2
	/// Ticks with no action running before the hunt is abandoned.
	var/actionless_abort_ticks = 3
	/// Force and speed the AI sets on its sexcon controller.
	var/force_setting = SEX_FORCE_MID
	var/speed_setting = SEX_SPEED_MID

// --- Lines ---------------------------------------------------------------------------------------

/datum/horny_family_profile/proc/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s eyes lock onto [target] with sudden, hungry interest."

/datum/horny_family_profile/proc/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] huffs and turns away, unsatisfied."

/datum/horny_family_profile/proc/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] lets out a relieved breath and leaves [target] be for now." : "[hunter] exhales, content."

/datum/horny_family_profile/proc/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] flinches and falls back!"

/datum/horny_family_profile/proc/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] backs away from [target], clearly put off."

/datum/horny_family_profile/proc/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] sniffs at [target] and huffs, keeping its distance."

// --- Act wording ---------------------------------------------------------------------------------

/// The word table used by the NPC actions. Animal profiles override the stock
/// humanoid-ish defaults with their own anatomy and noises.
/datum/horny_family_profile/proc/get_act_words(mob/living/user, mob/living/target)
	var/their = user.p_their()
	return list(
		"part" = "cock",
		"article" = their,
		"their" = their,
		"them" = user.p_them(),
		"body" = "hips",
		"hold" = "holds [target] steady",
		"thrusts" = list("drives", "pounds", "hammers"),
		"hole_vagina" = "cunt",
		"hole_anal" = "butt",
		"hole_mouth" = "throat",
		"spill" = "shudders and spills",
		"spill_room" = "spilling",
		"spill_me" = "heat spills",
		"hear" = "wet sounds",
	)

// --- Act selection -------------------------------------------------------------------------------

/// Adds this family's act types to a weighted list; heavier entries are likelier.
/datum/horny_family_profile/proc/add_act_choices(list/choices, mob/living/hunter, mob/living/target)
	add_standard_horny_act_choices(choices, hunter, target)

// --- Families ------------------------------------------------------------------------------------

/datum/horny_family_profile/beasts
	profile_name = "wild beast"
	family_flag = HORNY_MOB_TYPE_BEASTS
	notice_time = 1.5 SECONDS
	scan_cooldown = 5 SECONDS
	abort_cooldown = 15 SECONDS
	sated_duration = 60 SECONDS
	hunt_range = 12
	lose_range = 15
	force_setting = SEX_FORCE_MID
	speed_setting = SEX_SPEED_MID

/datum/horny_family_profile/beasts/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] lifts its head, nostrils flaring toward [target], and a low growl rolls out."

/datum/horny_family_profile/beasts/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] snarls and paws at the ground, clearly unsatisfied!"

/datum/horny_family_profile/beasts/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] huffs, spent, and lets [target] go for now." : "[hunter] pants and shakes itself out, satisfied."

/datum/horny_family_profile/beasts/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] flinches, shakes itself off, and loses interest!"

/datum/horny_family_profile/beasts/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] backs off, hackles up, and eyes [target] warily."

/datum/horny_family_profile/beasts/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] sniffs at [target] and huffs, holding itself back."

/datum/horny_family_profile/beasts/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "cock"
	words["article"] = "its"
	words["their"] = "its"
	words["them"] = "it"
	words["body"] = "haunches"
	words["hold"] = "plants its forepaws on [target]'s back"
	words["thrusts"] = list("humps", "ruts", "hammers")
	words["spill"] = "slams in and locks tight"
	words["spill_room"] = "flooding"
	words["spill_me"] = "heat floods"
	words["hear"] = "growling and panting"
	return words

/// Space bears: a crushing hug, no pack, a bad temper when hurt.
/datum/horny_family_profile/beasts/bear
	profile_name = "space bear"
	is_family_root = FALSE
	notice_time = 2 SECONDS
	scan_cooldown = 5 SECONDS
	abort_cooldown = 20 SECONDS
	sated_duration = 90 SECONDS
	hunt_range = 13
	lose_range = 16
	force_setting = SEX_FORCE_MID
	speed_setting = SEX_SPEED_MID

/datum/horny_family_profile/beasts/bear/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] rears up on its hind legs, sniffing toward [target]."

/datum/horny_family_profile/beasts/bear/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] roars and swipes at the air!"

/datum/horny_family_profile/beasts/bear/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] grunts, spent, and lumbers off from [target] for now." : "[hunter] huffs, content."

/datum/horny_family_profile/beasts/bear/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] bellows, shakes its head, and lumbers back!"

/datum/horny_family_profile/beasts/bear/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] growls low and lumbers back from [target]."

/datum/horny_family_profile/beasts/bear/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] sniffs at [target], grunts, and keeps its paws to itself."

/datum/horny_family_profile/beasts/bear/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["body"] = "bulk"
	words["hold"] = "crushes [target] in a bear hug"
	words["thrusts"] = list("humps", "ruts", "hammers")
	words["spill"] = "slams in and locks tight"
	words["spill_room"] = "flooding"
	words["spill_me"] = "heat floods"
	words["hear"] = "deep grunting and panting"
	return words

/// Goats: smaller, stubborn, horned and bleating.
/datum/horny_family_profile/beasts/goat
	profile_name = "goat"
	is_family_root = FALSE
	notice_time = 1.2 SECONDS
	scan_cooldown = 5 SECONDS
	abort_cooldown = 15 SECONDS
	sated_duration = 60 SECONDS
	hunt_range = 11
	lose_range = 14
	force_setting = SEX_FORCE_LOW
	speed_setting = SEX_SPEED_MID

/datum/horny_family_profile/beasts/goat/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] stamps a hoof and lowers its horned head toward [target], bleating."

/datum/horny_family_profile/beasts/goat/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] bleats and stamps the ground, unsatisfied."

/datum/horny_family_profile/beasts/goat/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] bleats softly and wanders off from [target] for now." : "[hunter] bleats, content."

/datum/horny_family_profile/beasts/goat/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] bleats and skitters back!"

/datum/horny_family_profile/beasts/goat/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] shakes its head and backs away from [target]."

/datum/horny_family_profile/beasts/goat/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] sniffs at [target] and turns away with a dismissive bleat."

/datum/horny_family_profile/beasts/goat/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["body"] = "haunches"
	words["hold"] = "pins [target] with its horned head"
	words["thrusts"] = list("humps", "ruts", "butts")
	words["spill"] = "kicks and spills"
	words["spill_room"] = "spilling"
	words["spill_me"] = "heat spills"
	words["hear"] = "bleating and hooves scrabbling"
	return words

/// Aquatic creatures: circling, heavy and wet.
/datum/horny_family_profile/aquatic
	profile_name = "aquatic creature"
	family_flag = HORNY_MOB_TYPE_AQUATIC
	notice_time = 1.5 SECONDS
	scan_cooldown = 5 SECONDS
	abort_cooldown = 15 SECONDS
	sated_duration = 60 SECONDS
	hunt_range = 11
	lose_range = 14
	force_setting = SEX_FORCE_MID
	speed_setting = SEX_SPEED_MID

/datum/horny_family_profile/aquatic/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] turns, slow and sure, and starts to circle toward [target]."

/datum/horny_family_profile/aquatic/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] thrashes its tail in frustration!"

/datum/horny_family_profile/aquatic/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] glides off, sated, and leaves [target] be for now." : "[hunter] flicks its tail, content."

/datum/horny_family_profile/aquatic/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] jerks aside, shakes it off, and slips away!"

/datum/horny_family_profile/aquatic/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] peels away and begins to circle [target]."

/datum/horny_family_profile/aquatic/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] circles [target] once, then glides off without snapping."

/datum/horny_family_profile/aquatic/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["part"] = "cock"
	words["article"] = "its"
	words["their"] = "its"
	words["them"] = "it"
	words["body"] = "flanks"
	words["hold"] = "pins [target] under its rough, heavy body"
	words["thrusts"] = list("drives", "ruts", "thrashes")
	words["spill"] = "buries itself deep and spills"
	words["spill_room"] = "pumping"
	words["spill_me"] = "heat pumps"
	words["hear"] = "thrashing and wet slaps"
	return words

/// Space carp: the NTF stand-in for the reference shark.
/datum/horny_family_profile/aquatic/carp
	profile_name = "space carp"
	is_family_root = FALSE
	notice_time = 1.5 SECONDS
	scan_cooldown = 5 SECONDS
	abort_cooldown = 15 SECONDS
	sated_duration = 60 SECONDS
	hunt_range = 11
	lose_range = 14
	force_setting = SEX_FORCE_MID
	speed_setting = SEX_SPEED_HIGH

/datum/horny_family_profile/aquatic/carp/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] turns, slow and sure, and starts to circle toward [target], gills flaring."

/datum/horny_family_profile/aquatic/carp/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] thrashes its tail in frustration, teeth bared!"

/datum/horny_family_profile/aquatic/carp/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] glides off, sated, and leaves [target] be for now." : "[hunter] flicks its tail, content."

/datum/horny_family_profile/aquatic/carp/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] jerks aside, gnashes its teeth, and slips back!"

/datum/horny_family_profile/aquatic/carp/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] peels away and begins to circle [target], gills working."

/datum/horny_family_profile/aquatic/carp/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] circles [target] once, snaps at the water, and glides off."

/datum/horny_family_profile/aquatic/carp/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["body"] = "flanks"
	words["hold"] = "pins [target] under its rough, heavy body"
	words["thrusts"] = list("drives", "ruts", "thrashes")
	words["spill"] = "buries itself deep and spills"
	words["spill_room"] = "pumping"
	words["spill_me"] = "heat pumps"
	words["hear"] = "thrashing and wet slaps"
	return words
