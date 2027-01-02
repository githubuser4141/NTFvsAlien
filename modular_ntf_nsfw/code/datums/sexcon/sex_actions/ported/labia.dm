// Playing with labia (partner) and self.
// Reference: .rivermist-ref/code/datums/sex/actions/masturbation/labia.dm
//
// NTF adaptation: sexcon_has_vagina(TRUE) checks for exposed vulva anatomy
// instead of an organ slot and body-zone access. Per-force wording and
// arousal/pain/orgasm numbers follow the reference; the touch uses the
// module's existing fingering clip.

/datum/sex_action/ported/labia
	name = "Play with their labia"
	require_target_vagina = TRUE

/datum/sex_action/ported/labia/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/labia/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.sexcon_has_vagina(require_target_vagina_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/labia/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] starts playing with [target]'s labia..."))

/datum/sex_action/ported/labia/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "tugs at"
	var/arousal_amt = 1.2
	var/pain_amt = 0.3
	var/orgasm_amt = 0.6

	switch(force)
		if(SEX_FORCE_MID)
			applied_text = "pulls at"
			arousal_amt = 1.6
			pain_amt = 0.8
			orgasm_amt = 0.9
		if(SEX_FORCE_HIGH)
			applied_text = "pinches"
			arousal_amt = 1.4
			pain_amt = 1.8
			orgasm_amt = 0.7
		if(SEX_FORCE_EXTREME)
			applied_text = "harshly pinches"
			arousal_amt = 1.1
			pain_amt = 2.8
			orgasm_amt = 0.4

	show_action_message(user, "[user] [applied_text] [target]'s labia...")
	play_rub_sound(target, "finger", 25)

	user.sexcon.perform_sex_action(target, arousal_amt, pain_amt, FALSE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/labia/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops teasing [target]'s labia."))

/datum/sex_action/ported/labia/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

// --- Self ---
/datum/sex_action/ported/labia_self
	name = "Play with labia"
	// Solo play never counts as heal-sex (matches the old masturbation actions).
	heal_sex = FALSE
	require_user_vagina = TRUE

/datum/sex_action/ported/labia_self/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/sex_action/ported/labia_self/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	if(!user.sexcon_has_vagina(require_user_vagina_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/labia_self/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] starts playing with [user.p_their()] labia..."))

/datum/sex_action/ported/labia_self/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "tugs at"
	var/arousal_amt = 1.2
	var/pain_amt = 0.3
	var/orgasm_amt = 0.6

	switch(force)
		if(SEX_FORCE_MID)
			applied_text = "pulls at"
			arousal_amt = 1.6
			pain_amt = 0.8
			orgasm_amt = 0.9
		if(SEX_FORCE_HIGH)
			applied_text = "pinches"
			arousal_amt = 1.4
			pain_amt = 1.8
			orgasm_amt = 0.7
		if(SEX_FORCE_EXTREME)
			applied_text = "harshly pinches"
			arousal_amt = 1.1
			pain_amt = 2.8
			orgasm_amt = 0.4

	show_action_message(user, "[user] [applied_text] [user.p_their()] labia...")
	play_rub_sound(user, "finger", 25)

	user.sexcon.perform_sex_action(user, arousal_amt, pain_amt, TRUE, orgasm_amt)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/labia_self/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops teasing [user.p_their()] labia."))

/datum/sex_action/ported/labia_self/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE
