// Ball slapping (partner) and Slap balls (self).
// Reference: .rivermist-ref/code/datums/sex/actions/masturbation/slap_balls.dm
//
// NTF adaptation: testicles exist through the NTF genital selector, so anatomy
// is checked with sexcon_has_testicles(TRUE) instead of a testicle organ slot.
// Force picks the wording and the arousal/pain/orgasm per cycle; the
// controller applies the target's rough-sex pref before any pain lands.

/datum/sex_action/ported/slap_balls
	name = "Ball slapping"
	heal_sex = FALSE
	do_time = 2.5 SECONDS
	stamina_cost = 0
	require_target_testicles = TRUE

/datum/sex_action/ported/slap_balls/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_balls/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.sexcon_has_testicles(require_target_testicles_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_balls/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] raises [user.p_their()] hand beneath [target]'s balls..."))

/datum/sex_action/ported/slap_balls/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "lightly taps"
	var/arousal_amt = 0.6
	var/pain_amt = 1.2
	var/orgasm_amt = 0.2

	switch(force)
		if(SEX_FORCE_MID)
			applied_text = "slaps"
			arousal_amt = 1
			pain_amt = 2.5
			orgasm_amt = 0.4
		if(SEX_FORCE_HIGH)
			applied_text = "roughly slaps"
			arousal_amt = 1.1
			pain_amt = 4.5
			orgasm_amt = 0.5
		if(SEX_FORCE_EXTREME)
			applied_text = "brutally smacks"
			arousal_amt = 0.8
			pain_amt = 7
			orgasm_amt = 0.3

	play_slap_sound(target, user, "balls", 45)
	show_action_message(user, "[user] [applied_text] [target]'s balls.")

	user.sexcon.perform_sex_action(target, arousal_amt, pain_amt, FALSE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/slap_balls/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] lowers [user.p_their()] hand from [target]'s balls."))

/datum/sex_action/ported/slap_balls/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

// --- Self ---
/datum/sex_action/ported/slap_balls_self
	name = "Slap balls"
	heal_sex = FALSE
	do_time = 2.5 SECONDS
	stamina_cost = 0
	require_user_testicles = TRUE

/datum/sex_action/ported/slap_balls_self/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_balls_self/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	if(!user.sexcon_has_testicles(require_user_testicles_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_balls_self/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] cups one hand beneath [user.p_their()] balls and raises the other..."))

/datum/sex_action/ported/slap_balls_self/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "lightly taps"
	var/arousal_amt = 0.6
	var/pain_amt = 1.2
	var/orgasm_amt = 0.2

	switch(force)
		if(SEX_FORCE_MID)
			applied_text = "slaps"
			arousal_amt = 1
			pain_amt = 2.5
			orgasm_amt = 0.4
		if(SEX_FORCE_HIGH)
			applied_text = "roughly slaps"
			arousal_amt = 1.1
			pain_amt = 4.5
			orgasm_amt = 0.5
		if(SEX_FORCE_EXTREME)
			applied_text = "brutally smacks"
			arousal_amt = 0.8
			pain_amt = 7
			orgasm_amt = 0.3

	play_slap_sound(user, user, "balls", 45)
	show_action_message(user, "[user] [applied_text] [user.p_their()] balls.")

	user.sexcon.perform_sex_action(user, arousal_amt, pain_amt, TRUE, orgasm_amt)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/slap_balls_self/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] lowers [user.p_their()] hand from [user.p_their()] balls."))

/datum/sex_action/ported/slap_balls_self/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE
