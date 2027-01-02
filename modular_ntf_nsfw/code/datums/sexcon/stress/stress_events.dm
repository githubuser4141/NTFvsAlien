// Sex, kink and aftermath stress events.
//
// Reference paths:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\sex_stress.dm
//   J:\Gaming\SS13\rivermist-ref\modular_rmh\modular\aftermath\aftermath_weariness.dm
//   J:\Gaming\SS13\rivermist-ref\modular_rmh\modular\aftermath\aftermath_undoing.dm
//   J:\Gaming\SS13\rivermist-ref\modular_rmh\code\datums\status_effects\debuffs.dm
//     (loinache / loinachegood)
//
// The reference /datum/stress_event stack does not exist in NTF, so the event
// types are namespaced as /datum/nsfw_stress_event. The model is the reference
// one: desc, stress_change, timer, stacks, max_stacks,
// stress_change_per_extra_stack, hidden, quality_modifier, can_apply(),
// on_apply(), on_remove(), can_show(), get_desc() and get_stress().
//
// Timing, values and description text follow the reference. NTF has no
// love_low span, so love_low lines use the module's span_love.

/datum/nsfw_stress_event
	/// Description shown to the player.
	var/desc
	/// Integer value for the stress change (positive is worse, negative is good).
	var/stress_change = 0
	/// World.time at which this event expires; 0 or less lasts until removed.
	var/timer = 0
	/// Stacks of this event; the first application counts as one.
	var/stacks = 1
	/// Maximum stacks of this event.
	var/max_stacks = 1
	/// Amount of stress each extra stack adds.
	var/stress_change_per_extra_stack = 0
	/// If this event is always hidden from checks.
	var/hidden = FALSE
	/// Reference model field: how much this event contributes to climax quality.
	var/quality_modifier = 0

/datum/nsfw_stress_event/proc/can_apply(mob/living/user)
	return TRUE

/datum/nsfw_stress_event/proc/on_apply(mob/living/user)
	return TRUE

/datum/nsfw_stress_event/proc/on_remove(mob/living/user)
	return TRUE

/datum/nsfw_stress_event/proc/can_show(mob/living/user)
	return !hidden

/datum/nsfw_stress_event/proc/get_desc(mob/living/user)
	return desc

/datum/nsfw_stress_event/proc/get_stress(mob/living/user)
	return stress_change + ((stacks - 1) * stress_change_per_extra_stack)

// ---- Climax quality events ---------------------------------------------------
// The reference defines all six quality events but only ever applies cumok in
// after_ejaculation() (plus cummax for the GOODLOVER trait, which NTF lacks).
// NTF's after_ejaculation hook picks one of these through
// /datum/sex_controller/proc/pick_climax_stress_event().

/datum/nsfw_stress_event/cumok
	timer = 10 MINUTES
	stress_change = -2
	desc = span_green("I came.")
	quality_modifier = 0

/datum/nsfw_stress_event/cummid
	timer = 10 MINUTES
	stress_change = -2
	desc = span_green("I came, and it was great.")
	quality_modifier = 1

/datum/nsfw_stress_event/cumgood
	timer = 10 MINUTES
	stress_change = -3
	desc = span_green("I came, and it was wonderful.")
	quality_modifier = 2

/datum/nsfw_stress_event/cummax
	timer = 10 MINUTES
	stress_change = -4
	desc = span_green("I came, and it was incredible.")
	quality_modifier = 3

/datum/nsfw_stress_event/cumlove
	timer = 20 MINUTES
	stress_change = -5
	desc = span_green("I made love.")
	quality_modifier = 3

/datum/nsfw_stress_event/cumpaingood
	timer = 10 MINUTES
	stress_change = -5
	desc = span_green("Pain makes it better.")
	quality_modifier = 3

// ---- Kink stress -------------------------------------------------------------

/datum/nsfw_stress_event/public_thrill
	timer = 1 MINUTES
	stress_change = -2
	desc = span_green("I was caught.")

// ---- Scene pattern climax events ---------------------------------------------

/datum/nsfw_stress_event/sex_scene_airtight
	timer = 10 MINUTES

/datum/nsfw_stress_event/sex_scene_airtight/focus
	stress_change = -4
	desc = span_green("I climaxed while completely surrounded and filled.")

/datum/nsfw_stress_event/sex_scene_airtight/participant
	stress_change = -2
	desc = span_green("I climaxed as part of an airtight arrangement.")

/datum/nsfw_stress_event/sex_scene_double_penetration
	timer = 10 MINUTES

/datum/nsfw_stress_event/sex_scene_double_penetration/focus
	stress_change = -3
	desc = span_green("I climaxed while being taken by two partners at once.")

/datum/nsfw_stress_event/sex_scene_double_penetration/participant
	stress_change = -2
	desc = span_green("I climaxed during a double penetration.")

/datum/nsfw_stress_event/sex_scene_spitroast
	timer = 10 MINUTES

/datum/nsfw_stress_event/sex_scene_spitroast/focus
	stress_change = -3
	desc = span_green("I climaxed in the middle of a spit-roast.")

/datum/nsfw_stress_event/sex_scene_spitroast/participant
	stress_change = -2
	desc = span_green("I climaxed while spit-roasting someone.")

// ---- Aftermath / held events -------------------------------------------------

/datum/nsfw_stress_event/afterglow
	timer = -1
	stress_change = -1
	desc = span_green("I'm warm, loose and content.")

/datum/nsfw_stress_event/loinspent
	timer = -1
	stress_change = 1
	desc = span_love("All this effort is starting to hurt a bit...")

/datum/nsfw_stress_event/worn_out
	timer = -1
	stress_change = 2
	desc = span_warning("I overdid it, and my whole body aches.")

/datum/nsfw_stress_event/cumbrained
	timer = -1
	stress_change = -1
	desc = span_love("It's hard to think of anything but sex...")

/datum/nsfw_stress_event/orgasmbroken
	timer = -1
	stress_change = -5
	desc = span_love("My legs are shaking, but I need more.")

/datum/nsfw_stress_event/edging_overstimulation
	timer = -1
	stress_change = 1
	desc = span_love("I have been going at it for too long without release, I need relief...")

// ---- Pain / rough-play events -------------------------------------------------
// Reference: modular_rmh/code/datums/status_effects/debuffs.dm:134-142, driven by
// LOINHURT_GAIN_THRESHOLD (25) in the reference arousal component. NTF has no
// masochist/lovefiend addictions, so Rough Play (intensity 3+) stands in for the
// "this ache feels good" branch.

/datum/nsfw_stress_event/loinache
	timer = 1 MINUTES
	stress_change = 2
	desc = span_warning("My loins ache!")

/datum/nsfw_stress_event/loinachegood
	timer = 5 MINUTES
	stress_change = -3
	desc = span_green("My loins took a GOOD beating!~")
