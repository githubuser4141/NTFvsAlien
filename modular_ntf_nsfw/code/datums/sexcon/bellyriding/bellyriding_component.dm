// Bellyriding harness component, adapted from Rivermist's
// /datum/component/bellyriding and gear harness.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\components\bellyriding.dm
//   J:\Gaming\SS13\rivermist-ref\code\modules\clothing\armor\bellyriding.dm
//
// NTF adaptations:
//   * Attached by the module's /obj/item/clothing/under/lewd/gear_harness
//     override (bellyriding_harness.dm), not a new armor item.
//   * NTF has no legcuffed; a victim only needs to be restrained/handcuffed.
//   * NTF has no lower_passenger/taur support, so the victim is simply buckled
//     to the wearer using buckle_mob(), with buckle_flags / max_buckled_mobs
//     saved and restored around the link. Buckled mobs already follow their
//     carrier through NTF's handle_buckled_mob_movement(), so no taur transform
//     or lower_passenger slot is needed.
//   * NTF's generic drag-to-buckle would immediately buckle a human dragged
//     onto a human before any handcuff/size/wind-up checks. For non-self drags
//     onto a harness wearer we briefly clear CAN_BUCKLE for that mouse-drop
//     event, then run our own do_after and buckle_mob(force = TRUE). Dragging
//     yourself onto someone (NTF quicksex) is left untouched.
//   * NTF has no DOING_INTERACTION()/timed_action_flags helpers; do_after is
//     used with target = null so a walking carrier does not cancel the victim's
//     escape attempt. Victims are also put in notransform so pressing a move key
//     cannot drive the wearer around; Resist starts a timed escape instead.
//   * Auto acts run one on_perform() tick every 4 steps (like the reference's
//     felt_perform()), only when the wearer is not already running an action.
//     If the wearer has no target yet, their controller is linked to the
//     victim and joined to the shared scene so scene metadata/patterns work;
//     an explicitly chosen other target is left alone.
//   * No taur, lower_passenger, legcuffed, magic pouch/selection action or
//     shielded-hit redirect from the reference. A simple pixel/layer overlap is
//     applied and restored on unbuckle.

#define BELLYRIDING_STEPS_BETWEEN_ACTS 4
#define BELLYRIDING_BUCKLE_TIME (3 SECONDS)
#define BELLYRIDING_UNBUCKLE_TIME (3 SECONDS)
#define BELLYRIDING_ESCAPE_TIME (15 SECONDS)
#define BELLYRIDING_MOVESPEED_ID "BELLYRIDING_HARNESS_SLOWDOWN"
#define BELLYRIDING_SLOWDOWN 0.8

/// Restores the wearer's CAN_BUCKLE flag one tick after our mouse-drop
/// interception. Kept global so the timer still fires if the component or
/// harness is deleted in the meantime.
/proc/bellyriding_restore_buckle_flags(mob/living/carbon/human/wearer, old_flags)
	if(QDELETED(wearer) || !ishuman(wearer))
		return
	wearer.buckle_flags = old_flags

/datum/component/bellyriding
	/// Who is currently strapped to the harness wearer?
	var/mob/living/carbon/human/current_victim = null
	/// Steps until the next automatic bellyriding tick.
	var/steps_until_interaction = BELLYRIDING_STEPS_BETWEEN_ACTS
	/// Last action performed by the automatic rotation.
	var/last_action_type = null
	/// Optional explicitly selected action type (parity hook; unset = auto).
	var/selected_action_type = null
	/// Whether automatic step interactions are enabled.
	var/enable_interactions = TRUE
	/// The harness item that created us (optional; tests may add the component directly).
	var/obj/item/clothing/under/lewd/gear_harness/harness

	// Saved wearer/victim state, restored on unbuckle.
	var/old_buckle_flags = null
	var/old_max_buckled_mobs = null
	var/has_old_victim_state = FALSE
	var/old_victim_notransform = FALSE
	var/old_victim_layer = 0
	var/old_victim_pixel_x = 0
	var/old_victim_pixel_y = 0
	var/old_victim_dir = SOUTH

	/// One escape attempt at a time.
	var/escape_in_progress = FALSE

/datum/component/bellyriding/Initialize(atom/movable/harness_ref)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	if(harness_ref && !istype(harness_ref, /obj/item/clothing/under/lewd/gear_harness))
		return COMPONENT_INCOMPATIBLE
	harness = harness_ref
	return ..()

/datum/component/bellyriding/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_MOUSEDROPPED_ONTO, PROC_REF(on_mousedropped_onto))
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_step))
	RegisterSignal(parent, COMSIG_ATOM_DIR_CHANGE, PROC_REF(update_visuals))
	RegisterSignal(parent, COMSIG_ATOM_ATTACK_HAND, PROC_REF(on_attack_hand))
	RegisterSignal(parent, COMSIG_MOVABLE_UNBUCKLE, PROC_REF(on_any_unbuckle))
	RegisterSignal(parent, COMSIG_MOB_DEATH, PROC_REF(on_wearer_death))

/datum/component/bellyriding/UnregisterFromParent()
	UnregisterSignal(parent, list(
		COMSIG_MOUSEDROPPED_ONTO,
		COMSIG_MOVABLE_MOVED,
		COMSIG_ATOM_DIR_CHANGE,
		COMSIG_ATOM_ATTACK_HAND,
		COMSIG_MOVABLE_UNBUCKLE,
		COMSIG_MOB_DEATH,
	))
	return ..()

/datum/component/bellyriding/Destroy(force, silent)
	unbuckle_victim()
	harness = null
	return ..()

// ---------------------------------------------------------------------------
// Interaction entry points
// ---------------------------------------------------------------------------

/// Drag a restrained human onto the harness wearer to fasten them.
/// Self-drags (NTF quicksex) are left to the existing quicksex path.
/datum/component/bellyriding/proc/on_mousedropped_onto(datum/source, atom/movable/dropped, mob/living/user, params)
	SIGNAL_HANDLER
	if(!ishuman(dropped) || !isliving(user) || user == dropped)
		return
	var/mob/living/carbon/human/wearer = parent
	// Block NTF's generic human-to-human drag-buckle so our own checks and
	// wind-up own this mouse drop.
	suppress_generic_buckle(wearer)
	try_buckle_victim(dropped, user)

/// Clicking the wearer with an empty hand starts a timed unbuckle.
/datum/component/bellyriding/proc/on_attack_hand(datum/source, mob/living/user)
	SIGNAL_HANDLER
	if(!current_victim || !isliving(user))
		return
	try_unbuckle_victim(user)
	return COMPONENT_NO_ATTACK_HAND

/// Removes CAN_BUCKLE for the current mouse-drop event, restoring it next tick.
/datum/component/bellyriding/proc/suppress_generic_buckle(mob/living/carbon/human/wearer)
	if(QDELETED(wearer) || !(wearer.buckle_flags & CAN_BUCKLE))
		return
	var/old_flags = wearer.buckle_flags
	wearer.buckle_flags &= ~CAN_BUCKLE
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(bellyriding_restore_buckle_flags), wearer, old_flags), 0)

/datum/component/bellyriding/proc/try_buckle_victim(mob/living/carbon/human/victim, mob/living/user)
	set waitfor = FALSE

	var/mob/living/carbon/human/wearer = parent
	if(!ishuman(wearer) || !ishuman(victim) || !isliving(user))
		return
	if(!can_buckle_victim(victim, user))
		return

	var/self_message
	if(user == wearer)
		self_message = span_warning("I start fastening [victim] to my harness...")
	else
		self_message = span_warning("I start fastening [victim] to [wearer.p_their()] harness...")
	var/observer_message = span_warning("[user] starts fastening [victim] to [wearer.p_their()] harness!")
	var/victim_message = span_warning("[user] starts fastening me to [wearer.p_their()] harness!")

	user.visible_message(observer_message, self_message, ignored_mob = victim)
	to_chat(victim, victim_message)

	if(!do_after(user, BELLYRIDING_BUCKLE_TIME, FALSE, victim))
		return
	if(QDELETED(src) || QDELETED(wearer) || QDELETED(victim))
		return
	if(!can_buckle_victim(victim, user, TRUE))
		return
	strap_victim(victim, user)

/// Checks every requirement for strapping [victim] into the wearer's harness.
/datum/component/bellyriding/proc/can_buckle_victim(mob/living/carbon/human/victim, mob/living/user, silent = FALSE)
	var/mob/living/carbon/human/wearer = parent
	if(!ishuman(wearer) || !ishuman(victim) || !isliving(user) || user == victim || victim == wearer)
		return FALSE
	if(QDELETED(wearer) || QDELETED(victim))
		return FALSE
	if(wearer.stat != CONSCIOUS)
		if(!silent)
			to_chat(user, span_warning("[wearer] is in no state to have someone fastened to [wearer.p_their()] harness."))
		return FALSE
	if(victim.stat == DEAD)
		if(!silent)
			to_chat(user, span_warning("[victim] is dead."))
		return FALSE
	if(!user.Adjacent(victim))
		if(!silent)
			to_chat(user, span_warning("I need to be next to [victim]."))
		return FALSE
	if(istype(victim.loc, /obj/item/nsfw_mob_holder))
		if(!silent)
			to_chat(user, span_warning("[victim] is already being carried!"))
		return FALSE
	if(current_victim || LAZYLEN(wearer.buckled_mobs))
		if(!silent)
			to_chat(user, span_warning("There's already someone strapped to the harness."))
		return FALSE
	if(!victim.restrained() && !victim.handcuffed)
		if(!silent)
			to_chat(user, span_warning("[victim] needs to be handcuffed or restrained first!"))
		return FALSE
	if(victim.buckled)
		if(!silent)
			to_chat(user, span_warning("[victim] is already buckled to something!"))
		return FALSE
	if(victim.anchored)
		if(!silent)
			to_chat(user, span_warning("[victim] is anchored in place!"))
		return FALSE
	if(!isturf(victim.loc))
		if(!silent)
			to_chat(user, span_warning("[victim] is inside something!"))
		return FALSE
	if(victim.mob_size > wearer.mob_size)
		if(!silent)
			to_chat(user, span_warning("[victim] is too large for me to strap down like this!"))
		return FALSE
	// Consent-aware: do not fasten a disconnected player body that opted out of
	// ERP while away, because the harness would start automatic acts on them.
	if(!victim.allows_player_erp_while_disconnected())
		if(!silent)
			to_chat(user, span_warning("[victim] is away and does not allow ERP while disconnected."))
		return FALSE
	return TRUE

/// Buckles [victim] to the wearer and records the harness link. Returns TRUE on
/// success. Restores all temporary state on failure.
/datum/component/bellyriding/proc/strap_victim(mob/living/carbon/human/victim, mob/living/user)
	var/mob/living/carbon/human/wearer = parent
	if(!ishuman(wearer) || !ishuman(victim) || QDELETED(src))
		return FALSE
	if(current_victim || victim.buckled || LAZYLEN(wearer.buckled_mobs))
		return FALSE

	store_old_state(wearer, victim)

	// Temporary buckle permissions; restored in restore_old_state()/unbuckle.
	wearer.buckle_flags |= CAN_BUCKLE
	wearer.max_buckled_mobs = max(wearer.max_buckled_mobs, LAZYLEN(wearer.buckled_mobs) + 1)

	if(!wearer.buckle_mob(victim, force = TRUE, check_loc = FALSE, silent = TRUE) || victim.buckled != wearer)
		restore_old_state(victim)
		to_chat(user, span_warning("I can't get [victim] fastened to the harness!"))
		return FALSE

	current_victim = victim
	steps_until_interaction = BELLYRIDING_STEPS_BETWEEN_ACTS
	last_action_type = null
	selected_action_type = null
	escape_in_progress = FALSE

	// Prevent the buckled victim's movement keys from driving the wearer; they
	// still follow the wearer because handle_buckled_mob_movement() calls Move()
	// directly, which does not check notransform.
	if(!victim.notransform)
		victim.notransform = TRUE

	RegisterSignal(victim, COMSIG_LIVING_DO_RESIST, PROC_REF(on_victim_resist))
	RegisterSignal(victim, COMSIG_MOB_DEATH, PROC_REF(on_victim_death))
	RegisterSignal(victim, COMSIG_QDELETING, PROC_REF(on_victim_deleted))

	wearer.add_movespeed_modifier(BELLYRIDING_MOVESPEED_ID, TRUE, 0, NONE, TRUE, BELLYRIDING_SLOWDOWN)

	update_visuals()
	wearer.visible_message(
		span_warning("[wearer] fastens [victim] snugly against [wearer.p_their()] harness!"),
		span_notice("I fasten [victim] snugly against my harness!"),
		ignored_mob = victim,
	)
	to_chat(victim, span_warning("[wearer] fastens me snugly against [wearer.p_their()] harness!"))
	return TRUE

/datum/component/bellyriding/proc/store_old_state(mob/living/carbon/human/wearer, mob/living/carbon/human/victim)
	old_buckle_flags = wearer.buckle_flags
	old_max_buckled_mobs = wearer.max_buckled_mobs
	if(victim)
		has_old_victim_state = TRUE
		old_victim_notransform = victim.notransform
		old_victim_layer = victim.layer
		old_victim_pixel_x = victim.pixel_x
		old_victim_pixel_y = victim.pixel_y
		old_victim_dir = victim.dir
	else
		has_old_victim_state = FALSE

/datum/component/bellyriding/proc/restore_old_state(mob/living/carbon/human/victim)
	if(victim && !QDELETED(victim) && has_old_victim_state)
		victim.notransform = old_victim_notransform
		victim.layer = old_victim_layer
		victim.pixel_x = old_victim_pixel_x
		victim.pixel_y = old_victim_pixel_y
		victim.setDir(old_victim_dir)
	has_old_victim_state = FALSE

	var/mob/living/carbon/human/wearer = parent
	if(wearer && !QDELETED(wearer))
		wearer.remove_movespeed_modifier(BELLYRIDING_MOVESPEED_ID)
		if(!isnull(old_buckle_flags))
			wearer.buckle_flags = old_buckle_flags
		if(!isnull(old_max_buckled_mobs))
			wearer.max_buckled_mobs = old_max_buckled_mobs
	old_buckle_flags = null
	old_max_buckled_mobs = null

/// Removes the harness link and restores everything saved in strap_victim().
/// skip_unbuckle = TRUE is used when the buckle is already coming apart (the
/// COMSIG_MOVABLE_UNBUCKLE handler, victim deletion) so we only clean up state.
/datum/component/bellyriding/proc/unbuckle_victim(skip_unbuckle = FALSE)
	var/mob/living/carbon/human/victim = current_victim
	if(!victim)
		return FALSE
	var/mob/living/carbon/human/wearer = parent
	current_victim = null
	last_action_type = null
	selected_action_type = null
	escape_in_progress = FALSE

	if(victim && !QDELETED(victim))
		UnregisterSignal(victim, list(COMSIG_LIVING_DO_RESIST, COMSIG_MOB_DEATH, COMSIG_QDELETING))

	if(!skip_unbuckle && victim && wearer && !QDELETED(wearer) && victim.buckled == wearer)
		wearer.unbuckle_mob(victim, TRUE)

	restore_old_state(victim)

	// Stop a manually started bellyriding action; the auto tick never keeps one.
	if(wearer && !QDELETED(wearer) && wearer.sexcon && wearer.sexcon.current_action)
		var/datum/sex_action/action = wearer.sexcon.resolve_action(wearer.sexcon.current_action)
		if(istype(action, /datum/sex_action/bellyriding))
			wearer.sexcon.try_stop_current_action()
	return TRUE

// ---------------------------------------------------------------------------
// Unbuckle / escape entry points
// ---------------------------------------------------------------------------

/// Timed unbuckle from clicking the wearer with an empty hand.
/datum/component/bellyriding/proc/try_unbuckle_victim(mob/living/user)
	set waitfor = FALSE
	var/mob/living/carbon/human/wearer = parent
	var/mob/living/carbon/human/victim = current_victim
	if(!wearer || !victim || !isliving(user) || QDELETED(user))
		return FALSE

	var/self_message
	if(user == wearer)
		self_message = span_warning("I start unfastening [victim] from my harness...")
	else
		self_message = span_warning("I start unfastening [victim] from [wearer.p_their()] harness...")
	user.visible_message(
		span_warning("[user] starts unfastening [victim] from [wearer.p_their()] harness."),
		self_message,
		ignored_mob = victim,
	)
	to_chat(victim, span_warning("[user] starts unfastening me from [wearer.p_their()] harness."))

	if(!do_after(user, BELLYRIDING_UNBUCKLE_TIME, FALSE, null))
		return FALSE
	if(QDELETED(src) || QDELETED(wearer) || QDELETED(victim))
		return FALSE
	if(current_victim != victim || victim.buckled != wearer)
		return FALSE
	if(user != wearer && !user.Adjacent(wearer))
		to_chat(user, span_warning("I'm too far away to unfasten [victim]!"))
		return FALSE

	unbuckle_victim()
	wearer.visible_message(
		span_notice("[user] unfastens [victim] from [wearer.p_their()] harness."),
		span_notice("I unfasten [victim] from my harness."),
		ignored_mob = victim,
	)
	to_chat(victim, span_notice("[user] unfastens me from [wearer.p_their()] harness."))
	return TRUE

