// Knot status effects and a lightweight knot-tie tracker adapted from
// Rivermist's components/knot.dm and sex_stress.dm.
//
// Reference: J:\Gaming\SS13\rivermist-ref\code\datums\components\knot.dm
//   and code/datums/sex/sex_stress.dm (knot status effects/alerts).
//
// NTF has no STATKEY/effectedstats, bodypart organs, patron system or sex
// scene resource claims; this module version keeps the visible knot state
// (alerts, movement drag/penalties, release/resist, knot-fucked-stupid) and
// uses NTF's status-effect/movespeed APIs. The tie is applied from the sexcon
// climax hook (see sexcon.dm) and can also be tested/called directly.

#define NSFW_MOVESPEED_ID_KNOT_TIED "NSFW_KNOT_TIED"
#define NSFW_MOVESPEED_ID_KNOT_OWNER "NSFW_KNOT_OWNER"
#define NSFW_KNOT_ESCAPE_TIME 5 SECONDS
#define NSFW_KNOT_RELEASE_TIME 2 SECONDS

GLOBAL_LIST_INIT(nsfw_knots, list())

// --- Alerts ---------------------------------------------------------------------------------------

/atom/movable/screen/alert/status_effect/nsfw_knot_tied
	name = "Knotted"
	desc = "A knot is swollen tight inside me. Pulling away would tear."
	icon = 'modular_ntf_nsfw/icons/mob/knot_alerts.dmi'
	icon_state = "knot_tied"

/atom/movable/screen/alert/status_effect/nsfw_knotted
	name = "Knot Tied"
	desc = "My knot is tied inside my partner. I should be careful where I step."
	icon = 'modular_ntf_nsfw/icons/mob/knot_alerts.dmi'
	icon_state = "knotted"

/atom/movable/screen/alert/status_effect/nsfw_knot_fucked_stupid
	name = "Knotted Stupid"
	desc = "Mmmph, I can't think straight..."
	icon = 'modular_ntf_nsfw/icons/mob/knot_alerts.dmi'
	icon_state = "knotted_stupid"

// --- Status effects -------------------------------------------------------------------------------

/datum/status_effect/nsfw_knot_tied
	id = "nsfw_knot_tied"
	duration = -1
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_knot_tied

/datum/status_effect/nsfw_knot_tied/on_apply()
	. = ..()
	if(!owner)
		return FALSE
	owner.add_movespeed_modifier(NSFW_MOVESPEED_ID_KNOT_TIED, TRUE, 0, NONE, TRUE, 0.6)
	return TRUE

/datum/status_effect/nsfw_knot_tied/on_remove()
	if(owner)
		owner.remove_movespeed_modifier(NSFW_MOVESPEED_ID_KNOT_TIED)
	return ..()

/datum/status_effect/nsfw_knotted
	id = "nsfw_knotted"
	duration = -1
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_knotted

/datum/status_effect/nsfw_knotted/on_apply()
	. = ..()
	if(!owner)
		return FALSE
	owner.add_movespeed_modifier(NSFW_MOVESPEED_ID_KNOT_OWNER, TRUE, 0, NONE, TRUE, 0.3)
	return TRUE

/datum/status_effect/nsfw_knotted/on_remove()
	if(owner)
		owner.remove_movespeed_modifier(NSFW_MOVESPEED_ID_KNOT_OWNER)
	return ..()

/datum/status_effect/nsfw_knot_fucked_stupid
	id = "nsfw_knot_fucked_stupid"
	duration = 2 MINUTES
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_knot_fucked_stupid

/datum/status_effect/nsfw_knot_fucked_stupid/tick(delta_time)
	if(owner && prob(20))
		owner.adjust_jitter(3)

// --- Knot datum -----------------------------------------------------------------------------------

/datum/nsfw_knot
	var/mob/living/owner
	var/mob/living/recipient
	/// "vagina" or "anus" (informational).
	var/hole = "vagina"
	var/tugging = FALSE
	var/destroying = FALSE

