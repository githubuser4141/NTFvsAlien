// Breast slapping (partner) and Slap breasts (self).
// Reference: .rivermist-ref/code/datums/sex/actions/masturbation/slap_breasts.dm
//
// NTF adaptation: breasts exist through the NTF genital selector, so anatomy is
// checked with sexcon_has_breasts(TRUE) (the require_*_breasts flags do the
// same through meets_anatomy_requirements). Chest access is not simulated, so
// the reference's check_location_accessible() is replaced by the exposure check
// behind sexcon_has_breasts(). Force picks the wording and the arousal/pain/
// orgasm per cycle; rough-sex consent is applied by the controller.

/datum/sex_action/ported/slap_breasts
	name = "Breast slapping"
	heal_sex = FALSE
	do_time = 2.5 SECONDS
	stamina_cost = 0
	require_target_breasts = TRUE

/datum/sex_action/ported/slap_breasts/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_breasts/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.sexcon_has_breasts(require_target_breasts_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_breasts/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] raises [user.p_their()] hand over [target]'s breasts..."))

/datum/sex_action/ported/slap_breasts/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "slaps"
	var/arousal_amt = 0.8
	var/pain_amt = 1.0
	var/orgasm_amt = 0.2

	switch(force)
		if(SEX_FORCE_MID)
			arousal_amt = 1.2
			pain_amt = 1.8
			orgasm_amt = 0.4
		if(SEX_FORCE_HIGH)
			applied_text = "roughly slaps"
			arousal_amt = 1.4
			pain_amt = 2.8
			orgasm_amt = 0.5
		if(SEX_FORCE_EXTREME)
			applied_text = "smacks"
			arousal_amt = 1.3
			pain_amt = 4.0
			orgasm_amt = 0.4

	play_slap_sound(target, user, "clap", 45)
	show_action_message(user, "[user] [applied_text] [target]'s breasts.")

	user.sexcon.perform_sex_action(target, arousal_amt, pain_amt, FALSE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/slap_breasts/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] lowers [user.p_their()] hand from [target]'s chest."))

/datum/sex_action/ported/slap_breasts/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

// --- Self ---
/datum/sex_action/ported/slap_breasts_self
	name = "Slap breasts"
	heal_sex = FALSE
	do_time = 2.5 SECONDS
	stamina_cost = 0
	require_user_breasts = TRUE

/datum/sex_action/ported/slap_breasts_self/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_breasts_self/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	if(!user.sexcon_has_breasts(require_user_breasts_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_breasts_self/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] raises [user.p_their()] hand over [user.p_their()] breasts..."))

/datum/sex_action/ported/slap_breasts_self/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "slaps"
	var/arousal_amt = 0.8
	var/pain_amt = 1.0
	var/orgasm_amt = 0.2

	switch(force)
		if(SEX_FORCE_MID)
			arousal_amt = 1.2
			pain_amt = 1.8
			orgasm_amt = 0.4
		if(SEX_FORCE_HIGH)
			applied_text = "roughly slaps"
			arousal_amt = 1.4
			pain_amt = 2.8
			orgasm_amt = 0.5
		if(SEX_FORCE_EXTREME)
			applied_text = "smacks"
			arousal_amt = 1.3
			pain_amt = 4.0
			orgasm_amt = 0.4

	play_slap_sound(user, user, "clap", 45)
	show_action_message(user, "[user] [applied_text] [user.p_their()] breasts.")

	user.sexcon.perform_sex_action(user, arousal_amt, pain_amt, TRUE, orgasm_amt)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/slap_breasts_self/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] lowers [user.p_their()] hand from [user.p_their()] chest."))

/datum/sex_action/ported/slap_breasts_self/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE
