// Pussy slapping (partner) and Slap pussy (self).
// Reference: .rivermist-ref/code/datums/sex/actions/masturbation/slap_pussy.dm
//
// NTF adaptation: sexcon_has_vagina(TRUE) checks that the human actually has
// exposed vulva anatomy (genital selector + clothing), replacing the reference
// organ-slot and location-accessibility checks. Per-force wording and numbers
// follow the reference; the controller applies the target's rough-sex pref.

/datum/sex_action/ported/slap_pussy
	name = "Pussy slapping"
	heal_sex = FALSE
	do_time = 2.5 SECONDS
	stamina_cost = 0
	require_target_vagina = TRUE

/datum/sex_action/ported/slap_pussy/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_pussy/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.sexcon_has_vagina(require_target_vagina_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_pussy/on_start(mob/living/carbon/user, mob/living/carbon/target)
	var/pussy_text = pick("slit", "cunt", "pussy", "snatch")
	user.visible_message(span_warning("[user] raises [user.p_their()] hand over [target]'s [pussy_text]..."))

/datum/sex_action/ported/slap_pussy/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "slaps"
	var/arousal_amt = 1.0
	var/pain_amt = 1.4
	var/orgasm_amt = 0.4
	var/pussy_text = pick("slit", "cunt", "pussy", "snatch")

	switch(force)
		if(SEX_FORCE_MID)
			arousal_amt = 1.5
			pain_amt = 2.3
			orgasm_amt = 0.6
		if(SEX_FORCE_HIGH)
			applied_text = "roughly slaps"
			arousal_amt = 1.7
			pain_amt = 3.4
			orgasm_amt = 0.7
		if(SEX_FORCE_EXTREME)
			applied_text = "smacks"
			arousal_amt = 1.5
			pain_amt = 4.8
			orgasm_amt = 0.5

	play_slap_sound(target, user, "clap", 45)
	show_action_message(user, "[user] [applied_text] [target]'s [pussy_text].")

	user.sexcon.perform_sex_action(target, arousal_amt, pain_amt, FALSE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/slap_pussy/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] lowers [user.p_their()] hand from [target]'s groin."))

/datum/sex_action/ported/slap_pussy/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE

// --- Self ---
/datum/sex_action/ported/slap_pussy_self
	name = "Slap pussy"
	heal_sex = FALSE
	do_time = 2.5 SECONDS
	stamina_cost = 0
	require_user_vagina = TRUE

/datum/sex_action/ported/slap_pussy_self/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_pussy_self/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	if(!user.sexcon_has_vagina(require_user_vagina_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/slap_pussy_self/on_start(mob/living/carbon/user, mob/living/carbon/target)
	var/pussy_text = pick("slit", "cunt", "pussy", "snatch")
	user.visible_message(span_warning("[user] raises [user.p_their()] hand over [user.p_their()] [pussy_text]..."))

/datum/sex_action/ported/slap_pussy_self/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "slaps"
	var/arousal_amt = 1.0
	var/pain_amt = 1.4
	var/orgasm_amt = 0.4
	var/pussy_text = pick("slit", "cunt", "pussy", "snatch")

	switch(force)
		if(SEX_FORCE_MID)
			arousal_amt = 1.5
			pain_amt = 2.3
			orgasm_amt = 0.6
		if(SEX_FORCE_HIGH)
			applied_text = "roughly slaps"
			arousal_amt = 1.7
			pain_amt = 3.4
			orgasm_amt = 0.7
		if(SEX_FORCE_EXTREME)
			applied_text = "smacks"
			arousal_amt = 1.5
			pain_amt = 4.8
			orgasm_amt = 0.5

	play_slap_sound(user, user, "clap", 45)
	show_action_message(user, "[user] [applied_text] [user.p_their()] [pussy_text].")

	user.sexcon.perform_sex_action(user, arousal_amt, pain_amt, TRUE, orgasm_amt)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/ported/slap_pussy_self/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] lowers [user.p_their()] hand from [user.p_their()] groin."))

/datum/sex_action/ported/slap_pussy_self/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE
