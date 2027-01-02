// Consent-aware "horny" AI controller for NTF's hostile simple animals.
//
// Adapted from sheetofseaweed/Rivermist-Hollow-Vanderlin:
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_hunt.dm
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/find_potential_horny_targets.dm
//   .rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_reactions.dm
//   .rivermist-ref/code/datums/ai/targetting_datum/simpe_targetting_datum.dm
//
// NTF has no Vanderlin ai_controller/behavior-tree framework. This focused
// state machine is driven from /mob/living/simple_animal/hostile's existing
// handle_automated_action() loop (see horny_ai_hooks.dm) and uses the old
// /datum/sex_controller API (set_target + try_start_action).
//
// Consent is checked from the /datum/erp_preference bitflags before a target is
// ever selected, and re-checked every tick and inside every NPC action. If no
// valid, consenting target is available the controller returns FALSE and the
// ordinary hostile AI runs unchanged.

#define HORNY_AI_STATE_IDLE 0
#define HORNY_AI_STATE_NOTICING 1
#define HORNY_AI_STATE_APPROACHING 2
#define HORNY_AI_STATE_ENGAGED 3
#define HORNY_AI_STATE_SATED 4

#define HORNY_AI_ABORT_NONE 0
#define HORNY_AI_ABORT_CONSENT 1
#define HORNY_AI_ABORT_RANGE 2
#define HORNY_AI_ABORT_OWNER_DAMAGE 3
#define HORNY_AI_ABORT_TARGET_DEAD 4
#define HORNY_AI_ABORT_ACTION_FAILED 5
#define HORNY_AI_ABORT_OWNER_DOWN 6

/// Living humans currently claimed by a horny AI: human -> /datum/horny_ai.
/// Kept global so two hunters never pick the same human at once.
GLOBAL_LIST_EMPTY(horny_ai_claims)

/datum/horny_ai
	/// The animal this controller drives.
	var/mob/living/simple_animal/hostile/owner
	/// The human currently being hunted or engaged (also the active claim).
	var/mob/living/carbon/human/target
	/// The human this animal was last sated with; protected from base aggro
	/// until sated_until passes.
	var/mob/living/carbon/human/sated_target
	/// Wording/selection table for this animal's family.
	var/datum/horny_family_profile/profile
	/// HORNY_AI_STATE_*.
	var/state = HORNY_AI_STATE_IDLE
	/// World.time of the next allowed target scan.
	var/next_scan_time = 0
	/// World.time the current notice telegraph ends.
	var/notice_until = 0
	/// World.time the post-scene sated cooldown ends.
	var/sated_until = 0
	/// Total damage on the owner when last observed, for abort-on-damage.
	var/last_owner_damage = 0
	/// Throttles the "spared" message shown by the AttackingTarget guard.
	var/last_spare_message_time = 0
	/// Ticks spent trying to start an action while adjacent.
	var/actionless_ticks = 0
	/// TRUE once try_start_action() has put an action on the controller.
	var/scene_started = FALSE
	/// TRUE once either participant climaxed during the current scene.
	var/scene_climaxed = FALSE
	/// World.time the current action started.
	var/engaged_since = 0
	/// How many times the current scene has been restarted after interruption.
	var/scene_restarts = 0

/datum/horny_ai/New(mob/living/simple_animal/hostile/new_owner)
	. = ..()
	owner = new_owner
	if(owner)
		owner.ensure_horny_gender()
		RegisterSignal(owner, COMSIG_QDELETING, PROC_REF(on_owner_deleted))
	profile = get_horny_profile_for_hunter(new_owner)
	if(!profile)
		profile = get_horny_family_profile(NONE)

/datum/horny_ai/Destroy()
	if(owner)
		UnregisterSignal(owner, COMSIG_QDELETING)
		if(owner.horny_ai == src)
			owner.horny_ai = null
	if(target)
		if(!QDELETED(target))
			UnregisterSignal(target, COMSIG_QDELETING)
		release_claim(target)
	owner = null
	target = null
	sated_target = null
	state = HORNY_AI_STATE_IDLE
	return ..()

// --- Consent and target selection ----------------------------------------------------------------

