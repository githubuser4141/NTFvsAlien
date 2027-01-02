// Consent-aware "horny" AI controller for NTF's hostile simple animals.
//
// Adapted from sheetofseaweed/Rivermist-Hollow-Vanderlin:
//   rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_hunt.dm
//   rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_tactics.dm
//   rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_handless.dm
//   rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_prep_steps.dm
//   rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_reactions.dm
//   rivermist-ref/modular_rmh/code/datums/ai/horny_ai/horny_danger.dm
//   rivermist-ref/modular_rmh/code/datums/ai/horny_ai/find_potential_horny_targets.dm
//   rivermist-ref/code/datums/ai/targetting_datum/simpe_targetting_datum.dm
//
// NTF has no Vanderlin ai_controller/behavior-tree framework, stats, grabs or
// clothing strip API. This focused state machine is driven from
// /mob/living/simple_animal/hostile's existing handle_automated_action() loop
// (see horny_ai_hooks.dm) and uses the old /datum/sex_controller API
// (set_target + try_start_action). Everything that would need a blocking
// do_after or the AI framework is done as a non-blocking tick step instead, so
// one hunter never stalls SSnpcpool.
//
// Ported hunt behaviour: notice/telegraph, circling, pounce + catch knockdown,
// pack call with supporting packmates and a hand-off when the leader finishes,
// disarm/strip prep steps using NTF's clothing slots, and hurt-based enrage or
// flee break-offs. Reference features that need the Vanderlin scene/framework
// (grab ladder, restraints, knotting, lures, oviposition, scent, temper/lust
// reaction board) are intentionally not ported here.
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
#define HORNY_AI_STATE_SUPPORTING 5
#define HORNY_AI_STATE_FLEEING 6

#define HORNY_AI_ABORT_NONE 0
#define HORNY_AI_ABORT_CONSENT 1
#define HORNY_AI_ABORT_RANGE 2
#define HORNY_AI_ABORT_OWNER_DAMAGE 3
#define HORNY_AI_ABORT_TARGET_DEAD 4
#define HORNY_AI_ABORT_ACTION_FAILED 5
#define HORNY_AI_ABORT_OWNER_DOWN 6

/// Living humans currently claimed by a horny AI: human -> /datum/horny_ai.
/// Kept global so two hunters never pick the same human at once. Packmates
/// shadow a claimed target without claiming it; only the leader holds it.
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
	/// Target this controller is shadowing as a pack supporter (no claim).
	var/mob/living/carbon/human/support_target
	/// Leader controller whose hunt this controller is supporting.
	var/datum/horny_ai/support_leader
	/// World.time the support shadowing ends.
	var/support_until = 0
	/// Last target this controller fled from, for break-off movement.
	var/mob/living/carbon/human/flee_from
	/// World.time the current flee ends.
	var/flee_until = 0
	/// World.time the next pounce may start.
	var/pounce_cooldown_until = 0
	/// World.time the current circling detour ends; 0 when not circling.
	var/circle_until = 0
	/// TRUE once the one circling detour per hunt was tried.
	var/circle_attempted = FALSE
	/// TRUE once the one catch/bear-down roll per hunt was made.
	var/catch_attempted = FALSE
	/// Disarm attempts made this hunt.
	var/prep_disarm_attempts = 0
	/// Strip attempts started this hunt.
	var/prep_strip_attempts = 0
	/// Piece currently being tugged off, or null.
	var/obj/item/prep_strip_item
	/// World.time the current strip completes.
	var/prep_strip_until = 0
	/// TRUE once catch/disarm/strip prep for this hunt is over.
	var/prelude_done = FALSE
	/// TRUE once this hunt called the pack.
	var/pack_called = FALSE
	/// Throttles target-hurt flinch lines.
	var/last_flinch_time = 0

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
	if(support_target)
		if(!QDELETED(support_target))
			UnregisterSignal(support_target, COMSIG_QDELETING)
	owner = null
	target = null
	sated_target = null
	support_target = null
	support_leader = null
	flee_from = null
	prep_strip_item = null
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
/// animal could lead to a horny hunt (or when a support/sated state has work).
/datum/horny_ai/proc/has_valid_target_in_range()
	if(!owner || QDELETED(owner) || !profile)
		return FALSE
	if(state == HORNY_AI_STATE_SUPPORTING)
		return !QDELETED(support_target) && is_selected_horny_target(support_target)
	if(state == HORNY_AI_STATE_FLEEING)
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

/// Resets every per-hunt field (but not the current target or claim).
/datum/horny_ai/proc/reset_scene_state()
	scene_started = FALSE
	scene_climaxed = FALSE
	engaged_since = 0
	scene_restarts = 0
	actionless_ticks = 0
	catch_attempted = FALSE
	prep_disarm_attempts = 0
	prep_strip_attempts = 0
	prep_strip_item = null
	prep_strip_until = 0
	prelude_done = FALSE
	pounce_cooldown_until = 0
	circle_until = 0
	circle_attempted = FALSE
	pack_called = FALSE
	last_flinch_time = 0

/// Clears the current target and its claim, and resets per-scene tracking.
/datum/horny_ai/proc/release_target()
	if(target)
		var/mob/living/carbon/human/ending = target
		target = null
		if(!QDELETED(ending))
			UnregisterSignal(ending, COMSIG_QDELETING)
		release_claim(ending)
	reset_scene_state()

// --- Signal handlers -----------------------------------------------------------------------------

/datum/horny_ai/proc/on_owner_deleted(datum/source)
	SIGNAL_HANDLER
	if(target)
		if(!QDELETED(target))
			UnregisterSignal(target, COMSIG_QDELETING)
		release_claim(target)
	if(support_target)
		if(!QDELETED(support_target))
			UnregisterSignal(support_target, COMSIG_QDELETING)
	var/mob/living/simple_animal/hostile/ending_owner = source
	if(istype(ending_owner) && ending_owner.horny_ai == src)
		ending_owner.horny_ai = null
	owner = null
	target = null
	sated_target = null
	support_target = null
	support_leader = null
	flee_from = null
	prep_strip_item = null
	state = HORNY_AI_STATE_IDLE

/datum/horny_ai/proc/on_target_deleted(datum/source)
	SIGNAL_HANDLER
	if(support_target == source)
		clear_support()
	if(flee_from == source)
		flee_from = null
	if(target == source)
		release_claim(target)
		target = null
		reset_scene_state()
		if(state == HORNY_AI_STATE_NOTICING || state == HORNY_AI_STATE_APPROACHING || state == HORNY_AI_STATE_ENGAGED)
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

/// Fraction of the owner's maximum health that is currently missing, 0..1.
/datum/horny_ai/proc/get_owner_hurt_fraction()
	if(!owner || QDELETED(owner) || owner.maxHealth <= 0)
		return 0
	return clamp(1 - (owner.health / owner.maxHealth), 0, 1)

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

/// Releases a pending strip without dropping anything.
/datum/horny_ai/proc/clear_pending_strip()
	prep_strip_item = null
	prep_strip_until = 0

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
	if(support_target)
		if(!QDELETED(support_target))
			UnregisterSignal(support_target, COMSIG_QDELETING)
	support_target = null
	support_leader = null
	support_until = 0
	flee_from = null
	flee_until = 0
	release_target()
	sated_target = null
	state = HORNY_AI_STATE_IDLE
	next_scan_time = world.time + (profile ? profile.abort_cooldown : 15 SECONDS)
	last_owner_damage = 0

// --- Pack calls and supporters -------------------------------------------------------------------

/// Calls nearby same-kind, horny-enabled packmates to shadow [human] while this
/// controller leads the hunt. Each packmate runs its own consent check; a
/// packmate never claims the target or starts an act while supporting. Returns
/// how many packmates answered.
/datum/horny_ai/proc/call_pack(mob/living/carbon/human/human)
	if(!owner || QDELETED(owner) || !profile || !profile.pack_call || pack_called)
		return 0
	if(!istype(human, /mob/living/carbon/human) || QDELETED(human))
		return 0
	pack_called = TRUE
	owner.visible_message(span_danger(profile.get_pack_call_message(owner, human)), null, span_hear(profile.get_pack_call_hear_message(owner)))
	var/max_allies = max(profile.pack_cap - 1, 0)
	if(max_allies <= 0)
		return 0
	var/answered = 0
	for(var/mob/living/simple_animal/hostile/mate in range(profile.pack_range, owner))
		if(answered >= max_allies)
			break
		if(mate == owner || QDELETED(mate) || mate.stat != CONSCIOUS || mate.ckey)
			continue
		if(mate.AIStatus == AI_OFF || mate.AIStatus == AI_Z_OFF)
			continue
		if(!isturf(mate.loc) || mate.target)
			continue
		if(!mate.horny_ai_enabled || !profile.can_pack_with(mate))
			continue
		var/datum/horny_ai/mate_ai = mate.get_or_create_horny_ai()
		if(!mate_ai || mate_ai == src || QDELETED(mate_ai))
			continue
		if(mate_ai.state != HORNY_AI_STATE_IDLE)
			continue
		if(mate_ai.target || mate_ai.support_target)
			continue
		if(!mate_ai.is_selected_horny_target(human))
			continue
		if(!mate_ai.begin_support(src, human))
			continue
		answered++
	return answered

/// Joins [leader]'s hunt as a supporter shadowing [human]. Supporters keep their
/// own consent gate and never hold the target's claim.
/datum/horny_ai/proc/begin_support(datum/horny_ai/leader, mob/living/carbon/human/human)
	if(!owner || QDELETED(owner) || !profile || !leader || QDELETED(leader))
		return FALSE
	if(owner.ckey || owner.AIStatus == AI_OFF || owner.AIStatus == AI_Z_OFF)
		return FALSE
	if(!isturf(owner.loc))
		return FALSE
	if(!istype(human, /mob/living/carbon/human) || QDELETED(human))
		return FALSE
	if(state != HORNY_AI_STATE_IDLE)
		return FALSE
	if(!is_selected_horny_target(human))
		return FALSE
	clear_support(FALSE)
	if(target)
		release_target()
	support_target = human
	support_leader = leader
	support_until = world.time + max(profile.pack_support_duration, 5 SECONDS)
	state = HORNY_AI_STATE_SUPPORTING
	RegisterSignal(human, COMSIG_QDELETING, PROC_REF(on_target_deleted))
	owner.LosePatience()
	owner.LoseTarget()
	owner.stop_automated_movement = TRUE
	last_owner_damage = get_owner_damage_total()
	if(owner.AIStatus == AI_IDLE)
		owner.toggle_ai(AI_ON)
	return TRUE

/// Leaves pack support and returns to idle, optionally releasing our movement.
/datum/horny_ai/proc/clear_support(stop_movement = TRUE)
	if(support_target)
		if(!QDELETED(support_target))
			UnregisterSignal(support_target, COMSIG_QDELETING)
		support_target = null
	support_leader = null
	support_until = 0
	if(state == HORNY_AI_STATE_SUPPORTING)
		state = HORNY_AI_STATE_IDLE
	if(stop_movement && owner && !QDELETED(owner))
		walk(owner, 0)
		owner.stop_automated_movement = FALSE

/// One tick of shadowing the leader's target. When the leader finishes or
/// dies, the claim opens and the supporter takes over its own hunt.
/datum/horny_ai/proc/process_support_tick()
	if(!owner || QDELETED(owner) || !profile || !support_target || QDELETED(support_target))
		clear_support()
		return FALSE
	if(owner.stat != CONSCIOUS || owner.incapacitated() || owner.AIStatus != AI_ON)
		clear_support()
		return FALSE
	var/mob/living/carbon/human/human = support_target
	if(human.stat == DEAD || !isturf(human.loc) || owner.z != human.z || get_dist(owner, human) > profile.lose_range + profile.pack_range)
		clear_support()
		return FALSE
	var/damage_now = get_owner_damage_total()
	if(damage_now > last_owner_damage + 0.5)
		clear_support()
		return FALSE
	last_owner_damage = damage_now
	if(!target_still_consents(human))
		clear_support()
		return FALSE
	if(world.time >= support_until)
		clear_support()
		next_scan_time = world.time + profile.abort_cooldown
		return FALSE
	var/datum/horny_ai/leader = support_leader
	var/leader_ok = leader && !QDELETED(leader) && leader.owner && !QDELETED(leader.owner) && leader.target == human && (leader.state == HORNY_AI_STATE_NOTICING || leader.state == HORNY_AI_STATE_APPROACHING || leader.state == HORNY_AI_STATE_ENGAGED)
	if(!leader_ok)
		var/datum/horny_ai/claimant = GLOB.horny_ai_claims[human]
		if(claimant && claimant != src && !QDELETED(claimant) && claimant.owner && !QDELETED(claimant.owner) && claimant.target == human && profile.can_pack_with(claimant.owner) && (claimant.state == HORNY_AI_STATE_NOTICING || claimant.state == HORNY_AI_STATE_APPROACHING || claimant.state == HORNY_AI_STATE_ENGAGED))
			support_leader = claimant
			leader = claimant
			leader_ok = TRUE
		else if(is_valid_horny_target(human))
			clear_support()
			return begin_hunt(human)
		else
			clear_support()
			return FALSE
	if(owner.Adjacent(human) || get_dist(owner, human) <= max(profile.pack_support_distance, 1))
		walk(owner, 0)
		owner.face_atom(human)
		return TRUE
	walk_to(owner, human, max(profile.pack_support_distance, 1), owner.move_to_delay)
	return TRUE