/datum/nsfw_knot/New(mob/living/new_owner, mob/living/new_recipient, new_hole = "vagina")
	. = ..()
	owner = new_owner
	recipient = new_recipient
	hole = new_hole
	GLOB.nsfw_knots += src
	RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(on_owner_moved))
	RegisterSignal(recipient, COMSIG_MOVABLE_MOVED, PROC_REF(on_recipient_moved))
	RegisterSignal(owner, COMSIG_QDELETING, PROC_REF(on_participant_deleted))
	RegisterSignal(recipient, COMSIG_QDELETING, PROC_REF(on_participant_deleted))
	RegisterSignal(owner, COMSIG_MOB_DEATH, PROC_REF(on_participant_death))
	RegisterSignal(recipient, COMSIG_MOB_DEATH, PROC_REF(on_participant_death))
	RegisterSignal(recipient, COMSIG_LIVING_DO_RESIST, PROC_REF(on_recipient_resist))

/datum/nsfw_knot/Destroy()
	destroying = TRUE
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING, COMSIG_MOB_DEATH))
	if(recipient)
		UnregisterSignal(recipient, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_LIVING_DO_RESIST))
	owner = null
	recipient = null
	GLOB.nsfw_knots -= src
	return ..()

/datum/nsfw_knot/proc/on_owner_moved(datum/source, atom/old_loc, movement_dir, forced, ...)
	SIGNAL_HANDLER
	if(tugging || destroying)
		return
	handle_owner_move()

/datum/nsfw_knot/proc/on_recipient_moved(datum/source, atom/old_loc, movement_dir, forced, ...)
	SIGNAL_HANDLER
	if(tugging || destroying)
		return
	handle_recipient_move()

/datum/nsfw_knot/proc/on_participant_deleted(datum/source)
	SIGNAL_HANDLER
	knot_remove(forceful = TRUE, quiet = TRUE)

/datum/nsfw_knot/proc/on_participant_death(datum/source)
	SIGNAL_HANDLER
	knot_remove(forceful = TRUE)

/datum/nsfw_knot/proc/on_recipient_resist(datum/source)
	SIGNAL_HANDLER
	if(tugging || destroying)
		return
	INVOKE_ASYNC(src, PROC_REF(try_escape), recipient)

/datum/nsfw_knot/proc/validate()
	if(QDELETED(owner) || QDELETED(recipient))
		knot_remove(forceful = TRUE, quiet = TRUE)
		return FALSE
	return TRUE

/datum/nsfw_knot/proc/handle_owner_move()
	if(!validate())
		return
	var/dist = get_dist(owner, recipient)
	if(dist <= 1)
		return
	if(dist > 5)
		owner.visible_message(span_warning("[owner]'s knot pulls free of [recipient]!"))
		knot_remove(forceful = TRUE)
		return
	tugging = TRUE
	for(var/i in 1 to 3)
		if(get_dist(owner, recipient) <= 1)
			break
		step_towards(recipient, owner)
	if(get_dist(owner, recipient) > 5)
		tugging = FALSE
		knot_remove(forceful = TRUE)
		return
	recipient.visible_message(span_warning("[recipient] gets dragged along by [owner]'s knot!"), span_warning("The knot pulls at me as [owner] moves!"))
	recipient.adjust_jitter(5)
	if(prob(15))
		recipient.emote("groan")
	tugging = FALSE

/datum/nsfw_knot/proc/handle_recipient_move()
	if(!validate())
		return
	var/dist = get_dist(owner, recipient)
	if(dist > 2)
		recipient.visible_message(span_warning("[recipient] pulls free of [owner]'s knot!"), span_warning("I pull free of [owner]'s knot!"))
		knot_remove(forceful = TRUE)
		return
	if(dist > 1)
		tugging = TRUE
		step_towards(recipient, owner)
		tugging = FALSE
	recipient.visible_message(span_warning("[recipient] strains against [owner]'s knot!"), span_warning("I strain against [owner]'s knot!"))
	recipient.adjust_jitter(5)
	if(prob(10))
		recipient.emote("groan")