/// Victim presses Resist or otherwise triggers COMSIG_LIVING_DO_RESIST.
/datum/component/bellyriding/proc/on_victim_resist(datum/source)
	SIGNAL_HANDLER
	if(!current_victim || source != current_victim)
		return
	start_victim_escape(current_victim)

/// Victim's timed struggle out of the harness. Not cancelled by the wearer
/// walking away, but cancelled if the victim is incapacitated/deleted or the
/// harness link ends first.
/datum/component/bellyriding/proc/start_victim_escape(mob/living/carbon/human/victim)
	set waitfor = FALSE
	var/mob/living/carbon/human/wearer = parent
	if(!ishuman(wearer) || !ishuman(victim) || victim != current_victim || victim.buckled != wearer)
		return FALSE
	if(escape_in_progress)
		return FALSE
	escape_in_progress = TRUE

	victim.visible_message(
		span_warning("[victim] starts struggling against [wearer]'s harness!"),
		span_notice("I start struggling free of [wearer]'s harness..."),
		ignored_mob = wearer,
	)
	to_chat(wearer, span_warning("[victim] starts struggling against my harness!"))

	var/freed = do_after(victim, BELLYRIDING_ESCAPE_TIME, FALSE, null, ignore_turf_checks = TRUE)
	escape_in_progress = FALSE
	if(!freed || QDELETED(src) || QDELETED(wearer) || QDELETED(victim))
		return FALSE
	if(current_victim != victim || victim.buckled != wearer)
		return FALSE

	unbuckle_victim()
	victim.visible_message(
		span_warning("[victim] works [wearer]'s harness loose and slips free!"),
		span_notice("I work [wearer]'s harness loose and slip free!"),
		ignored_mob = wearer,
	)
	to_chat(wearer, span_warning("[victim] works my harness loose and slips free!"))
	return TRUE

/// External unbuckle (admin, another system, wearer qdel).
/datum/component/bellyriding/proc/on_any_unbuckle(datum/source, mob/living/M, force)
	SIGNAL_HANDLER
	if(M && M == current_victim)
		unbuckle_victim(TRUE)

/datum/component/bellyriding/proc/on_victim_death(datum/source, gibbing)
	SIGNAL_HANDLER
	if(!current_victim || source != current_victim)
		return
	var/mob/living/carbon/human/victim = current_victim
	var/mob/living/carbon/human/wearer = parent
	if(wearer && !QDELETED(wearer))
		wearer.visible_message(span_warning("[victim] goes limp in [wearer.p_their()] harness!"))
	unbuckle_victim()

/datum/component/bellyriding/proc/on_victim_deleted(datum/source)
	SIGNAL_HANDLER
	if(!current_victim || source != current_victim)
		return
	unbuckle_victim()

/datum/component/bellyriding/proc/on_wearer_death(datum/source, gibbing)
	SIGNAL_HANDLER
	if(!current_victim)
		return
	var/mob/living/carbon/human/victim = current_victim
	unbuckle_victim()
	if(victim && !QDELETED(victim))
		to_chat(victim, span_warning("The harness goes slack as [source] collapses!"))

// ---------------------------------------------------------------------------
// Movement, visuals and automatic acts
// ---------------------------------------------------------------------------

/datum/component/bellyriding/proc/on_step(datum/source, atom/old_loc, movement_dir, forced, list/old_locs)
	SIGNAL_HANDLER
	if(!current_victim || QDELETED(current_victim))
		return
	if(current_victim.buckled != parent)
		unbuckle_victim(TRUE)
		return
	steps_until_interaction -= 1
	if(steps_until_interaction <= 0)
		steps_until_interaction = BELLYRIDING_STEPS_BETWEEN_ACTS
		addtimer(CALLBACK(src, PROC_REF(maybe_do_interaction)), 0)
	update_visuals()