// --- Break-off / flee ----------------------------------------------------------------------------

/// Abandons the current hunt and retreats from [from_target] for profile.flee_time.
/// The caller shows the flinch line; the claim is released immediately so the
/// human is not left blocked by a fleeing controller.
/datum/horny_ai/proc/begin_flee(mob/living/carbon/human/from_target)
	if(!owner || QDELETED(owner))
		return
	stop_active_action()
	clear_pending_strip()
	flee_from = (from_target && !QDELETED(from_target)) ? from_target : null
	flee_until = world.time + max(profile ? profile.flee_time : 4 SECONDS, 1 SECONDS)
	release_target()
	state = HORNY_AI_STATE_FLEEING
	owner.stop_automated_movement = TRUE
	last_owner_damage = get_owner_damage_total()

/// One tick of a break-off retreat, walking away from the last target.
/datum/horny_ai/proc/process_flee_tick()
	if(!owner || QDELETED(owner))
		return FALSE
	if(owner.stat != CONSCIOUS || owner.incapacitated() || owner.AIStatus != AI_ON || world.time >= flee_until)
		end_flee()
		return FALSE
	if(flee_from && !QDELETED(flee_from) && isturf(flee_from.loc) && isturf(owner.loc) && owner.z == flee_from.z)
		var/direction = get_dir(flee_from, owner)
		var/flee_range = max(profile ? profile.flee_distance : 5, 1)
		if(direction)
			var/turf/away = get_ranged_target_turf(owner, direction, flee_range)
			if(isturf(away) && !away.density)
				walk_to(owner, away, 1, owner.move_to_delay)
			else
				walk_away(owner, flee_from, flee_range, owner.move_to_delay)
		else
			walk(owner, 0)
	else
		walk(owner, 0)
	return TRUE

/// Ends a break-off retreat and hands the mob back to its own idle scan/base AI.
/datum/horny_ai/proc/end_flee()
	if(owner && !QDELETED(owner))
		walk(owner, 0)
		owner.stop_automated_movement = FALSE
	flee_from = null
	flee_until = 0
	state = HORNY_AI_STATE_IDLE
	next_scan_time = world.time + (profile ? profile.abort_cooldown : 15 SECONDS)
	last_owner_damage = 0

/// Handles new damage while a hunt is active: ENRAGE families shrug it off until
/// flee_limit, FLEE families run once hurt_limit is reached, and the rest fall
/// back to the original NTF abort-on-damage behaviour.
/datum/horny_ai/proc/handle_owner_hurt()
	if(!owner || QDELETED(owner) || !profile)
		return
	var/hurt = get_owner_hurt_fraction()
	if(profile.break_off_mode == HORNY_AI_BREAK_OFF_ENRAGE)
		if(target && !QDELETED(target))
			if(hurt >= profile.flee_limit)
				owner.visible_message(span_danger(profile.get_flinch_message(owner, target)))
				begin_flee(target)
				return
			if(!last_flinch_time || world.time >= last_flinch_time + 2 SECONDS)
				last_flinch_time = world.time
				owner.visible_message(span_danger(profile.get_flinch_message(owner, target)))
		return
	if(profile.break_off_mode == HORNY_AI_BREAK_OFF_FLEE && target && !QDELETED(target) && hurt >= profile.hurt_limit)
		owner.visible_message(span_danger(profile.get_flinch_message(owner, target)))
		begin_flee(target)
		return
	abort_hunt(HORNY_AI_ABORT_OWNER_DAMAGE, TRUE)

// --- Hunting -------------------------------------------------------------------------------------

/// Starts the telegraph for a newly selected target.
/datum/horny_ai/proc/begin_hunt(mob/living/carbon/human/human)
	if(!owner || QDELETED(owner) || !human || QDELETED(human) || !profile)
		return FALSE
	if(!claim_target(human))
		return FALSE
	reset_scene_state()
	owner.LosePatience()
	owner.LoseTarget()
	owner.stop_automated_movement = TRUE
	owner.face_atom(human)
	walk(owner, 0)
	state = HORNY_AI_STATE_NOTICING
	notice_until = world.time + max(profile.notice_time, 0)
	last_owner_damage = get_owner_damage_total()
	owner.visible_message(span_boldwarning(profile.get_notice_message(owner, human)))
	call_pack(human)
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

// --- Catch / prep steps --------------------------------------------------------------------------

/// Held item to knock out of the target's hands: a gun or weapon first, else anything held.
/datum/horny_ai/proc/get_disarmable_target_item()
	if(!target || !ishuman(target))
		return null
	var/mob/living/carbon/human/human = target
	var/obj/item/fallback
	for(var/obj/item/held as anything in human.get_held_items())
		if(!held || QDELETED(held))
			continue
		if(HAS_TRAIT(held, TRAIT_NODROP))
			continue
		if(istype(held, /obj/item/weapon))
			return held
		if(!fallback)
			fallback = held
	return fallback

/// One instant disarm attempt with the reference's 30%-ish success flavour.
/datum/horny_ai/proc/try_disarm_target(obj/item/item)
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !item || QDELETED(item) || !profile)
		return FALSE
	owner.face_atom(target)
	owner.do_attack_animation(target, null, null, TRUE)
	if(prob(clamp(profile.disarm_chance, 0, 100)))
		if(target.dropItemToGround(item))
			if(!QDELETED(item))
				owner.visible_message(span_danger(profile.get_disarm_message(owner, target, item)))
			else
				owner.visible_message(span_danger("[owner] knocks [target]'s held item away!"))
			return TRUE
	if(!QDELETED(item))
		owner.visible_message(span_danger(profile.get_disarm_miss_message(owner, target, item)))
	return FALSE

/// Next piece of clothing to pull off: groin blockers first (uniform, underwear,
/// suit, then a blocking undershirt), then a mouth cover when the profile allows.
/datum/horny_ai/proc/get_strip_candidate()
	if(!owner || QDELETED(owner) || !profile || !target || !ishuman(target))
		return null
	var/mob/living/carbon/human/human = target
	var/list/blockers = list()
	if(istype(human.w_uniform) && !human.w_uniform.shows_bottom_genital)
		blockers += human.w_uniform
	if(human.w_underwear)
		blockers += human.w_underwear
	var/obj/item/suit_item = human.wear_suit
	if(istype(suit_item, /obj/item/clothing))
		var/obj/item/clothing/suit_clothing = suit_item
		if(!suit_clothing.shows_bottom_genital)
			blockers += suit_clothing
	var/obj/item/shirt_item = human.w_undershirt
	if(istype(shirt_item, /obj/item/clothing))
		var/obj/item/clothing/shirt_clothing = shirt_item
		if(shirt_clothing.blocks_bottom_genital)
			blockers += shirt_clothing
	for(var/obj/item/blocker as anything in blockers)
		if(!blocker || QDELETED(blocker) || blocker.loc != human)
			continue
		if(istype(blocker, /obj/item/clothing/mask/facehugger))
			continue
		if(HAS_TRAIT(blocker, TRAIT_NODROP))
			continue
		if(!blocker.canStrip(owner, human))
			continue
		return blocker
	if(profile.strip_mouth_cover && human.wear_mask)
		var/obj/item/mouth_cover = human.wear_mask
		if(mouth_cover.loc == human && !istype(mouth_cover, /obj/item/clothing/mask/facehugger) && !HAS_TRAIT(mouth_cover, TRAIT_NODROP) && mouth_cover.canStrip(owner, human))
			return mouth_cover
	return null

