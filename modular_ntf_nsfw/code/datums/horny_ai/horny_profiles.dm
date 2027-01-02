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
//
// Hunt tactics ported from the reference: horny_tactics.dm (pounce, pack call,
// circling), horny_handless.dm (bear-down knockdown), horny_prep_steps.dm
// (disarm/strip), horny_danger.dm / horny_reactions.dm (hurt-based break-off)
// and horny_profile_variants.dm (subtype wording and flags). NTF has no
// Vanderlin AI framework, grabs, stats or clothing strip API, so these are
// reduced to flags and wording consumed by /datum/horny_ai's own state machine.

/// How a hurt hunter reacts to losing health.
/// Abort flinches and ends the hunt (the pre-existing NTF behaviour).
#define HORNY_AI_BREAK_OFF_ABORT 0
/// Enrage flinches and keeps the hunt going until flee_limit.
#define HORNY_AI_BREAK_OFF_ENRAGE 1
/// Flee breaks the hunt off and retreats for flee_time.
#define HORNY_AI_BREAK_OFF_FLEE 2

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
	if(hunter_has_vagina)
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_facesitting, 2)
	if(target_has_penis && hunter.sexcon_has_ass(FALSE))
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_anal_ride_sex, 2)
	if(target.sexcon_has_breasts(FALSE) && target.has_erp_pref(/datum/erp_preference/boolean/allow_forced_lactation))
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_breast/suck, 1)
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_breast/squeeze, 1)
	if(ishuman(target) && nsfw_has_lappable_fluid(target))
		add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_spider_lap, 2)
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

	// --- Hunt tactics -------------------------------------------------------------------------
	// These are all optional; the controller falls back to the pre-existing
	// notice -> approach -> act behaviour when they are left off.

	/// Leaps the last few tiles to get into catch range.
	var/pounces = FALSE
	/// Largest distance the pounce can cover.
	var/pounce_range = 3
	/// Minimum gap between pounces.
	var/pounce_cooldown = 9 SECONDS
	/// Chance the catch/bear-down puts a standing target on the ground. 0 disables it.
	var/knockdown_chance = 0
	/// How long the catch knockdown lasts.
	var/knockdown_time = 2 SECONDS
	/// Extra immobilize applied with the catch (0 for none).
	var/immobilize_time = 0
	/// Works round to the target's back before closing.
	var/circles_behind = FALSE
	/// Distance at which the circling detour begins.
	var/circle_range = 4
	/// How long the circling detour may last.
	var/circle_time = 3 SECONDS
	/// Calls nearby packmates to shadow the target on the tell.
	var/pack_call = FALSE
	/// Maximum hunters in one pack, including the caller.
	var/pack_cap = 3
	/// How far the call reaches.
	var/pack_range = 6
	/// How close a packmate shadows the target while its leader works.
	var/pack_support_distance = 3
	/// How long a packmate shadows before giving up.
	var/pack_support_duration = 30 SECONDS
	/// Knocks a held item out of the target's hands during the catch.
	var/disarms = FALSE
	/// Chance the disarm drops the item.
	var/disarm_chance = 40
	/// Disarm attempts per hunt before moving on to the next prep step.
	var/max_disarm_attempts = 1
	/// Pulls groin/mouth cover off during the catch (flavour; NPC acts need no exposure).
	var/strips_clothes = FALSE
	/// Also pulls the target's mask off when no groin blocker remains.
	var/strip_mouth_cover = TRUE
	/// Maximum pieces the strip step tries per hunt.
	var/max_prep_strips = 2
	/// Time spent tugging one piece off.
	var/strip_time = 1.5 SECONDS
	/// HORNY_AI_BREAK_OFF_*: what the hunter does when hurt.
	var/break_off_mode = HORNY_AI_BREAK_OFF_ABORT
	/// Hurt fraction at which FLEE families start retreating.
	var/hurt_limit = 0.5
	/// Hurt fraction at which the hunt is abandoned even by ENRAGE families.
	var/flee_limit = 1
	/// How long a flee lasts.
	var/flee_time = 4 SECONDS
	/// How far a fleeing hunter tries to get from its target.
	var/flee_distance = 5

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

