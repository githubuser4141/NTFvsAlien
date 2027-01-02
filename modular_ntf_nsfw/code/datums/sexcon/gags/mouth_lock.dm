// Module-only mouth-occupation/gag system, adapted from Rivermist's
// action gag flags (gags_user/gags_target) and mouth_is_free().
//
// NTF has no mouth_blocked var or generic sex-lock model. This file adds:
//   * per-mob gag sources (so nested/overlapping actions do not prematurely
//     clear each other), a "Gagged" status alert and TRAIT_MUTE;
//   * mouth coverage checks for NTF masks/headwear (COVERMOUTH);
//   * controller action gag application/release;
//   * a preflight helper that blocks an action whose required mouth is already
//     gagged/covered by another source.
// Existing NTF actions are not edited: their mouth use comes from scene
// metadata (mouth slot) or custom action gag flags.

/datum/status_effect/nsfw_gagged
	id = "nsfw_gagged"
	duration = -1
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = /atom/movable/screen/alert/status_effect/nsfw_gagged

/atom/movable/screen/alert/status_effect/nsfw_gagged
	name = "Gagged"
	desc = "My mouth is occupied. I can't speak or use it freely while this lasts."
	icon_state = "mute"

/mob/living
	/// Controllers currently occupying this mob's mouth (gag sources).
	var/list/nsfw_mouth_gag_sources = list()

/datum/sex_controller
	/// Mobs whose mouths this controller's active action has occupied.
	var/list/nsfw_gag_hosts = list()

/// TRUE when any active source has this mob's mouth occupied.
/mob/living/proc/nsfw_is_mouth_gagged()
	return islist(nsfw_mouth_gag_sources) && length(nsfw_mouth_gag_sources) > 0

/mob/living/proc/nsfw_add_mouth_gag(source)
	if(!source || QDELETED(src))
		return FALSE
	if(!islist(nsfw_mouth_gag_sources))
		nsfw_mouth_gag_sources = list()
	if(source in nsfw_mouth_gag_sources)
		return FALSE
	nsfw_mouth_gag_sources += source
	ADD_TRAIT(src, TRAIT_MUTE, "NSFW_GAG")
	if(QDELETED(src))
		return TRUE
	if(!has_status_effect(/datum/status_effect/nsfw_gagged))
		apply_status_effect(/datum/status_effect/nsfw_gagged)
	return TRUE

/mob/living/proc/nsfw_remove_mouth_gag(source)
	if(!islist(nsfw_mouth_gag_sources) || !(source in nsfw_mouth_gag_sources))
		return FALSE
	nsfw_mouth_gag_sources -= source
	if(!length(nsfw_mouth_gag_sources))
		REMOVE_TRAIT(src, TRAIT_MUTE, "NSFW_GAG")
		remove_status_effect(/datum/status_effect/nsfw_gagged)
	return TRUE

/// True when the mouth can be used, ignoring gags from [ignore_controller] so
/// an active action's own mouth occupation does not fail its loop checks.
/mob/living/proc/nsfw_mouth_is_free(mob/living/actor, ignore_clothing = FALSE, datum/sex_controller/ignore_controller = null)
	if(islist(nsfw_mouth_gag_sources))
		for(var/source in nsfw_mouth_gag_sources)
			if(ignore_controller && source == ignore_controller)
				continue
			return FALSE
	if(ignore_clothing)
		return TRUE
	if(ishuman(src))
		var/mob/living/carbon/human/human_self = src
		if(human_self.wear_mask && (human_self.wear_mask.inventory_flags & COVERMOUTH))
			return FALSE
		if(human_self.head && (human_self.head.inventory_flags & COVERMOUTH))
			return FALSE
	return TRUE

/// Occupies the mouths an action uses. Sources are the action's controller.
/proc/nsfw_apply_action_gags(datum/sex_action/action, mob/living/user, mob/living/target, datum/sex_controller/owner)
	if(!action || !owner)
		return list()
	var/list/hosts = list()
	for(var/list/resource as anything in nsfw_action_lock_resources(action, user, target))
		if(resource["slot"] == "mouth" && resource["host"])
			hosts |= resource["host"]
	if(nsfw_action_var(action, "gags_user") && user)
		hosts |= user
	if(nsfw_action_var(action, "gags_target") && target)
		hosts |= target
	var/list/added = list()
	for(var/mob/living/host as anything in hosts)
		if(QDELETED(host))
			continue
		if(host.nsfw_add_mouth_gag(owner))
			added += host
	owner.nsfw_gag_hosts |= added
	return added

/// Releases every mouth this controller's active action occupied.
/proc/nsfw_release_action_gags(datum/sex_controller/owner)
	if(!owner || !islist(owner.nsfw_gag_hosts))
		return FALSE
	var/released = FALSE
	for(var/mob/living/host as anything in owner.nsfw_gag_hosts)
		if(!QDELETED(host) && host.nsfw_remove_mouth_gag(owner))
			released = TRUE
	owner.nsfw_gag_hosts.Cut()
	return released

/// Reason an action cannot start because a mouth it needs is already occupied
/// or covered, or null. Gags from [owner] itself are ignored (loop safety).
/proc/nsfw_mouth_block_reason(datum/sex_action/action, mob/living/user, mob/living/target, datum/sex_controller/owner)
	if(!action)
		return null
	for(var/list/resource as anything in nsfw_action_lock_resources(action, user, target))
		if(resource["slot"] != "mouth")
			continue
		var/mob/living/host = resource["host"]
		if(!host || QDELETED(host))
			continue
		if(!host.nsfw_mouth_is_free(user, FALSE, owner))
			if(host == target)
				return "Their mouth is covered"
			if(host == user)
				return "Your mouth is covered"
			return "That mouth is covered"
	return null