/// The HORNY_MOBS_TAG_* matching this animal's gender, or NONE for an unknown
/// gender (which cannot consent-match any player preference).
/datum/horny_ai/proc/get_owner_gender_tag()
	if(!owner)
		return NONE
	if(owner.gender == MALE)
		return HORNY_MOBS_TAG_MALES
	if(owner.gender == FEMALE)
		return HORNY_MOBS_TAG_FEMALES
	return NONE

/// TRUE when the human's horny AI preferences allow this specific animal
/// (matching gender tag AND this animal's family flag). Does not require the
/// human to be in the animal's range/client state; callers check those.
/datum/horny_ai/proc/is_selected_horny_target(mob/living/carbon/human/human)
	if(!owner || QDELETED(owner) || !profile)
		return FALSE
	if(QDELETED(human) || !istype(human, /mob/living/carbon/human))
		return FALSE
	if(human.a_intent == INTENT_HARM)
		return FALSE
	var/gender_tag = get_owner_gender_tag()
	if(!gender_tag)
		return FALSE
	var/mob_flags = human.get_cached_horny_mob_pref_flags()
	if(!(mob_flags & gender_tag))
		return FALSE
	var/family_flags = human.get_cached_horny_mob_family_flags()
	if(!(family_flags & owner.horny_family_flag))
		return FALSE
	return TRUE

/// Full target-selection check: consenting human with a client, alive, in
/// range and line of sight, not in combat mode, not already claimed.
/datum/horny_ai/proc/is_valid_horny_target(atom/maybe_target, check_claim = TRUE)
	if(!owner || QDELETED(owner) || !profile)
		return FALSE
	if(!istype(maybe_target, /mob/living/carbon/human))
		return FALSE
	var/mob/living/carbon/human/human = maybe_target
	if(QDELETED(human) || human == owner)
		return FALSE
	if(human.stat == DEAD || (human.status_flags & GODMODE))
		return FALSE
	if(!human.client)
		return FALSE
	if(human.a_intent == INTENT_HARM)
		return FALSE
	if(!isturf(human.loc))
		return FALSE
	if(owner.z != human.z)
		return FALSE
	var/distance = get_dist(owner, human)
	if(distance > profile.hunt_range)
		return FALSE
	if(owner.see_invisible < human.invisibility)
		return FALSE
	if(distance > 1 && !line_of_sight(owner, human, profile.hunt_range))
		return FALSE
	if(!is_selected_horny_target(human))
		return FALSE
	if(check_claim && !claim_available(human))
		return FALSE
	return TRUE

/// Re-checks consent while a hunt or scene is already running. This is what the
/// NPC actions call through /datum/horny_ai: target_still_consents().
/datum/horny_ai/proc/target_still_consents(mob/living/maybe_target)
	if(!owner || QDELETED(owner) || !profile)
		return FALSE
	if(owner.stat == DEAD || owner.AIStatus == AI_OFF)
		return FALSE
	if(!istype(maybe_target, /mob/living/carbon/human))
		return FALSE
	var/mob/living/carbon/human/human = maybe_target
	if(QDELETED(human) || human.stat == DEAD)
		return FALSE
	if(human.status_flags & GODMODE)
		return FALSE
	if(!human.client)
		return FALSE
	if(human.a_intent == INTENT_HARM)
		return FALSE
	if(!isturf(human.loc))
		return FALSE
	if(owner.z != human.z)
		return FALSE
	if(get_dist(owner, human) > profile.lose_range)
		return FALSE
	return is_selected_horny_target(human)

/// Closest valid consenting target in range, or null. Does not claim.
/datum/horny_ai/proc/find_horny_target()
	if(!owner || QDELETED(owner) || !profile)
		return null
	var/mob/living/carbon/human/best = null
	var/best_distance = INFINITY
	for(var/mob/living/carbon/human/candidate in view(profile.hunt_range, owner))
		if(!is_valid_horny_target(candidate, TRUE))
			continue
		var/distance = get_dist(owner, candidate)
		if(distance < best_distance)
			best = candidate
			best_distance = distance
	return best

/// Used by consider_wakeup() while the mob is AI_IDLE. TRUE when waking the
/// animal could lead to a horny hunt (or when a sated cooldown just expired and
/// the state machine should get a tick to clear it).
/datum/horny_ai/proc/has_valid_target_in_range()
	if(!owner || QDELETED(owner) || !profile)
		return FALSE
	if(state == HORNY_AI_STATE_SATED)
		return world.time >= sated_until
	if(state != HORNY_AI_STATE_IDLE)
		return TRUE
	if(world.time < next_scan_time)
		return FALSE
	return !isnull(find_horny_target())

// --- Claims --------------------------------------------------------------------------------------

/// TRUE when no other live horny AI currently holds [human].
/datum/horny_ai/proc/claim_available(mob/living/carbon/human/human)
	if(!human)
		return FALSE
	var/datum/horny_ai/claimant = GLOB.horny_ai_claims[human]
	if(!claimant || claimant == src || QDELETED(claimant))
		return TRUE
	if(QDELETED(claimant.owner) || !claimant.owner)
		return TRUE
	if(claimant.owner.horny_ai != claimant)
		return TRUE
	if(claimant.owner.AIStatus != AI_ON || claimant.owner.stat == DEAD)
		return TRUE
	if(claimant.target != human)
		return TRUE
	// A stale controller that is no longer actively hunting must not hold a claim.
	if(claimant.state != HORNY_AI_STATE_NOTICING && claimant.state != HORNY_AI_STATE_APPROACHING && claimant.state != HORNY_AI_STATE_ENGAGED)
		return TRUE
	return FALSE

/datum/horny_ai/proc/release_claim(mob/living/carbon/human/human)
	if(!human || !islist(GLOB.horny_ai_claims))
		return
	if(GLOB.horny_ai_claims[human] == src)
		GLOB.horny_ai_claims -= human

/// Registers [human] as this controller's target and active claim. Returns
/// FALSE when another controller already owns the claim.
/datum/horny_ai/proc/claim_target(mob/living/carbon/human/human)
	if(!owner || QDELETED(owner) || !human || QDELETED(human))
		return FALSE
	if(target == human)
		return TRUE
	if(!claim_available(human))
		return FALSE
	if(target)
		release_target()
	target = human
	GLOB.horny_ai_claims[human] = src
	RegisterSignal(human, COMSIG_QDELETING, PROC_REF(on_target_deleted))
	return TRUE

/// Clears the current target and its claim, and resets per-scene tracking.
/datum/horny_ai/proc/release_target()
	if(target)
		var/mob/living/carbon/human/ending = target
		target = null
		if(!QDELETED(ending))
			UnregisterSignal(ending, COMSIG_QDELETING)
		release_claim(ending)
	scene_started = FALSE
	scene_climaxed = FALSE
	engaged_since = 0
	scene_restarts = 0
	actionless_ticks = 0

// --- Signal handlers -----------------------------------------------------------------------------

/datum/horny_ai/proc/on_owner_deleted(datum/source)
	SIGNAL_HANDLER
	if(target)
		if(!QDELETED(target))
			UnregisterSignal(target, COMSIG_QDELETING)
		release_claim(target)
	var/mob/living/simple_animal/hostile/ending_owner = source
	if(istype(ending_owner) && ending_owner.horny_ai == src)
		ending_owner.horny_ai = null
	owner = null
	target = null
	sated_target = null
	state = HORNY_AI_STATE_IDLE

/datum/horny_ai/proc/on_target_deleted(datum/source)
	SIGNAL_HANDLER
	if(target == source)
		release_claim(target)
		target = null
		scene_started = FALSE
		scene_climaxed = FALSE
		engaged_since = 0
		scene_restarts = 0
		actionless_ticks = 0
		if(state != HORNY_AI_STATE_SATED && state != HORNY_AI_STATE_IDLE)
			if(owner && !QDELETED(owner))
				walk(owner, 0)
				owner.stop_automated_movement = FALSE
			state = HORNY_AI_STATE_IDLE
			next_scan_time = world.time + (profile ? profile.abort_cooldown : 15 SECONDS)
	if(sated_target == source)
		sated_target = null

// --- Damage / state helpers ----------------------------------------------------------------------

/// Total damage currently on the owner across all tracked damage channels.
/datum/horny_ai/proc/get_owner_damage_total()
	if(!owner || QDELETED(owner))
		return 0
	return owner.getBruteLoss() + owner.getFireLoss() + owner.getToxLoss() + owner.getOxyLoss() + owner.getCloneLoss()