/// A handless hunter settling its weight onto a caught target.
/datum/horny_family_profile/proc/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] in place with its weight!"

/// A pouncing hunter leaving the ground.
/datum/horny_family_profile/proc/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] launches itself at [target]!"

/// A catch that puts the target on the ground, and one that misses.
/datum/horny_family_profile/proc/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams into [target] and bears [target.p_them()] down!"

/datum/horny_family_profile/proc/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges for [target], who twists clear!"

/// The tell that brings the pack, and what nearby players hear of it.
/datum/horny_family_profile/proc/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a calling cry toward [target]!"

/datum/horny_family_profile/proc/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a creature calling out."

/// A disarm that lands and one that is swatted aside.
/datum/horny_family_profile/proc/get_disarm_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] knocks [item] out of [target]'s hands!"

/datum/horny_family_profile/proc/get_disarm_miss_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] swats at [target]'s [item], but [target] keeps hold of it!"

/// Starting and finishing a strip, after the reference's prep strip step.
/datum/horny_family_profile/proc/get_strip_start_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] starts tugging at [target]'s [item.name]!"

/datum/horny_family_profile/proc/get_strip_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] tears [target]'s [item.name] loose!"

/// TRUE when [other] belongs in this profile's pack. Beasts only pack with
/// their own kind (bears with bears, goats with goats), carp with carp.
/datum/horny_family_profile/proc/can_pack_with(mob/living/simple_animal/hostile/other)
	if(!istype(other, /mob/living/simple_animal/hostile))
		return FALSE
	return other.horny_family_flag == family_flag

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
	// Beasts stalk, pounce and knock prey down, then strip what covers it.
	pounces = TRUE
	pounce_range = 3
	pounce_cooldown = 10 SECONDS
	knockdown_chance = 45
	knockdown_time = 2 SECONDS
	circles_behind = TRUE
	disarms = TRUE
	disarm_chance = 40
	max_disarm_attempts = 1
	strips_clothes = TRUE
	strip_mouth_cover = TRUE
	max_prep_strips = 2
	strip_time = 1.5 SECONDS
	pack_call = TRUE
	pack_cap = 3
	pack_range = 6
	break_off_mode = HORNY_AI_BREAK_OFF_ENRAGE
	hurt_limit = 0.5
	flee_limit = 0.85
	flee_time = 5 SECONDS

/datum/horny_family_profile/beasts/can_pack_with(mob/living/simple_animal/hostile/other)
	return istype(other, /mob/living/simple_animal/hostile/bear) || istype(other, /mob/living/simple_animal/hostile/retaliate/goat)

/datum/horny_family_profile/beasts/add_act_choices(list/choices, mob/living/hunter, mob/living/target)
	..()
	// Beasts do a lot of humping and rubbing; keep the fallback prominent.
	add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_body_rub, 1)

/datum/horny_family_profile/beasts/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] lifts its head, nostrils flaring toward [target], and a low growl rolls out."

/datum/horny_family_profile/beasts/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] snarls and paws at the ground, clearly unsatisfied!"

/datum/horny_family_profile/beasts/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] huffs, spent, and lets [target] go for now." : "[hunter] pants and shakes itself out, satisfied."

/datum/horny_family_profile/beasts/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] yelps, shakes it off, and charges!"

/datum/horny_family_profile/beasts/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] backs off, hackles up, and begins to circle [target]."

/datum/horny_family_profile/beasts/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] sniffs at [target] and huffs, holding itself back."

/datum/horny_family_profile/beasts/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] in place with snapping jaws and brute weight!"

/datum/horny_family_profile/beasts/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] launches itself at [target], jaws wide!"

/datum/horny_family_profile/beasts/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams into [target] and bears [target.p_them()] down!"

/datum/horny_family_profile/beasts/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges for [target], who twists clear!"

/datum/horny_family_profile/beasts/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] throws its head back and howls!"

/datum/horny_family_profile/beasts/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a howl."

/datum/horny_family_profile/beasts/get_disarm_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] bats [item] out of [target]'s hands!"

/datum/horny_family_profile/beasts/get_disarm_miss_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] swats at [target]'s [item], but [target] keeps hold of it!"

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

