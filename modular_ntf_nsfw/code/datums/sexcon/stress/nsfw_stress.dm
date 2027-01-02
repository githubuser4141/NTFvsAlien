// Per-mob stress tracking and stress-tier status effects.
//
// Reference paths:
//   J:\Gaming\SS13\rivermist-ref\code\modules\mob\living\carbon\stress.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\stress\_stressevent.dm
//   J:\Gaming\SS13\rivermist-ref\code\__DEFINES\roguetown.dm
//
// NTF has no stress system, Roguetown attributes, dicerolls, actionspeed,
// HUD stressies or weak-heart trait. This port keeps only the reference
// event/timer/stack model, the persistent per-mob stress value, the tier
// status effects, and the gain/peace announcements. Alert icons reuse the
// existing base-game screen_alert.dmi states so no new asset is required.
// The stress value is held on the mob for its lifetime (NTF has no save_manager
// stress persistence; the reference values likewise reset with a new body).

/mob/living
	/// Current stress value (positive is worse, negative is good).
	var/nsfw_stress = 0
	/// Previous stress value used to decide gain/peace announcements.
	var/nsfw_old_stress = 0
	/// Active /datum/nsfw_stress_event instances.
	var/list/datum/nsfw_stress_event/nsfw_stressors = list()
	/// Last event type announced, so repeated stacks do not spam chat.
	var/last_nsfw_stress_announcement_type = null

// ---- Stress tier status effects ----------------------------------------------

/datum/status_effect/nsfw_stress
	duration = NSFW_STATUS_PERMANENT
	tick_interval = NSFW_STATUS_SLOW_TICK
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = null

/datum/status_effect/nsfw_stress/vgood
	id = "nsfw_stress_vgood"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_stress_vgood

/datum/status_effect/nsfw_stress/good
	id = "nsfw_stress_good"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_stress_good

/datum/status_effect/nsfw_stress/bad
	id = "nsfw_stress_bad"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_stress_bad

/datum/status_effect/nsfw_stress/vbad
	id = "nsfw_stress_vbad"
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_stress_vbad

/atom/movable/screen/alert/status_effect/nsfw_stress_vgood
	name = "Stress: Very Good"
	desc = "I feel light, warm and at ease."
	icon_state = "high"

/atom/movable/screen/alert/status_effect/nsfw_stress_good
	name = "Stress: Good"
	desc = "I feel content and steady."
	icon_state = "default"

/atom/movable/screen/alert/status_effect/nsfw_stress_bad
	name = "Stress: Bad"
	desc = "Stress is starting to wear on me. Rest and relief would help."
	icon_state = "dread"

/atom/movable/screen/alert/status_effect/nsfw_stress_vbad
	name = "Stress: Very Bad"
	desc = "I am badly on edge and need relief before this gets worse."
	icon_state = "skullemoji"

/// Status-effect type for a stress tier, or null for an unknown tier.
/proc/nsfw_stress_tier_effect_path(tier)
	switch(tier)
		if(NSFW_STRESS_TIER_VGOOD)
			return /datum/status_effect/nsfw_stress/vgood
		if(NSFW_STRESS_TIER_GOOD)
			return /datum/status_effect/nsfw_stress/good
		if(NSFW_STRESS_TIER_BAD)
			return /datum/status_effect/nsfw_stress/bad
		if(NSFW_STRESS_TIER_VBAD)
			return /datum/status_effect/nsfw_stress/vbad
	return null

/// Tier key for the current stress value.
///   <= -4  very good (reference STRESS_VGOOD)
///   -3..2  good      (reference neutral band; includes the STRESS_GOOD/NEUTRAL
///                     marker thresholds, exposed as the "good" tier)
///   3..4   bad       (reference STRESS_BAD)
///   >= 5   very bad  (reference STRESS_VBAD)
/mob/living/proc/nsfw_get_stress_tier()
	if(nsfw_stress <= NSFW_STRESS_VGOOD)
		return NSFW_STRESS_TIER_VGOOD
	if(nsfw_stress < NSFW_STRESS_BAD)
		return NSFW_STRESS_TIER_GOOD
	if(nsfw_stress < NSFW_STRESS_VBAD)
		return NSFW_STRESS_TIER_BAD
	return NSFW_STRESS_TIER_VBAD

