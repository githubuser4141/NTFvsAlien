// Base datum and shared helpers for the Rivermist action port.
//
// Reference: .rivermist-ref/code/datums/sex/actions/_base_action.dm and
//            .rivermist-ref/modular_rmh/modular/sex_sounds/sex_sounds.dm
//
// The reference actions are built for Vanderlin's scene/organ/kink framework.
// NTF has none of that; these subtypes use the old /datum/sex_action API only:
// human anatomy vars (ass, boobs, cock, vagina, testicles, ears) behind the
// sexcon_has_* helpers, the actor's sexcon controller, and the sound helpers
// added to sex_action.dm. No reference-only procs, organ slots or sound paths
// are used here.
//
// Arousal/orgasm flow: the actor's controller applies both partners' effects.
// The actor's own pleasure is passed with giving = TRUE and the partner's with
// giving = FALSE, mirroring the reference's giving = (action_user == receiver).

/datum/sex_action/ported
	abstract_type = /datum/sex_action/ported
	check_same_tile = FALSE

/// The acting player's current force step (SEX_FORCE_LOW..SEX_FORCE_EXTREME).
/datum/sex_action/ported/proc/get_force(mob/living/carbon/user)
	return user?.sexcon?.force || SEX_FORCE_MID

/// Roughness consent for [target], matching the controller's SEXPREF_ROUGH_SEX
/// gate. Used for soreness/flavor lines so a target that opted out of rough sex
/// never gets told they are hurting while the controller ignores the pain.
/datum/sex_action/ported/proc/allows_rough(mob/living/carbon/target)
	if(!target?.mind)
		return TRUE
	return !!(target.client?.prefs?.sex_pref_flags & SEXPREF_ROUGH_SEX)

/// Sends one force-styled action line, deduplicated through the controller's
/// message signature cooldown (the same contract old actions use).
/datum/sex_action/ported/proc/show_action_message(mob/living/carbon/user, message, sigkey = null)
	if(!user?.sexcon || !message)
		return FALSE
	if(!user.sexcon.do_message_signature(sigkey || "[type]"))
		return FALSE
	user.visible_message(user.sexcon.spanify_force(message))
	return TRUE

/// Impact sound picked by the shared action helper with the actor's force step.
/// The helper takes the force step explicitly because action datums are shared
/// singletons in GLOB.sex_actions and must not keep mutable force state.
/datum/sex_action/ported/proc/play_slap_sound(mob/living/carbon/at, mob/living/carbon/user, kind = "spank", vol = 45)
	if(!at)
		return
	sexcon_play_sound(at, sexcon_get_slap_sound(kind, get_force(user)), vol)

/// Contact/rubbing sound from the shared action helper (module assets).
/datum/sex_action/ported/proc/play_rub_sound(mob/living/carbon/at, kind = "finger", vol = 30)
	if(!at)
		return
	sexcon_play_sound(at, sexcon_get_rub_sound(kind), vol)

/// Mouth sound from the shared action helper ("kiss" is a soft contact rustle;
/// anything else uses the mob's existing sucking/licking noise).
/datum/sex_action/ported/proc/play_mouth_sound(mob/living/carbon/at, kind = "kiss", vol = 25)
	if(!at)
		return
	sexcon_play_mouth_sound(at, kind, vol)