/// Space bears: a crushing hug, no pack, no circling; a bad temper when hurt.
/// Reference: /datum/horny_family_profile/beasts/bear (direbears).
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
	// A bear does not leap; it closes and topples its target.
	pounces = FALSE
	circles_behind = FALSE
	pack_call = FALSE
	knockdown_chance = 55
	knockdown_time = 2.5 SECONDS
	disarm_chance = 45
	strip_time = 2 SECONDS
	break_off_mode = HORNY_AI_BREAK_OFF_ENRAGE
	flee_limit = 0.85

/datum/horny_family_profile/beasts/bear/can_pack_with(mob/living/simple_animal/hostile/other)
	return istype(other, /mob/living/simple_animal/hostile/bear)

/datum/horny_family_profile/beasts/bear/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter] rears up on its hind legs, sniffing toward [target]."

/datum/horny_family_profile/beasts/bear/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] roars and swipes at the air!"

/datum/horny_family_profile/beasts/bear/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] grunts, spent, and lumbers off from [target] for now." : "[hunter] huffs, content."

/datum/horny_family_profile/beasts/bear/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] bellows and charges!"

/datum/horny_family_profile/beasts/bear/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] growls low and lumbers back from [target]."

/datum/horny_family_profile/beasts/bear/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] sniffs at [target], grunts, and keeps its paws to itself."

/datum/horny_family_profile/beasts/bear/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] crushes [target] in a bear hug!"

/datum/horny_family_profile/beasts/bear/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] topples onto [target] and flattens [target.p_them()]!"

/datum/horny_family_profile/beasts/bear/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] swipes for [target], who ducks clear!"

/datum/horny_family_profile/beasts/bear/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] lumbers into a charge at [target]!"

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

/// Hudson: a named outlaw bear with a mean streak and a long memory.
/datum/horny_family_profile/beasts/bear/hudson
	profile_name = "Hudson the outlaw bear"
	notice_time = 1.8 SECONDS
	abort_cooldown = 25 SECONDS
	sated_duration = 100 SECONDS
	hunt_range = 14
	lose_range = 17
	knockdown_chance = 60
	knockdown_time = 2.5 SECONDS
	disarm_chance = 50
	flee_limit = 0.9

/datum/horny_family_profile/beasts/bear/hudson/get_notice_message(mob/living/hunter, mob/living/target)
	return "Hudson's ears flatten, and he fixes [target] with a mean, hungry stare."

/datum/horny_family_profile/beasts/bear/hudson/get_unsatisfied_message(mob/living/hunter)
	return "Hudson grunts, bares his teeth, and swipes at the air!"

/datum/horny_family_profile/beasts/bear/hudson/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "Hudson huffs, satisfied, and slouches off from [target] for now." : "Hudson grunts, content."

/datum/horny_family_profile/beasts/bear/hudson/get_flinch_message(mob/living/hunter, atom/source)
	return "Hudson snarls, shaking off the hit, and comes on meaner!"

/datum/horny_family_profile/beasts/bear/hudson/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "Hudson bowls [target] over and drops his weight on [target.p_them()]!"

/datum/horny_family_profile/beasts/bear/hudson/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "Hudson swipes for [target], who ducks clear!"

/// Snow: a pale stalker that circles before it pounces.
/datum/horny_family_profile/beasts/bear/snow
	profile_name = "space polar bear"
	notice_time = 2 SECONDS
	sated_duration = 90 SECONDS
	pounces = TRUE
	pounce_range = 3
	circles_behind = TRUE
	circle_range = 5
	circle_time = 3 SECONDS
	knockdown_chance = 50
	knockdown_time = 2.5 SECONDS
	flee_limit = 0.8

/datum/horny_family_profile/beasts/bear/snow/get_notice_message(mob/living/hunter, mob/living/target)
	return "A pale shape rises out of the white, and [hunter]'s nose works toward [target]."

/datum/horny_family_profile/beasts/bear/snow/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] lets out a rolling growl and paws at the frost!"

/datum/horny_family_profile/beasts/bear/snow/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] huffs out a cloud of steam and pads off from [target] for now." : "[hunter] shakes the frost from its coat, content."

/datum/horny_family_profile/beasts/bear/snow/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] grunts, shakes itself off, and lopes back in!"

/datum/horny_family_profile/beasts/bear/snow/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] surges across the snow and launches itself at [target]!"

/datum/horny_family_profile/beasts/bear/snow/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] crashes into [target] and rolls [target.p_them()] into the snow!"

/datum/horny_family_profile/beasts/bear/snow/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] swipes for [target], who slips clear!"

/datum/horny_family_profile/beasts/bear/snow/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hear"] = "deep grunting and the crunch of snow"
	return words

/// Russian: an armored combat bear with a shorter fuse and a heavier paw.
/datum/horny_family_profile/beasts/bear/russian
	profile_name = "combat bear"
	notice_time = 1.2 SECONDS
	scan_cooldown = 4 SECONDS
	abort_cooldown = 20 SECONDS
	sated_duration = 90 SECONDS
	hunt_range = 14
	lose_range = 17
	pounces = TRUE
	pounce_range = 4
	pounce_cooldown = 8 SECONDS
	knockdown_chance = 75
	knockdown_time = 3 SECONDS
	immobilize_time = 1 SECONDS
	disarm_chance = 55
	strip_time = 1.8 SECONDS
	flee_limit = 0.85

/datum/horny_family_profile/beasts/bear/russian/get_notice_message(mob/living/hunter, mob/living/target)
	return "Armor plates clatter as [hunter] turns its heavy head toward [target]."

/datum/horny_family_profile/beasts/bear/russian/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] lets out a metallic growl and slams a paw into the ground!"

/datum/horny_family_profile/beasts/bear/russian/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] grunts through its plating and lumbers off from [target] for now." : "[hunter] huffs, plates settling."

/datum/horny_family_profile/beasts/bear/russian/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter]'s armor rings as it roars and charges!"

/datum/horny_family_profile/beasts/bear/russian/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] pounds forward and hurls its armored bulk at [target]!"

/datum/horny_family_profile/beasts/bear/russian/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams its armored shoulder into [target] and flattens [target.p_them()]!"

/datum/horny_family_profile/beasts/bear/russian/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] crashes past [target], who rolls clear of the plating!"

/datum/horny_family_profile/beasts/bear/russian/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hold"] = "pins [target] under its armored bulk"
	words["hear"] = "heavy grunting and clattering armor"
	return words

/// Goats: smaller, stubborn, horned and bleating. A herd animal that headbutts
/// its way in and skitters off when hurt. Reference goat behavior is NTF-only;
/// wording follows the reference's small-beast variants (rats/boars).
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
	// Goats butt first, strip little, call the herd and flee when hurt.
	pounces = TRUE
	pounce_range = 2
	pounce_cooldown = 7 SECONDS
	knockdown_chance = 35
	knockdown_time = 1.5 SECONDS
	circles_behind = FALSE
	pack_call = TRUE
	pack_cap = 3
	pack_range = 6
	disarms = TRUE
	disarm_chance = 30
	max_disarm_attempts = 1
	strips_clothes = TRUE
	strip_mouth_cover = FALSE
	max_prep_strips = 1
	strip_time = 1.2 SECONDS
	break_off_mode = HORNY_AI_BREAK_OFF_FLEE
	hurt_limit = 0.25
	flee_limit = 0.5
	flee_time = 3 SECONDS
	flee_distance = 4

/datum/horny_family_profile/beasts/goat/can_pack_with(mob/living/simple_animal/hostile/other)
	return istype(other, /mob/living/simple_animal/hostile/retaliate/goat)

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

/datum/horny_family_profile/beasts/goat/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] with its horned head!"

/datum/horny_family_profile/beasts/goat/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] lowers its horned head and butts at [target]!"

/datum/horny_family_profile/beasts/goat/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] hooks [target]'s legs and bowls [target.p_them()] over!"

/datum/horny_family_profile/beasts/goat/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] butts at [target], who twists clear!"

/datum/horny_family_profile/beasts/goat/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a shrill, carrying bleat!"

/datum/horny_family_profile/beasts/goat/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a bleat, and hooves stamp in answer."

/datum/horny_family_profile/beasts/goat/get_disarm_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] butts [item] out of [target]'s hands!"

/datum/horny_family_profile/beasts/goat/get_disarm_miss_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] butts at [target]'s [item], but [target] keeps hold of it!"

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

/// Aquatic creatures: circling, heavy and wet. They hunt in shoals and slip
/// away when hurt. Reference: /datum/horny_family_profile/beasts/shark (sharks
/// are NTF's space carp).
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
	pounces = TRUE
	pounce_range = 3
	pounce_cooldown = 9 SECONDS
	knockdown_chance = 40
	knockdown_time = 2 SECONDS
	circles_behind = TRUE
	circle_range = 5
	circle_time = 3 SECONDS
	pack_call = TRUE
	pack_cap = 3
	pack_range = 7
	disarms = TRUE
	disarm_chance = 35
	max_disarm_attempts = 1
	strips_clothes = TRUE
	strip_mouth_cover = TRUE
	max_prep_strips = 2
	strip_time = 1.5 SECONDS
	break_off_mode = HORNY_AI_BREAK_OFF_FLEE
	hurt_limit = 0.25
	flee_limit = 0.55
	flee_time = 3 SECONDS
	flee_distance = 5

/datum/horny_family_profile/aquatic/can_pack_with(mob/living/simple_animal/hostile/other)
	return istype(other, /mob/living/simple_animal/hostile/carp)

/datum/horny_family_profile/aquatic/add_act_choices(list/choices, mob/living/hunter, mob/living/target)
	..()
	add_weighted_horny_ai_action(choices, /datum/sex_action/npc/npc_body_rub, 1)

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

/datum/horny_family_profile/aquatic/get_hold_message(mob/living/hunter, mob/living/target)
	return "[hunter] pins [target] under its rough, heavy body!"

/datum/horny_family_profile/aquatic/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges at [target], jaws wide!"

/datum/horny_family_profile/aquatic/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams into [target] and drags [target.p_them()] down under its weight!"

/datum/horny_family_profile/aquatic/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] snaps at [target], who twists away!"

/datum/horny_family_profile/aquatic/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a bubbling croak that carries through the water!"

/datum/horny_family_profile/aquatic/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a bubbling croak, and others answer it."

/datum/horny_family_profile/aquatic/get_disarm_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] knocks [item] out of [target]'s hands with a wet slap!"

/datum/horny_family_profile/aquatic/get_disarm_miss_message(mob/living/hunter, mob/living/target, obj/item/item)
	return "[hunter] snaps at [target]'s [item], but [target] keeps hold of it!"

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

/// Space carp: the NTF stand-in for the reference shark. Shoaling hunters that
/// circle, lunge and glide off when hurt.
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

/datum/horny_family_profile/aquatic/carp/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] lunges at [target], jaws wide!"

/datum/horny_family_profile/aquatic/carp/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams into [target] and drags [target.p_them()] down!"

/datum/horny_family_profile/aquatic/carp/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] snaps at [target], who twists away!"

/datum/horny_family_profile/aquatic/carp/get_pack_call_message(mob/living/hunter, mob/living/target)
	return "[hunter] lets out a bubbling croak that carries through the water!"

/datum/horny_family_profile/aquatic/carp/get_pack_call_hear_message(mob/living/hunter)
	return "I hear a bubbling croak, and others answer it."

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

/// Mega space carp: a lone, heavy bruiser that enrages instead of fleeing.
/datum/horny_family_profile/aquatic/carp/megacarp
	profile_name = "mega space carp"
	notice_time = 1.2 SECONDS
	scan_cooldown = 4 SECONDS
	abort_cooldown = 20 SECONDS
	sated_duration = 90 SECONDS
	hunt_range = 14
	lose_range = 17
	force_setting = SEX_FORCE_MID
	speed_setting = SEX_SPEED_MID
	pounces = TRUE
	pounce_range = 4
	pounce_cooldown = 8 SECONDS
	knockdown_chance = 65
	knockdown_time = 2.5 SECONDS
	immobilize_time = 1 SECONDS
	circles_behind = FALSE
	pack_call = FALSE
	disarm_chance = 45
	strip_time = 1.8 SECONDS
	break_off_mode = HORNY_AI_BREAK_OFF_ENRAGE
	hurt_limit = 0.35
	flee_limit = 0.75
	flee_time = 4 SECONDS

/datum/horny_family_profile/aquatic/carp/megacarp/get_notice_message(mob/living/hunter, mob/living/target)
	return "The water churns as [hunter] turns its scarred bulk toward [target]."

/datum/horny_family_profile/aquatic/carp/megacarp/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] thrashes its tail, throwing spray across the deck!"

/datum/horny_family_profile/aquatic/carp/megacarp/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] sinks back into the water, sated, and leaves [target] be for now." : "[hunter] rolls its bulk, content."

/datum/horny_family_profile/aquatic/carp/megacarp/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] shakes off the hit with a roar and surges back in!"

/datum/horny_family_profile/aquatic/carp/megacarp/get_pounce_message(mob/living/hunter, mob/living/target)
	return "[hunter] erupts from the water and hurls itself at [target]!"

/datum/horny_family_profile/aquatic/carp/megacarp/get_bear_down_message(mob/living/hunter, mob/living/target)
	return "[hunter] crashes down on [target], crushing [target.p_them()] to the floor!"

/datum/horny_family_profile/aquatic/carp/megacarp/get_bear_down_miss_message(mob/living/hunter, mob/living/target)
	return "[hunter] slams down beside [target], who dives clear!"

/datum/horny_family_profile/aquatic/carp/megacarp/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hold"] = "pins [target] under its scarred, heavy bulk"
	words["hear"] = "thrashing, spray, and deep wet slaps"
	return words

/// Cayenne: the Syndicate's squeaky mascot. Off by default (AI_OFF); when
/// enabled she is gentle, slow to start and easily startled.
/datum/horny_family_profile/aquatic/carp/cayenne
	profile_name = "Cayenne"
	notice_time = 2 SECONDS
	scan_cooldown = 6 SECONDS
	abort_cooldown = 20 SECONDS
	sated_duration = 90 SECONDS
	hunt_range = 9
	lose_range = 12
	force_setting = SEX_FORCE_LOW
	speed_setting = SEX_SPEED_MID
	pounces = FALSE
	knockdown_chance = 0
	circles_behind = FALSE
	pack_call = FALSE
	disarms = FALSE
	max_disarm_attempts = 0
	strips_clothes = FALSE
	strip_mouth_cover = FALSE
	max_prep_strips = 0
	break_off_mode = HORNY_AI_BREAK_OFF_FLEE
	hurt_limit = 0.2
	flee_limit = 0.35
	flee_time = 3 SECONDS

/datum/horny_family_profile/aquatic/carp/cayenne/get_notice_message(mob/living/hunter, mob/living/target)
	return "[hunter]'s whiskers twitch, and she fixes [target] with a hopeful, squeaky look."

/datum/horny_family_profile/aquatic/carp/cayenne/get_unsatisfied_message(mob/living/hunter)
	return "[hunter] squeaks and flicks her tail, put out."

/datum/horny_family_profile/aquatic/carp/cayenne/get_sated_message(mob/living/hunter, mob/living/target, heavy = FALSE)
	return heavy ? "[hunter] squeaks happily and paddles off from [target] for now." : "[hunter] trills, content."

/datum/horny_family_profile/aquatic/carp/cayenne/get_flinch_message(mob/living/hunter, atom/source)
	return "[hunter] squeaks in alarm and darts back!"

/datum/horny_family_profile/aquatic/carp/cayenne/get_break_off_message(mob/living/hunter, mob/living/target)
	return "[hunter] backs away from [target] with an apologetic squeak."

/datum/horny_family_profile/aquatic/carp/cayenne/get_spare_message(mob/living/hunter, mob/living/target)
	return "[hunter] circles [target] once, squeaks, and keeps her distance."

/datum/horny_family_profile/aquatic/carp/cayenne/get_act_words(mob/living/user, mob/living/target)
	var/list/words = ..()
	words["hear"] = "squeaking and wet slaps"
	words["thrusts"] = list("nudges", "rocks", "bumps")
	words["spill"] = "shivers and spills"
	words["spill_room"] = "spilling"
	words["spill_me"] = "warmth spills"
	return words
