// Clit rubbing (partner) and Rub clit (self).
// Reference: .rivermist-ref/code/datums/sex/actions/masturbation/clit_rub.dm
//
// NTF adaptation: sexcon_has_vagina(TRUE) checks for exposed vulva anatomy
// (genital selector + clothing) instead of an organ slot and body-zone access.
// Per-force wording and arousal/pain/orgasm numbers follow the reference; the
// touch uses the module's existing fingering clip.

/datum/sex_action/ported/clit_rub
	name = "Clit rubbing"
	require_target_vagina = TRUE

/datum/sex_action/ported/clit_rub/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/clit_rub/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.sexcon_has_vagina(require_target_vagina_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/clit_rub/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] starts rubbing [target]'s clit..."))

/datum/sex_action/ported/clit_rub/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "rubs"
	var/arousal_amt = 2.2
	var/pain_amt = 0
	var/orgasm_amt = 2.1

	switch(force)
		if(SEX_FORCE_MID)
			arousal_amt = 2.8
			pain_amt = 0.4
			orgasm_amt = 2.7
		if(SEX_FORCE_HIGH)
			applied_text = "pinches"
			arousal_amt = 2.5
			pain_amt = 1.5
			orgasm_amt = 2.1
		if(SEX_FORCE_EXTREME)
			applied_text = "roughly pinches"
			arousal_amt = 2.1
			pain_amt = 2.6
			orgasm_amt = 1.6

	show_action_message(user, "[user] [applied_text] [target]'s clit...")
	play_rub_sound(target, "finger", 30)

	user.sexcon.perform_sex_action(target, arousal_amt, pain_amt, FALSE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/clit_rub/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops rubbing [target]'s clit."))

/datum/sex_action/ported/clit_rub/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

// --- Self ---
/datum/sex_action/ported/clit_rub_self
	name = "Rub clit"
	// Solo play never counts as heal-sex (matches the old masturbation actions).
	heal_sex = FALSE
	require_user_vagina = TRUE

/datum/sex_action/ported/clit_rub_self/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/sex_action/ported/clit_rub_self/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	if(!user.sexcon_has_vagina(require_user_vagina_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/clit_rub_self/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] starts rubbing [user.p_their()] clit..."))

/datum/sex_action/ported/clit_rub_self/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "rubs"
	var/arousal_amt = 2.2
	var/pain_amt = 0
	var/orgasm_amt = 2.1

	switch(force)
		if(SEX_FORCE_MID)
			arousal_amt = 2.8
			pain_amt = 0.4
			orgasm_amt = 2.7
		if(SEX_FORCE_HIGH)
			applied_text = "pinches"
			arousal_amt = 2.5
			pain_amt = 1.5
			orgasm_amt = 2.1
		if(SEX_FORCE_EXTREME)
			applied_text = "roughly pinches"
			arousal_amt = 2.1
			pain_amt = 2.6
			orgasm_amt = 1.6

	show_action_message(user, "[user] [applied_text] [user.p_their()] clit...")
	play_rub_sound(user, "finger", 30)

	user.sexcon.perform_sex_action(user, arousal_amt, pain_amt, TRUE, orgasm_amt)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/clit_rub_self/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops rubbing [user.p_their()] clit."))

/datum/sex_action/ported/clit_rub_self/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE
