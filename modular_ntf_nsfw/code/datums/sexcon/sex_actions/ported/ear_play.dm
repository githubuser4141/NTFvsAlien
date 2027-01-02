// Ear play: licking, nibbling and rubbing a partner's ears.
// Reference: .rivermist-ref/code/datums/sex/actions/other/ear_play.dm
//
// NTF adaptation: no ear-access/body-zone checks (there is no lock or hair
// layer), and no try_ear_flick(); sensitive ears (a visible non-human ear shape
// chosen in the character creator, via sexcon_has_sensitive_ears()) instead get
// the reference's bigger arousal/orgasm numbers and an occasional twitch emote.
// Ordinary ears still give a little arousal. The ear "flick" is purely cosmetic
// here; it never deals damage or pain.

/datum/sex_action/ported/ear_play
	abstract_type = /datum/sex_action/ported/ear_play
	// Light affection, like the old ear interactions; not heal-sex.
	heal_sex = FALSE
	/// Arousal per cycle on ordinary ears.
	var/arousal_amt = 1
	/// Arousal per cycle on sensitive ears.
	var/sensitive_arousal_amt = 3.5
	/// Orgasm progress per cycle on sensitive ears; ordinary ears give none.
	var/sensitive_orgasm_amt = 1
	/// Pain per cycle before the controller's force/roughness scaling.
	var/pain_amt = 0
	/// Per-cycle verb, as in "[user] gently licks [target]'s ear".
	var/act_verb = "plays with"
	/// "ear" or "ears", whichever the act touches.
	var/ear_word = "ears"

/datum/sex_action/ported/ear_play/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/ear_play/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/ear_play/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/sensitive = target.sexcon_has_sensitive_ears()
	var/applied_arousal = sensitive ? sensitive_arousal_amt : arousal_amt
	var/applied_orgasm = sensitive ? sensitive_orgasm_amt : 0
	var/weakness = sensitive ? ", one of [target]'s sensitive spots" : ""

	show_action_message(user, "[user] [user.sexcon.get_generic_force_adjective()] [act_verb] [target]'s [ear_word][weakness].")
	play_ear_sound(user, target)

	user.sexcon.perform_sex_action(target, applied_arousal, pain_amt, FALSE, applied_orgasm)
	target.sexcon.handle_passive_ejaculation(user)

	// Cosmetic stand-in for the reference's ear flick: a sensitive target may
	// twitch. No damage, no stat effect.
	if(sensitive && prob(25))
		target.emote("twitch")

/// Per-variant sound cue; overridden by the concrete ear actions.
/datum/sex_action/ported/ear_play/proc/play_ear_sound(mob/living/carbon/user, mob/living/carbon/target)
	return

/datum/sex_action/ported/ear_play/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

// --- Tongue ---
/datum/sex_action/ported/ear_play/lick
	name = "Lick ears"
	act_verb = "licks"
	ear_word = "ear"

/datum/sex_action/ported/ear_play/lick/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] presses [user.p_their()] tongue against [target]'s ear..."))

/datum/sex_action/ported/ear_play/lick/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops licking [target]'s ear."))

/datum/sex_action/ported/ear_play/lick/play_ear_sound(mob/living/carbon/user, mob/living/carbon/target)
	play_mouth_sound(user, "lick", 25)

// --- Teeth ---
/datum/sex_action/ported/ear_play/nibble
	name = "Nibble ears"
	act_verb = "nibbles"
	ear_word = "ear"
	sensitive_arousal_amt = 3
	pain_amt = 1

/datum/sex_action/ported/ear_play/nibble/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] catches [target]'s ear between [user.p_their()] teeth..."))

/datum/sex_action/ported/ear_play/nibble/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] lets go of [target]'s ear."))

/datum/sex_action/ported/ear_play/nibble/play_ear_sound(mob/living/carbon/user, mob/living/carbon/target)
	play_mouth_sound(user, "kiss", 25)

// --- Hands ---
/datum/sex_action/ported/ear_play/rub
	name = "Rub ears"
	act_verb = "rubs"
	ear_word = "ears"
	arousal_amt = 0.5
	sensitive_arousal_amt = 2.5
	sensitive_orgasm_amt = 0.5

/datum/sex_action/ported/ear_play/rub/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] places [user.p_their()] hands on [target]'s ears..."))

/datum/sex_action/ported/ear_play/rub/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops rubbing [target]'s ears."))

/datum/sex_action/ported/ear_play/rub/play_ear_sound(mob/living/carbon/user, mob/living/carbon/target)
	play_rub_sound(target, "skin", 25)
