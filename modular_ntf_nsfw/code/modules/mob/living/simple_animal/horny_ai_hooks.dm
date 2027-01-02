// Horny AI hooks for NTF's hostile simple animals.
//
// Adapted from sheetofseaweed/Rivermist-Hollow-Vanderlin:
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_subtrees.dm
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_text.dm
//   .rivermist-ref/code/datums/ai/targetting_datum/simpe_targetting_datum.dm
//
// Same-type proc overrides in a module chain with ..(), so the existing hostile
// AI procs here only add a guard and then call the base implementation. The
// horny AI datum itself is created lazily; Initialize is only overridden on the
// three enabled subtypes (and always calls ..()) to guarantee a MALE/FEMALE
// gender for the consent tag checks.

/mob/living/simple_animal/hostile
	/// Whether this mob may run the consent-aware horny AI.
	var/horny_ai_enabled = FALSE
	/// HORNY_MOB_TYPE_* family flag used for profile lookup and target consent.
	var/horny_family_flag = NONE
	/// Optional specific profile; null falls back to the family root profile.
	var/horny_profile_type = null
	/// Lazily created /datum/horny_ai controller.
	var/datum/horny_ai/horny_ai

/// Ensures the animal has a concrete MALE or FEMALE gender, since the consent
/// flags are keyed off the attacker's gender. Animals without one are
/// randomized once; explicit genders (e.g. Hudson or Cayenne) are kept.
/mob/living/simple_animal/hostile/proc/ensure_horny_gender()
	if(gender == MALE || gender == FEMALE)
		return gender
	gender = pick(MALE, FEMALE)
	return gender

/// Returns the horny AI datum, creating it on first use when enabled.
/mob/living/simple_animal/hostile/proc/get_or_create_horny_ai()
	if(!horny_ai_enabled)
		return null
	ensure_horny_gender()
	if(!horny_ai || QDELETED(horny_ai))
		horny_ai = new /datum/horny_ai(src)
	return horny_ai

/mob/living/simple_animal/hostile/handle_automated_action()
	if(!horny_ai_enabled || ckey || AIStatus != AI_ON || stat == DEAD)
		return ..()
	var/datum/horny_ai/ai = get_or_create_horny_ai()
	if(ai && ai.process_tick())
		return TRUE
	return ..()

/mob/living/simple_animal/hostile/consider_wakeup()
	. = ..()
	if(!horny_ai_enabled || ckey || stat == DEAD || AIStatus != AI_IDLE)
		return .
	var/datum/horny_ai/ai = get_or_create_horny_ai()
	if(ai && ai.has_valid_target_in_range())
		toggle_ai(AI_ON)
	return .

/// Keeps the base hostile AI from selecting a consenting/claimed target, a
/// recently sated partner, or a nonmatching player protected by the nonlethal
/// preference. Harm intent is never spared, so ordinary combat is unchanged.
/mob/living/simple_animal/hostile/CanAttack(atom/the_target)
	var/datum/horny_ai/ai = get_or_create_horny_ai()
	if(ai && ai.should_spare_human(the_target))
		return FALSE
	return ..()

/// Last-line guard in case a spared target is already the base AI's target
/// (for example after prefs changed between ticks). A brief message explains
/// why the animal holds back.
/mob/living/simple_animal/hostile/AttackingTarget()
	var/datum/horny_ai/ai = get_or_create_horny_ai()
	if(ai && target && ai.should_spare_human(target))
		ai.show_spare_message(target)
		return FALSE
	return ..()

/// Dying mid-hunt releases the claim and stops the scene, so the human is not
/// left blocked by a corpse's controller.
/mob/living/simple_animal/hostile/on_death()
	if(horny_ai && !QDELETED(horny_ai))
		horny_ai.on_owner_death()
	return ..()

// --- Enabled families ----------------------------------------------------------------------------
// Type-level vars are inherited by every variant. NTF's only hostile simple
// animals are bears, carp and goats (plus their subtypes), so those are the
// families enabled here. The bear and carp subtypes get their own variants
// below; a subtype that does not set horny_profile_type falls back to the
// family root profile.

/mob/living/simple_animal/hostile/bear
	horny_ai_enabled = TRUE
	horny_family_flag = HORNY_MOB_TYPE_BEASTS
	horny_profile_type = /datum/horny_family_profile/beasts/bear

/mob/living/simple_animal/hostile/bear/Initialize(mapload)
	. = ..()
	ensure_horny_gender()

/mob/living/simple_animal/hostile/bear/Hudson
	horny_profile_type = /datum/horny_family_profile/beasts/bear/hudson

/mob/living/simple_animal/hostile/bear/snow
	horny_profile_type = /datum/horny_family_profile/beasts/bear/snow

/mob/living/simple_animal/hostile/bear/russian
	horny_profile_type = /datum/horny_family_profile/beasts/bear/russian

/mob/living/simple_animal/hostile/carp
	horny_ai_enabled = TRUE
	horny_family_flag = HORNY_MOB_TYPE_AQUATIC
	horny_profile_type = /datum/horny_family_profile/aquatic/carp

/mob/living/simple_animal/hostile/carp/Initialize(mapload)
	. = ..()
	ensure_horny_gender()

/mob/living/simple_animal/hostile/carp/megacarp
	horny_profile_type = /datum/horny_family_profile/aquatic/carp/megacarp

/mob/living/simple_animal/hostile/carp/cayenne
	horny_profile_type = /datum/horny_family_profile/aquatic/carp/cayenne

/mob/living/simple_animal/hostile/retaliate/goat
	horny_ai_enabled = TRUE
	horny_family_flag = HORNY_MOB_TYPE_BEASTS
	horny_profile_type = /datum/horny_family_profile/beasts/goat

/mob/living/simple_animal/hostile/retaliate/goat/Initialize(mapload)
	. = ..()
	ensure_horny_gender()