/// TRUE when either participant climaxed since the current action started.
/datum/horny_ai/proc/did_scene_climax()
	if(!owner || QDELETED(owner) || !engaged_since)
		return FALSE
	if(owner.sexcon && owner.sexcon.last_ejaculation_time >= engaged_since)
		return TRUE
	if(target && target.sexcon && target.sexcon.last_ejaculation_time >= engaged_since)
		return TRUE
	return FALSE

/// Stops any action running on the owner's controller and clears its target.
/datum/horny_ai/proc/stop_active_action()
	if(!owner || QDELETED(owner) || !owner.sexcon)
		return
	var/datum/sex_controller/controller = owner.sexcon
	if(controller.current_action)
		controller.stop_current_action()
	controller.set_target(null)

/// Released when the hunter dies: drops the claim and any running scene so the
/// human is immediately available to other controllers and base AI.
/datum/horny_ai/proc/on_owner_death()
	if(owner && !QDELETED(owner))
		if(owner.sexcon)
			if(owner.sexcon.current_action)
				owner.sexcon.stop_current_action()
			owner.sexcon.set_target(null)
		walk(owner, 0)
		owner.stop_automated_movement = FALSE
	release_target()
	sated_target = null
	state = HORNY_AI_STATE_IDLE
	next_scan_time = world.time + (profile ? profile.abort_cooldown : 15 SECONDS)
	last_owner_damage = 0

// --- Hunting -------------------------------------------------------------------------------------

/// Starts the telegraph for a newly selected target.
/datum/horny_ai/proc/begin_hunt(mob/living/carbon/human/human)
	if(!owner || QDELETED(owner) || !human || QDELETED(human) || !profile)
		return FALSE
	if(!claim_target(human))
		return FALSE
	owner.LosePatience()
	owner.LoseTarget()
	owner.stop_automated_movement = TRUE
	owner.face_atom(human)
	walk(owner, 0)
	state = HORNY_AI_STATE_NOTICING
	notice_until = world.time + max(profile.notice_time, 0)
	last_owner_damage = get_owner_damage_total()
	scene_started = FALSE
	scene_climaxed = FALSE
	scene_restarts = 0
	actionless_ticks = 0
	engaged_since = 0
	owner.visible_message(span_boldwarning(profile.get_notice_message(owner, human)))
	return TRUE

/// Picks a viable act and hands it to the owner's sexcon controller.
/datum/horny_ai/proc/try_start_npc_action()
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !owner.sexcon)
		return FALSE
	var/list/choices = get_horny_actor_act_choices(owner, target)
	if(!length(choices))
		return FALSE
	var/list/valid = list()
	for(var/action_type in choices)
		if(owner.sexcon.can_perform_action(action_type))
			valid += action_type
	if(!length(valid))
		return FALSE
	var/chosen = pick(valid)
	if(!chosen)
		return FALSE
	owner.sexcon.force = clamp(profile.force_setting, SEX_FORCE_MIN, SEX_FORCE_MAX)
	owner.sexcon.speed = clamp(profile.speed_setting, SEX_SPEED_MIN, SEX_SPEED_MAX)
	owner.sexcon.try_start_action(chosen)
	return owner.sexcon.current_action == chosen

/// Runs one tick while the animal is adjacent to its target. Starts or resumes
/// the act, tracks climaxes and restarts, and aborts cleanly.
/datum/horny_ai/proc/process_engaged_tick()
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !owner.sexcon)
		return FALSE
	var/datum/sex_controller/controller = owner.sexcon
	if(controller.current_action)
		if(!scene_started)
			scene_started = TRUE
			engaged_since = world.time
			actionless_ticks = 0
		if(!scene_climaxed && did_scene_climax())
			scene_climaxed = TRUE
		return TRUE
	// No action is running any more: the loop either finished or was interrupted.
	if(scene_started)
		if(!scene_climaxed && did_scene_climax())
			scene_climaxed = TRUE
		if(scene_climaxed)
			enter_sated()
			return FALSE
		// Interrupted without a climax: step back if the target moved, or retry.
		if(!target_still_consents(target))
			abort_hunt(HORNY_AI_ABORT_CONSENT, TRUE)
			return FALSE
		if(!owner.Adjacent(target))
			state = HORNY_AI_STATE_APPROACHING
			scene_started = FALSE
			walk_to(owner, target, 1, owner.move_to_delay)
			return TRUE
		scene_restarts++
		if(scene_restarts > max(profile.max_scene_restarts, 0))
			abort_hunt(HORNY_AI_ABORT_ACTION_FAILED, TRUE)
			return FALSE
		scene_started = FALSE
		actionless_ticks = 0
	if(owner.Adjacent(target))
		walk(owner, 0)
		owner.face_atom(target)
		controller.set_target(target)
		if(try_start_npc_action())
			scene_started = TRUE
			engaged_since = world.time
			actionless_ticks = 0
			if(did_scene_climax())
				scene_climaxed = TRUE
			return TRUE
	actionless_ticks++
	if(actionless_ticks >= max(profile.actionless_abort_ticks, 1))
		abort_hunt(HORNY_AI_ABORT_ACTION_FAILED, TRUE)
		return FALSE
	return TRUE

/// Ends a successful scene: releases the claim, keeps the target protected from
/// ordinary hostile aggro during the sated cooldown, and lets base AI resume.
/datum/horny_ai/proc/enter_sated()
	if(!owner || QDELETED(owner))
		return
	var/mob/living/carbon/human/ending = target
	walk(owner, 0)
	owner.stop_automated_movement = FALSE
	if(ending && !QDELETED(ending))
		owner.face_atom(ending)
		owner.visible_message(span_notice(profile.get_sated_message(owner, ending, FALSE)))
	var/datum/sex_controller/controller = owner.sexcon
	if(controller)
		if(controller.current_action)
			controller.stop_current_action()
		controller.set_target(null)
	sated_target = (ending && !QDELETED(ending)) ? ending : null
	sated_until = world.time + max(profile.sated_duration, 5 SECONDS)
	state = HORNY_AI_STATE_SATED
	next_scan_time = sated_until
	last_owner_damage = 0
	release_target()

/// Abandons the current hunt, releasing the claim and entering a short cooldown.
/datum/horny_ai/proc/abort_hunt(reason = HORNY_AI_ABORT_NONE, show_message = TRUE)
	var/mob/living/carbon/human/ending = target
	stop_active_action()
	if(owner && !QDELETED(owner))
		walk(owner, 0)
		owner.stop_automated_movement = FALSE
		if(show_message && ending && !QDELETED(ending))
			switch(reason)
				if(HORNY_AI_ABORT_OWNER_DAMAGE)
					owner.visible_message(span_danger(profile.get_flinch_message(owner, ending)))
				if(HORNY_AI_ABORT_CONSENT)
					owner.visible_message(span_warning(profile.get_break_off_message(owner, ending)))
				if(HORNY_AI_ABORT_RANGE, HORNY_AI_ABORT_ACTION_FAILED)
					owner.visible_message(span_notice(profile.get_unsatisfied_message(owner)))
				if(HORNY_AI_ABORT_TARGET_DEAD)
					owner.visible_message(span_notice(profile.get_unsatisfied_message(owner)))
	release_target()
	state = HORNY_AI_STATE_IDLE
	next_scan_time = world.time + (profile ? profile.abort_cooldown : 15 SECONDS)
	last_owner_damage = 0

/// Called by handle_automated_action() every NPC tick. Returns TRUE when the
/// horny AI handled this tick and the base hostile AI should be skipped.
/datum/horny_ai/proc/process_tick()
	if(!owner || QDELETED(owner) || !profile)
		return FALSE
	if(owner.stat == DEAD)
		on_owner_death()
		return FALSE
	if(owner.AIStatus != AI_ON)
		if(state != HORNY_AI_STATE_IDLE)
			abort_hunt(HORNY_AI_ABORT_OWNER_DOWN, FALSE)
		return FALSE

	if(state == HORNY_AI_STATE_SATED)
		if(sated_target && QDELETED(sated_target))
			sated_target = null
		if(world.time < sated_until)
			return FALSE
		state = HORNY_AI_STATE_IDLE
		sated_target = null
		next_scan_time = world.time

	if(state == HORNY_AI_STATE_IDLE)
		if(owner.stat != CONSCIOUS || owner.incapacitated())
			return FALSE
		if(world.time < next_scan_time)
			return FALSE
		next_scan_time = world.time + (profile.scan_cooldown || 5 SECONDS)
		var/mob/living/carbon/human/found = find_horny_target()
		if(!found)
			return FALSE
		return begin_hunt(found)

	// NOTICING / APPROACHING / ENGAGED
	if(owner.stat != CONSCIOUS || owner.incapacitated())
		abort_hunt(HORNY_AI_ABORT_OWNER_DOWN, FALSE)
		return FALSE

	var/damage_now = get_owner_damage_total()
	if(damage_now > last_owner_damage + 0.5)
		last_owner_damage = damage_now
		abort_hunt(HORNY_AI_ABORT_OWNER_DAMAGE, TRUE)
		return FALSE
	last_owner_damage = damage_now

	if(!target || QDELETED(target))
		abort_hunt(HORNY_AI_ABORT_TARGET_DEAD, TRUE)
		return FALSE
	if(owner.z != target.z || get_dist(owner, target) > profile.lose_range || !isturf(target.loc))
		abort_hunt(HORNY_AI_ABORT_RANGE, TRUE)
		return FALSE
	if(!target_still_consents(target))
		if(target.stat == DEAD)
			abort_hunt(HORNY_AI_ABORT_TARGET_DEAD, TRUE)
		else
			abort_hunt(HORNY_AI_ABORT_CONSENT, TRUE)
		return FALSE
	// Another controller may have taken over while this one was paused.
	if(!claim_available(target))
		abort_hunt(HORNY_AI_ABORT_ACTION_FAILED, FALSE)
		return FALSE

	if(state == HORNY_AI_STATE_NOTICING)
		if(world.time < notice_until)
			owner.face_atom(target)
			return TRUE
		state = HORNY_AI_STATE_APPROACHING

	if(state == HORNY_AI_STATE_APPROACHING)
		if(owner.Adjacent(target))
			state = HORNY_AI_STATE_ENGAGED
			walk(owner, 0)
			owner.face_atom(target)
			if(owner.sexcon)
				owner.sexcon.set_target(target)
			process_engaged_tick()
			return TRUE
		walk_to(owner, target, 1, owner.move_to_delay)
		return TRUE

	if(state == HORNY_AI_STATE_ENGAGED)
		process_engaged_tick()
		return TRUE

	return FALSE

// --- Nonlethal handling --------------------------------------------------------------------------

/// TRUE when the human has any horny AI preference enabled but is not a match
/// for this animal, and has asked nonmatching horny mobs to be nonlethal.
/datum/horny_ai/proc/can_use_nonlethal_sparing(mob/living/carbon/human/human)
	if(!human || QDELETED(human) || human.stat == DEAD)
		return FALSE
	if(!human.client || (human.status_flags & GODMODE))
		return FALSE
	if(!human.get_cached_nonmatching_horny_mobs_are_nonlethal())
		return FALSE
	if(!human.get_cached_horny_mob_pref_flags())
		return FALSE
	if(is_selected_horny_target(human))
		return FALSE
	return TRUE

/// TRUE when the base hostile AI must not maul [maybe_target]: a claimed target,
/// a recently sated partner, any human this animal may still couple with, or a
/// nonmatching player protected by the nonlethal preference. Never applies in
/// harm intent, so a player who chooses combat can still be fought normally.
/datum/horny_ai/proc/should_spare_human(atom/maybe_target)
	if(!owner || QDELETED(owner) || !profile)
		return FALSE
	if(!istype(maybe_target, /mob/living/carbon/human))
		return FALSE
	var/mob/living/carbon/human/human = maybe_target
	if(QDELETED(human) || human == owner || human.stat == DEAD)
		return FALSE
	if(human.status_flags & GODMODE)
		return FALSE
	if(!human.client)
		return FALSE
	if(human.a_intent == INTENT_HARM)
		return FALSE
	if(target == human)
		return TRUE
	if(sated_target == human && world.time < sated_until)
		return TRUE
	if(is_valid_horny_target(human, FALSE))
		return TRUE
	if(can_use_nonlethal_sparing(human))
		return TRUE
	return FALSE

/// Brief, rate-limited message when the AttackingTarget guard spares someone.
/datum/horny_ai/proc/show_spare_message(atom/maybe_target)
	if(!owner || QDELETED(owner) || !profile || !istype(maybe_target, /mob/living/carbon/human))
		return
	if(last_spare_message_time && last_spare_message_time + 10 SECONDS > world.time)
		return
	last_spare_message_time = world.time
	var/mob/living/carbon/human/human = maybe_target
	owner.visible_message(span_notice(profile.get_spare_message(owner, human)))
