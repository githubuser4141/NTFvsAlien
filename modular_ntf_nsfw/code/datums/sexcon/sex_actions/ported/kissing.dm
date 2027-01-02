// Make out. Reference: .rivermist-ref/code/datums/sex/actions/oral/kissing.dm
//
// NTF adaptation: mouth access is not simulated (no sex locks or body-zone
// checks), so any two adjacent, conscious participants can make out. Both
// partners gain a little arousal per cycle with no orgasm progress of their
// own; only the top force step adds a bite's worth of pain, which the
// controller's rough-sex preference gate can suppress.

/datum/sex_action/ported/kissing
	name = "Make out"
	// Light affection, like the old Kiss interaction; it is not heal-sex.
	heal_sex = FALSE

/datum/sex_action/ported/kissing/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/kissing/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/kissing/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] starts making out with [target]..."))

/datum/sex_action/ported/kissing/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/pain_amt = (force >= SEX_FORCE_EXTREME) ? 2.5 : 0

	show_action_message(user, "[user] [user.sexcon.get_generic_force_adjective()] makes out with [target]...")
	play_mouth_sound(user, "kiss", 25)

	user.sexcon.perform_sex_action(user, 1, pain_amt, TRUE, 0)
	user.sexcon.handle_passive_ejaculation(target)
	user.sexcon.perform_sex_action(target, 1, pain_amt, FALSE, 0)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/kissing/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops making out with [target]..."))

/datum/sex_action/ported/kissing/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.sexcon.finished_check() || target.sexcon.finished_check())
		return TRUE
	return FALSE
