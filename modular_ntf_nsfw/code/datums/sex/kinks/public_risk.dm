// Reference: .rivermist-ref/code/datums/sex/kinks/public_risk.dm
/datum/kink/public
	name = "Public Risk"
	description = "The thrill of potentially being caught."
	intensity = 4
	category = "Fetish"

// The reference implementation adds /datum/stress_event/public_thrill and sends
// COMSIG_SEX_ADJUST_AROUSAL after checking the turf's outdoor_effect.weatherproof
// flag and sex_scene participants. NTF has no stress events, no weatherproof
// outdoor flag, and no multi-participant sex_scene yet, so the stress/arousal
// effect is intentionally deferred until the scene/stress follow-up lands. The
// kink is still selectable, stored, and visible through the Kinks UI.
/datum/kink/public/on_process(mob/living/target)
	return