/datum/nsfw_knot/proc/try_escape(mob/living/escapee)
	if(!recipient || escapee != recipient || tugging || destroying)
		return FALSE
	if(!validate())
		return FALSE
	escapee.visible_message(span_warning("[escapee] starts working [owner]'s knot out of [escapee.p_them()]!"), span_notice("I start working [owner]'s knot out of me."))
	var/worked = do_after(escapee, NSFW_KNOT_ESCAPE_TIME, target = owner, timed_action_flags = IGNORE_HELD_ITEM)
	if(!worked || destroying || !validate())
		return FALSE
	if(recipient != escapee)
		return FALSE
	knot_remove(forceful = TRUE, remover = escapee)
	escapee.visible_message(span_warning("[escapee] works [owner]'s knot free!"), span_notice("I work the knot out."))
	return TRUE

/// Owner-side release attempt.
/datum/nsfw_knot/proc/try_release(mob/living/releaser)
	if(!owner || releaser != owner || tugging || destroying)
		return FALSE
	if(!validate())
		return FALSE
	owner.visible_message(span_warning("[owner] starts easing [owner.p_their()] knot out of [recipient]..."), span_notice("I start easing my knot out of [recipient]..."))
	if(!do_after(owner, NSFW_KNOT_RELEASE_TIME, target = recipient, timed_action_flags = IGNORE_HELD_ITEM))
		return FALSE
	if(destroying || !validate())
		return FALSE
	knot_remove(remover = owner)
	owner.visible_message(span_warning("[owner] eases [owner.p_their()] knot free of [recipient]."), span_notice("My knot slips free."))
	return TRUE

/// Removes the knot and its statuses. Safe to call repeatedly.
/datum/nsfw_knot/proc/knot_remove(forceful = FALSE, remover = null, quiet = FALSE)
	if(destroying)
		return
	destroying = TRUE
	var/mob/living/top = owner
	var/mob/living/btm = recipient
	if(top)
		top.remove_status_effect(/datum/status_effect/nsfw_knotted)
	if(btm)
		btm.remove_status_effect(/datum/status_effect/nsfw_knot_tied)
		btm.remove_status_effect(/datum/status_effect/nsfw_knot_fucked_stupid)
	if(!quiet && top && btm && !QDELETED(top) && !QDELETED(btm))
		var/msg = forceful ? "[top]'s knot tears free of [btm]!" : "[top]'s knot slips out of [btm]."
		if(remover == btm)
			msg = "[btm] works [top]'s knot out!"
		else if(remover == top)
			msg = "[top] eases [top.p_their()] knot out of [btm]."
		top.visible_message(span_warning(msg))
	qdel(src)

// --- Public helpers -------------------------------------------------------------------------------

/// Finds the knot a mob is currently part of, or null.
/proc/nsfw_get_knot_for(mob/living/participant)
	if(!participant)
		return null
	for(var/datum/nsfw_knot/knot as anything in GLOB.nsfw_knots)
		if(QDELETED(knot))
			continue
		if(knot.owner == participant || knot.recipient == participant)
			return knot
	return null