/// Begins tugging a piece off; the drop completes after profile.strip_time ticks.
/datum/horny_ai/proc/start_strip(obj/item/item)
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !item || !profile)
		return
	prep_strip_item = item
	prep_strip_until = world.time + max(profile.strip_time, 0.5 SECONDS)
	owner.face_atom(target)
	owner.visible_message(span_warning(profile.get_strip_start_message(owner, target, item)))

/// Completes a pending strip if the piece is still worn and the target still consents.
/datum/horny_ai/proc/finish_pending_strip()
	var/obj/item/item = prep_strip_item
	prep_strip_item = null
	prep_strip_until = 0
	if(!item || QDELETED(item) || !owner || QDELETED(owner) || !target || QDELETED(target) || !profile)
		return FALSE
	if(item.loc != target || !owner.Adjacent(target))
		return FALSE
	if(!target_still_consents(target))
		return FALSE
	if(HAS_TRAIT(item, TRAIT_NODROP))
		return FALSE
	if(!item.canStrip(owner, target))
		return FALSE
	var/item_name = item.name
	if(!target.dropItemToGround(item))
		return FALSE
	if(!QDELETED(item))
		owner.visible_message(span_warning(profile.get_strip_message(owner, target, item)))
	else
		owner.visible_message(span_warning("[owner] tears [target]'s [item_name] loose!"))
	return TRUE

/// The catch that puts a standing target on the ground. Uses the reference's
/// handless bear-down beat: one roll, a knockdown on success, a miss line otherwise.
/datum/horny_ai/proc/attempt_catch_knockdown()
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !profile)
		return FALSE
	if(!owner.Adjacent(target))
		return FALSE
	owner.face_atom(target)
	owner.do_attack_animation(target, null, null, TRUE)
	var/chance = clamp(profile.knockdown_chance, 0, 95)
	if(chance <= 0 || !prob(chance + rand(-5, 5)))
		owner.visible_message(span_danger(profile.get_bear_down_miss_message(owner, target)), null, span_hear("I hear a scuffle."))
		return FALSE
	var/knocked = FALSE
	if(profile.knockdown_time > 0)
		target.Knockdown(profile.knockdown_time)
		knocked = target.IsKnockdown()
	if(profile.immobilize_time > 0)
		target.Immobilize(profile.immobilize_time)
		knocked = knocked || target.IsImmobilized()
	if(profile.knockdown_time > 0 && !knocked)
		owner.visible_message(span_danger(profile.get_bear_down_miss_message(owner, target)), null, span_hear("I hear a scuffle."))
		return FALSE
	owner.visible_message(span_danger(profile.get_bear_down_message(owner, target)), null, span_hear("I hear a body hit the ground."))
	return TRUE

/// One non-blocking prep tick: disarm, then catch/bear-down, then strip. Returns
/// TRUE while prep is still under way, FALSE once it is done and the act may start.
/datum/horny_ai/proc/process_prelude_tick()
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !profile)
		return TRUE
	if(!owner.Adjacent(target))
		return TRUE
	owner.face_atom(target)
	if(profile.disarms && prep_disarm_attempts < max(profile.max_disarm_attempts, 0))
		var/obj/item/held = get_disarmable_target_item()
		if(held)
			prep_disarm_attempts++
			try_disarm_target(held)
			return TRUE
	if(!catch_attempted)
		catch_attempted = TRUE
		if(profile.knockdown_chance > 0 && !target.IsKnockdown() && !target.lying_angle)
			attempt_catch_knockdown()
			return TRUE
		if((profile.knockdown_chance > 0 || profile.pounces) && (target.IsKnockdown() || target.lying_angle))
			// Already down: settle onto them instead of rolling again.
			owner.visible_message(span_danger(profile.get_hold_message(owner, target)), null, span_hear("I hear a body scuffle."))
	if(profile.strips_clothes && prep_strip_attempts < max(profile.max_prep_strips, 0))
		if(prep_strip_item)
			if(world.time < prep_strip_until)
				return TRUE
			finish_pending_strip()
			return TRUE
		var/obj/item/stripping = get_strip_candidate()
		if(stripping)
			prep_strip_attempts++
			start_strip(stripping)
			return TRUE
	prelude_done = TRUE
	return FALSE

