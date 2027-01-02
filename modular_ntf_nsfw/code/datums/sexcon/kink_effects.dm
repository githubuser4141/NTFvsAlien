// Kink-driven action feedback ported from Rivermist's action base:
//   * Onomatopoeia: "Plap!" balloon on sex/insertion acts.
//   * Visual Effects: heart feedback on the same acts.
//
// NTF has no heart temp-visual asset, so visual effects use the existing
// balloon feedback as a lightweight stand-in; no extra icon file is needed.
// The reference only triggers these on a subset of actions, so we mirror that
// with a per-action predicate and a per-controller cooldown.

/datum/sex_controller
	/// World.time of the last kink feedback emitted by this controller.
	var/last_kink_effect_time = 0
	/// World.time of the last kink-stress hook pass (Public Risk etc.).
	var/last_kink_stress_time = 0

/// Whether this action is one the reference gives onomatopoeia/heart feedback.
/datum/sex_action/proc/sexcon_should_kink_effect()
	if(istype(src, /datum/sex_action/simple_interaction))
		return FALSE
	// Scene-tagged actions are the penetrative/oral acts that get feedback.
	if(!isnull(scene_interaction))
		return TRUE
	var/type_text = "[type]"
	if(findtext(type_text, "/masturbate") || findtext(type_text, "/npc") || findtext(type_text, "/ported/storage") || findtext(type_text, "/tail") || findtext(type_text, "/foot"))
		return TRUE
	return FALSE

/// Plays the kink-gated sound/visual feedback for the acting user, throttled so
/// the double perform_sex_action() calls in one action cycle only fire once.
/datum/sex_action/proc/apply_kink_effects(mob/living/user)
	if(!user || QDELETED(user))
		return
	if(!sexcon_should_kink_effect())
		return
	var/datum/sex_controller/controller = user.sexcon
	if(!controller)
		return
	if(world.time - controller.last_kink_effect_time < 1 SECONDS)
		return
	controller.last_kink_effect_time = world.time
	do_onomatopoeia(user)
	show_sex_effects(user)

/// The reference's Onomatopoeia kink: a short, non-sneaky "Plap!" balloon.
/datum/sex_action/proc/do_onomatopoeia(mob/living/user)
	if(!user || QDELETED(user) || !user.has_kink(KINK_ONOMATOPOEIA))
		return
	user.balloon_alert_to_viewers("Plap!")

/// The reference's Visual Effects kink; hearts are conveyed via balloon text
/// because NTF has no matching heart temp visual.
/datum/sex_action/proc/show_sex_effects(mob/living/user)
	if(!user || QDELETED(user) || !user.has_kink(KINK_VISUAL_EFFECTS))
		return
	user.balloon_alert_to_viewers(pick("♥", "♡", "♥"))

// ---- Kink stress hooks ---------------------------------------------------------
// Public Risk (and any future KINK_PROCESS kink) is driven from
// /datum/sex_controller/proc/process_kink_stress_hooks(), called by
// process_sexcon(). The reference SSobj processor only iterated tracked_mobs and
// never registered the per-character kink copies NTF creates, so Public Risk's
// on_process() never ran there. Driving it from the controller tick makes it
// actually fire, honours live enabled/intensity changes, and skips cleanly when
// no sex action is running.

/datum/kink/public
	kink_flags = KINK_PROCESS

/datum/kink/public/on_process(mob/living/target)
	nsfw_process_public_risk_kink(target)

/// Runs enabled KINK_PROCESS kinks for this controller's user, throttled to the
/// reference SSobj cadence (~2s). Only Public Risk is flagged today.
/datum/sex_controller/proc/process_kink_stress_hooks()
	if(!user || QDELETED(user))
		return
	if(last_kink_stress_time && last_kink_stress_time + NSFW_KINK_STRESS_INTERVAL > world.time)
		return
	last_kink_stress_time = world.time
	if(!islist(GLOB.available_kinks))
		return
	for(var/kink_name in GLOB.available_kinks)
		var/datum/kink/kink = GLOB.available_kinks[kink_name]
		if(!istype(kink) || !(kink.kink_flags & KINK_PROCESS))
			continue
		if(!user.has_kink(kink.name))
			continue
		kink.on_process(user)