/// Ties [owner]'s knot inside [recipient]. Removes any existing knot on either
/// participant first. Returns the new knot datum, or null if requirements fail.
/proc/nsfw_tie_knot(mob/living/owner, mob/living/recipient, hole = "vagina")
	if(!isliving(owner) || !isliving(recipient) || QDELETED(owner) || QDELETED(recipient) || owner == recipient)
		return null
	if(!owner.sexcon_has_knotted_penis(FALSE))
		return null
	var/datum/nsfw_knot/existing = nsfw_get_knot_for(owner)
	if(existing)
		existing.knot_remove(forceful = TRUE, quiet = TRUE)
	existing = nsfw_get_knot_for(recipient)
	if(existing)
		existing.knot_remove(forceful = TRUE, quiet = TRUE)
	var/datum/nsfw_knot/knot = new /datum/nsfw_knot(owner, recipient, hole)
	owner.apply_status_effect(/datum/status_effect/nsfw_knotted)
	recipient.apply_status_effect(/datum/status_effect/nsfw_knot_tied)
	// Reference only grants the stupid state to Baotha patrons; NTF has no
	// patron system, so use rough play/extreme force as the equivalent source.
	if(recipient.has_kink(KINK_ROUGH) || (owner.sexcon && owner.sexcon.force >= SEX_FORCE_EXTREME))
		if(!recipient.has_status_effect(/datum/status_effect/nsfw_knot_fucked_stupid))
			recipient.apply_status_effect(/datum/status_effect/nsfw_knot_fucked_stupid)
	owner.visible_message(span_warning("[owner]'s knot swells and ties inside [recipient]!"), span_warning("My knot ties inside [recipient]!"), ignored_mob = recipient)
	to_chat(recipient, span_warning("[owner]'s knot swells and locks inside me!"))
	return knot

/// Called from after_ejaculation(): ties a knotted cock on a penetrative climax.
/// Reference parity: the knot component ties whenever a knotted penis finishes
/// inside a hole. NTF has no action signal for that, so the action type tells us
/// the hole and which side owns the knot.
/datum/sex_controller/proc/nsfw_maybe_tie_knot_on_climax()
	if(!user || !target || QDELETED(user) || QDELETED(target) || user == target)
		return null
	var/mob/living/owner = null
	var/mob/living/recipient = null
	var/hole = null
	var/datum/sex_action/action = resolve_action(current_action)
	if(!action)
		return null
	if(istype(action, /datum/sex_action/simple_interaction/knot_vagina) || istype(action, /datum/sex_action/vaginal_sex) || istype(action, /datum/sex_action/vaginal_ride_sex))
		hole = "vagina"
	else if(istype(action, /datum/sex_action/simple_interaction/knot_anal) || istype(action, /datum/sex_action/anal_sex) || istype(action, /datum/sex_action/anal_ride_sex))
		hole = "anus"
	else if(istype(action, /datum/sex_action/simple_interaction/knotride_vagina))
		hole = "vagina"
	else if(istype(action, /datum/sex_action/simple_interaction/knotride_anal))
		hole = "anus"
	if(!hole)
		return null
	// The actor normally owns the cock; riding actions put the target's knot in the actor.
	if(istype(action, /datum/sex_action/simple_interaction/knotride_vagina) || istype(action, /datum/sex_action/simple_interaction/knotride_anal))
		owner = target
		recipient = user
	else
		owner = user
		recipient = target
	if(!owner.sexcon_has_knotted_penis(FALSE))
		return null
	if(!ishuman(recipient))
		return null
	var/mob/living/carbon/human/human_recipient = recipient
	if(hole == "vagina" && !human_recipient.sexcon_has_vagina(FALSE))
		return null
	if(hole == "anus" && !human_recipient.sexcon_has_ass(FALSE))
		return null
	return nsfw_tie_knot(owner, recipient, hole)

// --- Player release verbs -------------------------------------------------------------------------

/mob/living/verb/nsfw_work_knot_free()
	set name = "Work Knot Free"
	set category = "IC"
	set desc = "Work a tied knot out of yourself."
	var/datum/nsfw_knot/knot = nsfw_get_knot_for(src)
	if(!knot || knot.recipient != src)
		to_chat(src, span_warning("I'm not tied to anyone's knot."))
		return
	INVOKE_ASYNC(knot, TYPE_PROC_REF(/datum/nsfw_knot, try_escape), src)

/mob/living/verb/nsfw_release_knot()
	set name = "Release Knot"
	set category = "IC"
	set desc = "Ease your knot out of your partner."
	var/datum/nsfw_knot/knot = nsfw_get_knot_for(src)
	if(!knot || knot.owner != src)
		to_chat(src, span_warning("I don't have a tied knot."))
		return
	INVOKE_ASYNC(knot, TYPE_PROC_REF(/datum/nsfw_knot, try_release), src)