/// Keeps the strapped victim overlapping the wearer's belly and above their
/// layer. Pixels/layer are restored from the saved values on unbuckle.
/datum/component/bellyriding/proc/update_visuals(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/victim = current_victim
	if(!victim)
		return
	var/mob/living/carbon/human/wearer = parent
	if(!ishuman(wearer) || QDELETED(wearer) || QDELETED(victim) || victim.buckled != wearer)
		unbuckle_victim(TRUE)
		return

	var/facing = new_dir || wearer.dir
	victim.setDir(facing)
	var/x_offset = 0
	var/y_offset = 0
	switch(facing)
		if(EAST)
			x_offset = 10
			y_offset = -2
		if(WEST)
			x_offset = -10
			y_offset = -2
		if(NORTH)
			y_offset = 10
		if(SOUTH)
			y_offset = -10
	victim.pixel_x = old_victim_pixel_x + x_offset
	victim.pixel_y = old_victim_pixel_y + y_offset
	var/base_layer = max(wearer.layer, ABOVE_MOB_LAYER)
	victim.layer = base_layer + ((facing == SOUTH) ? 0.1 : 0.05)

/// Called every BELLYRIDING_STEPS_BETWEEN_ACTS steps. Runs one bellyriding
/// on_perform() tick, rotating between grind/frot and anal/vaginal like the
/// reference. Does nothing while the wearer is already running an action.
/datum/component/bellyriding/proc/maybe_do_interaction()
	set waitfor = FALSE
	if(QDELETED(src) || QDELETED(parent) || !current_victim || QDELETED(current_victim))
		return
	var/mob/living/carbon/human/wearer = parent
	var/mob/living/carbon/human/victim = current_victim
	if(!ishuman(wearer) || !ishuman(victim))
		return
	if(victim.buckled != wearer)
		unbuckle_victim(TRUE)
		return
	if(!enable_interactions || wearer.stat != CONSCIOUS || victim.stat == DEAD)
		return
	if(!wearer.sexcon)
		return
	// Don't double up on a manually running action or hijack another ERP act.
	if(wearer.sexcon.current_action)
		return
	if(!victim.allows_player_erp_while_disconnected())
		return
	// Reference only rotates acts for a wearer with a penis.
	if(!wearer.sexcon_has_penis(FALSE))
		return

	// Link the controller/scene when the wearer has no target of their own. An
	// explicitly chosen other target is left untouched; the tick still runs.
	if(!wearer.sexcon.target || wearer.sexcon.target == wearer)
		wearer.sexcon.set_target(victim)
	if(wearer.sexcon.target == victim)
		wearer.sexcon.ensure_scene_membership()

	var/fallback_type = /datum/sex_action/bellyriding/frot
	var/datum/sex_action/fallback_action = SEX_ACTION(fallback_type)
	if(!fallback_action || !fallback_action.can_perform(wearer, victim))
		fallback_type = /datum/sex_action/bellyriding/groin_rub
		fallback_action = SEX_ACTION(fallback_type)
	if(!fallback_action || !fallback_action.can_perform(wearer, victim))
		return

	if(selected_action_type)
		var/datum/sex_action/selected_action = SEX_ACTION(selected_action_type)
		if(selected_action && selected_action.can_perform(wearer, victim))
			last_action_type = selected_action_type
			selected_action.on_perform(wearer, victim)
			return

	var/datum/sex_action/previous_action = last_action_type ? SEX_ACTION(last_action_type) : null
	if(!previous_action || !previous_action.can_perform(wearer, victim))
		last_action_type = fallback_type
	else if(last_action_type == fallback_type)
		// 80% keep grinding/frotting; otherwise try to move to anal/vaginal.
		if(prob(80))
			last_action_type = fallback_type
		else
			var/list/possible_actions = list(/datum/sex_action/bellyriding/anal, /datum/sex_action/bellyriding/vaginal)
			shuffle_inplace(possible_actions)
			for(var/candidate_type in possible_actions)
				var/datum/sex_action/candidate = SEX_ACTION(candidate_type)
				if(candidate && candidate.can_perform(wearer, victim))
					last_action_type = candidate_type
					break
	else if(prob(0.5))
		// The reference occasionally has the cock slip out, resetting the rotation.
		wearer.visible_message(
			span_love("[wearer]'s cock slips out of [victim]'s hole!"),
			span_love("My cock slips out of [victim]'s hole!"),
			ignored_mob = victim,
		)
		to_chat(victim, span_love("[wearer]'s cock slips out of my hole!"))
		playsound(wearer, 'modular_ntf_nsfw/sound/misc/mat/fap.ogg', 25, TRUE, -2, ignore_walls = FALSE)
		last_action_type = null
		return

	var/datum/sex_action/chosen_action = last_action_type ? SEX_ACTION(last_action_type) : null
	if(!chosen_action || !chosen_action.can_perform(wearer, victim))
		return
	chosen_action.on_perform(wearer, victim)
