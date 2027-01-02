// Worship tip: kisses and tongue-work focused on the head of a partner's cock.
// Reference: .rivermist-ref/code/datums/sex/actions/oral/penis_head_worship.dm
//
// NTF adaptation: sexcon_has_penis(TRUE) supplies both the anatomy and exposure
// checks (genital selector + clothing), replacing the reference's organ-slot
// and body-zone checks. The reference's gags_user flag has no NTF equivalent;
// at rough force the giver can take the head too deep, routed through the
// controller's perform_deepthroat_oxyloss(), which respects the giver's
// SEXPREF_CHOKING preference and force step. Clipping the tip's owner uses
// cum_into(TRUE, giver) so the climax lands in the worshipper's mouth.

/datum/sex_action/ported/penis_head_worship
	name = "Worship their tip"
	require_target_penis = TRUE

/datum/sex_action/ported/penis_head_worship/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/penis_head_worship/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.sexcon_has_penis(require_target_penis_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/penis_head_worship/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] brings [user.p_their()] lips reverently to the head of [target]'s cock..."))

/datum/sex_action/ported/penis_head_worship/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	var/applied_text = "plants slow kisses across"
	var/target_arousal = 1.1
	var/target_pain = 0
	var/target_orgasm = 0.8

	switch(force)
		if(SEX_FORCE_MID)
			applied_text = "circles [user.p_their()] tongue around"
			target_arousal = 1.5
			target_orgasm = 1.2
		if(SEX_FORCE_HIGH)
			applied_text = "firmly laps and presses [user.p_their()] tongue against"
			target_arousal = 1.8
			target_pain = 0.4
			target_orgasm = 1.5
		if(SEX_FORCE_EXTREME)
			applied_text = "roughly sucks and grinds [user.p_their()] tongue over"
			target_arousal = 2
			target_pain = 1.5
			target_orgasm = 1.4

	show_action_message(user, "[user] [applied_text] the sensitive head of [target]'s cock.")
	play_mouth_sound(user, force >= SEX_FORCE_HIGH ? "lick" : "kiss", 25)

	// Tip owner: the reference's target-side numbers, plus explicit oral climax
	// handling so the finish stays in the worshipper's mouth like the reference.
	user.sexcon.perform_sex_action(target, target_arousal, target_pain, FALSE, target_orgasm)
	if(target.sexcon.check_active_ejaculation())
		target.visible_message(span_lovebold("[target] spills over [user]'s worshipping tongue!"))
		target.sexcon.cum_into(TRUE, user)
	else
		target.sexcon.handle_passive_ejaculation(user)

	// Worshipper: a small amount of reflected pleasure/orgasm progress.
	user.sexcon.perform_sex_action(user, 0.4, 0, TRUE, 0.1)
	user.sexcon.handle_passive_ejaculation(target)

	// Rough head-work can make the giver gag; perform_deepthroat_oxyloss()
	// only deals oxyloss at high force and only when the giver allows choking.
	if(force >= SEX_FORCE_HIGH)
		user.sexcon.perform_deepthroat_oxyloss(user, 0.8)

/datum/sex_action/ported/penis_head_worship/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] draws [user.p_their()] lips away from the head of [target]'s cock."))

/datum/sex_action/ported/penis_head_worship/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.sexcon.finished_check() || target.sexcon.finished_check())
		return TRUE
	return FALSE