// --- Approach tactics ----------------------------------------------------------------------------

/// Works round to the target's back before closing, once per hunt. TRUE while
/// the detour is on.
/datum/horny_ai/proc/try_circle_tactic()
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !profile || !profile.circles_behind)
		return FALSE
	var/distance = get_dist(owner, target)
	if(distance <= 1 || distance > profile.circle_range)
		return FALSE
	if(!circle_attempted)
		if(get_dir(target, owner) != target.dir)
			return FALSE
		var/turf/behind = get_step(target, turn(target.dir, 180))
		if(!behind || behind.density || behind == get_turf(owner))
			return FALSE
		circle_attempted = TRUE
		circle_until = world.time + max(profile.circle_time, 1 SECONDS)
		owner.face_atom(target)
		walk_to(owner, behind, 1, owner.move_to_delay)
		return TRUE
	if(world.time >= circle_until)
		circle_until = 0
		return FALSE
	if(get_dir(target, owner) != target.dir)
		circle_until = 0
		return FALSE
	var/turf/behind = get_step(target, turn(target.dir, 180))
	if(!behind || behind.density || behind == get_turf(owner))
		circle_until = 0
		return FALSE
	walk_to(owner, behind, 1, owner.move_to_delay)
	return TRUE

/// Pounces the last few tiles with NTF's own step movement (there is no generic
/// jump_action on simple animals) and closes to catch range. TRUE when it moved.
/datum/horny_ai/proc/try_pounce_tactic()
	if(!owner || QDELETED(owner) || !target || QDELETED(target) || !profile || !profile.pounces)
		return FALSE
	var/distance = get_dist(owner, target)
	if(distance < 2 || distance > profile.pounce_range)
		return FALSE
	if(world.time < pounce_cooldown_until)
		return FALSE
	if(!line_of_sight(owner, target, profile.pounce_range))
		return FALSE
	pounce_cooldown_until = world.time + max(profile.pounce_cooldown, 1 SECONDS)
	owner.face_atom(target)
	owner.visible_message(span_danger(profile.get_pounce_message(owner, target)))
	owner.do_attack_animation(target, null, null, TRUE)
	for(var/i in 1 to min(profile.pounce_range, 3))
		if(owner.Adjacent(target))
			break
		step_towards(owner, target)
	return TRUE

// --- Engaged scene -------------------------------------------------------------------------------

/// Runs one tick while the animal is adjacent to its target. Runs catch/prep
/// first, then starts or resumes the act, tracks climaxes and restarts, and
/// aborts cleanly.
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
			clear_pending_strip()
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
	if(!owner.Adjacent(target))
		clear_pending_strip()
		state = HORNY_AI_STATE_APPROACHING
		walk_to(owner, target, 1, owner.move_to_delay)
		return TRUE
	walk(owner, 0)
	owner.face_atom(target)
	controller.set_target(target)
	if(!prelude_done)
		if(process_prelude_tick())
			return TRUE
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
	clear_pending_strip()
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
		if(state == HORNY_AI_STATE_SUPPORTING)
			clear_support()
		else if(state == HORNY_AI_STATE_FLEEING)
			end_flee()
		else if(state != HORNY_AI_STATE_IDLE)
			abort_hunt(HORNY_AI_ABORT_OWNER_DOWN, FALSE)
		return FALSE

	if(state == HORNY_AI_STATE_SUPPORTING)
		return process_support_tick()
	if(state == HORNY_AI_STATE_FLEEING)
		return process_flee_tick()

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
		handle_owner_hurt()
		if(state == HORNY_AI_STATE_FLEEING)
			return TRUE
		if(state == HORNY_AI_STATE_IDLE)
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
		if(try_circle_tactic())
			return TRUE
		if(try_pounce_tactic())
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