/// Applies the alert of the current tier and clears the others. At exactly zero
/// stress the neutral "good" alert is omitted so fresh mobs do not carry a
/// permanent alert; the four tier status effects still exist for non-zero
/// values and for the UI label.
/mob/living/proc/nsfw_apply_stress_tier_statuses()
	// During mob teardown (controller/aftermath cleanup runs inside Destroy) the
	// alert HUD is already gone; throw_alert() would return null and the base
	// status-effect on_creation() would runtime on attached_effect.
	if(QDELETED(src))
		return FALSE
	var/current_tier = nsfw_get_stress_tier()
	var/current_type = nsfw_stress_tier_effect_path(current_tier)
	if(current_type == /datum/status_effect/nsfw_stress/good && nsfw_stress == 0)
		current_type = null
	var/list/all_tier_types = list(
		/datum/status_effect/nsfw_stress/vgood,
		/datum/status_effect/nsfw_stress/good,
		/datum/status_effect/nsfw_stress/bad,
		/datum/status_effect/nsfw_stress/vbad,
	)
	for(var/effect_type in all_tier_types)
		if(effect_type != current_type)
			remove_status_effect(effect_type)
	if(current_type)
		apply_status_effect(current_type)

/// TGUI/status payload for the Mob Interaction panel.
/mob/living/proc/nsfw_get_stress_ui_data()
	var/tier = nsfw_get_stress_tier()
	var/label = "Good"
	var/tip = "I feel content and steady."
	switch(tier)
		if(NSFW_STRESS_TIER_VGOOD)
			label = "Very Good"
			tip = "I feel light, warm and at ease."
		if(NSFW_STRESS_TIER_BAD)
			label = "Bad"
			tip = "Stress is starting to wear on me. Rest and relief would help."
		if(NSFW_STRESS_TIER_VBAD)
			label = "Very Bad"
			tip = "I am badly on edge and need relief before this gets worse."
	return list(
		"value" = nsfw_stress,
		"tier" = tier,
		"label" = label,
		"tip" = tip,
	)

// ---- Stress event bookkeeping ------------------------------------------------

/mob/living/proc/nsfw_get_stress_amount()
	return nsfw_stress

/// Accepts a stress event typepath; returns the matching active event or null.
/mob/living/proc/nsfw_has_stress_type(event_type)
	if(!ispath(event_type, /datum/nsfw_stress_event))
		return null
	for(var/datum/nsfw_stress_event/event as anything in nsfw_stressors)
		if(istype(event, event_type))
			return event
	return null

/mob/living/proc/nsfw_get_positive_stressors()
	var/list/positive = list()
	for(var/datum/nsfw_stress_event/event as anything in nsfw_stressors)
		if(event.get_stress(src) < 0)
			positive += event
	return positive

/mob/living/proc/nsfw_get_neutral_stressors()
	var/list/neutral = list()
	for(var/datum/nsfw_stress_event/event as anything in nsfw_stressors)
		if(event.get_stress(src) == 0)
			neutral += event
	return neutral

/mob/living/proc/nsfw_get_negative_stressors()
	var/list/negative = list()
	for(var/datum/nsfw_stress_event/event as anything in nsfw_stressors)
		if(event.get_stress(src) > 0)
			negative += event
	return negative

/// Adjusts the persistent stress value directly. The reference floors at
/// STRESS_VGOOD; positive stress has no upper clamp. Does not add an event.
/mob/living/proc/nsfw_adjust_stress(amount, update = TRUE)
	if(!isnum(amount))
		return nsfw_stress
	nsfw_stress = max(nsfw_stress + amount, NSFW_STRESS_VGOOD)
	if(update)
		nsfw_update_stress()
	return nsfw_stress

/// Removes an event without running the global update pass; used by timers and
/// by nsfw_remove_stress()/nsfw_clear_stress().
/mob/living/proc/nsfw_stress_remove_event_raw(datum/nsfw_stress_event/event)
	if(!event || QDELETED(event))
		return
	event.on_remove(src)
	nsfw_adjust_stress(-event.get_stress(src), FALSE)
	nsfw_stressors -= event
	qdel(event)

/// Adds a stress event. Existing events refresh their timer and stack up to
/// max_stacks like the reference; each stack can add extra stress.
/mob/living/proc/nsfw_add_stress(event_type)
	if(!ispath(event_type, /datum/nsfw_stress_event))
		return FALSE
	if(!islist(nsfw_stressors))
		nsfw_stressors = list()

	var/datum/nsfw_stress_event/new_event = new event_type()
	if(!new_event.can_apply(src))
		qdel(new_event)
		return FALSE

	var/datum/nsfw_stress_event/existing_event = nsfw_has_stress_type(event_type)
	if(existing_event)
		if(new_event.timer > 0)
			existing_event.timer = world.time + new_event.timer
		if(existing_event.stacks >= existing_event.max_stacks)
			qdel(new_event)
			nsfw_update_stress()
			return TRUE
		var/pre_stack = existing_event.get_stress(src)
		existing_event.stacks++
		var/post_stack = existing_event.get_stress(src)
		nsfw_adjust_stress(post_stack - pre_stack, FALSE)
		existing_event.on_apply(src)
		qdel(new_event)
	else
		if(new_event.timer > 0)
			new_event.timer = world.time + new_event.timer
		nsfw_stressors += new_event
		nsfw_adjust_stress(new_event.get_stress(src), FALSE)
		new_event.on_apply(src)

	nsfw_update_stress()
	return TRUE

/// Removes one or a list of stress event typepaths. Returns TRUE if any active
/// event was removed.
/mob/living/proc/nsfw_remove_stress(event_to_remove)
	. = FALSE
	var/list/events_to_remove = islist(event_to_remove) ? event_to_remove : list(event_to_remove)
	for(var/event_type in events_to_remove)
		if(!ispath(event_type, /datum/nsfw_stress_event))
			continue
		var/datum/nsfw_stress_event/stress_event = nsfw_has_stress_type(event_type)
		if(stress_event)
			nsfw_stress_remove_event_raw(stress_event)
			. = TRUE
	if(.)
		nsfw_update_stress()
	return .

/mob/living/proc/nsfw_add_stress_list(list/event_list)
	if(!islist(event_list))
		return
	for(var/event_type in event_list)
		nsfw_add_stress(event_type)

/// Clears every active stress event and resets the stress value to zero.
/mob/living/proc/nsfw_clear_stress(show_message = FALSE)
	for(var/datum/nsfw_stress_event/event as anything in nsfw_stressors.Copy())
		nsfw_stress_remove_event_raw(event)
	nsfw_update_stress(show_message)
	return TRUE

/// Expires timed events, refreshes tier alerts, and announces gain/peace when
/// the stress value changed. Called after add/remove and from the controller's
/// process tick so timers keep expiring while the mob is alive.
/mob/living/proc/nsfw_update_stress(show_message = TRUE)
	if(QDELETED(src))
		return nsfw_stress
	if(!islist(nsfw_stressors))
		nsfw_stressors = list()

	for(var/datum/nsfw_stress_event/event as anything in nsfw_stressors.Copy())
		if(event.timer > 0 && world.time >= event.timer)
			nsfw_stress_remove_event_raw(event)

	nsfw_apply_stress_tier_statuses()

	if(show_message && nsfw_stress != nsfw_old_stress)
		var/datum/nsfw_stress_event/last_event = length(nsfw_stressors) ? nsfw_stressors[length(nsfw_stressors)] : null
		var/event_text
		var/event_type
		if(last_event)
			var/last_desc = last_event.get_desc(src)
			if(last_desc && last_event.can_show(src))
				event_text = islist(last_desc) ? jointext(last_desc, " ") : last_desc
			event_type = last_event.type
		if(nsfw_stress > nsfw_old_stress)
			// Reference: only positive-feed events announce a gain, once per type.
			if(event_text && last_event.get_stress(src) > 0 && last_nsfw_stress_announcement_type != event_type)
				to_chat(src, "[event_text] [span_boldwarning("I gain STRESS.")]")
				last_nsfw_stress_announcement_type = event_type
		else
			if(event_text && last_event.stress_change <= 0 && last_nsfw_stress_announcement_type != event_type)
				to_chat(src, "[event_text] [span_green("I gain PEACE.")]")
				last_nsfw_stress_announcement_type = event_type

	nsfw_old_stress = nsfw_stress
	return nsfw_stress

// ---- Pain-driven loin ache ----------------------------------------------------
// Reference: modular_rmh/code/datums/status_effects/debuffs.dm and
// arousal.dm update_aching()/refresh_aching(). NTF has no masochist/lovefiend
// addictions; Rough Play enabled stands in for enjoying the ache.

/// Refreshes loinache/loinachegood when a received act hurt enough.
/mob/living/proc/nsfw_maybe_handle_loinache(pain_amt)
	if(!isnum(pain_amt) || pain_amt < NSFW_LOINHURT_GAIN_THRESHOLD)
		return FALSE
	return nsfw_refresh_loinache()

/// Never cancel an existing ache early: add_stress() only refreshes its timer.
/// Rough Play enabled stands in for the masochist/lovefiend quirk branch.
/mob/living/proc/nsfw_refresh_loinache()
	if(has_kink(KINK_ROUGH))
		return nsfw_add_stress(/datum/nsfw_stress_event/loinachegood)
	return nsfw_add_stress(/datum/nsfw_stress_event/loinache)
