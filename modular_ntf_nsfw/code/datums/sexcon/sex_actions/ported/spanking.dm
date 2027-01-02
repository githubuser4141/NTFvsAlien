// Spank butt.
// Reference: .rivermist-ref/code/datums/sex/actions/other/spanking.dm
//
// NTF adaptation: uses the require_target_ass anatomy flag (human.ass /
// human.ass_size via sexcon_has_ass). Like the reference, it works over
// clothing, so the exposure half of the requirement is disabled; the impact is
// still a bare-handed spank. The reference's held impact tools, mage-hand reach
// and take_impact_mark() do not exist in NTF, so they are omitted. Arousal and
// pain scale with the actor's force step, and the controller applies the
// target's rough-sex preference to the pain.

/datum/sex_action/ported/spanking
	name = "Spank butt"
	// Impact play, not heal-sex (matches the old slap actions).
	heal_sex = FALSE
	// Slightly faster than the average action to suit repeated spanks.
	do_time = 2.5 SECONDS
	stamina_cost = 0
	require_target_ass = TRUE
	// Reference allows spanking through clothes; only the ass must exist.
	require_target_ass_exposed = FALSE

/datum/sex_action/ported/spanking/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/ported/spanking/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.sexcon_has_ass(require_target_ass_exposed))
		return FALSE
	return TRUE

/datum/sex_action/ported/spanking/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] positions [user.p_their()] hand to spank [target]'s butt!"))

/datum/sex_action/ported/spanking/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/force = get_force(user)
	// Reference formulas: 1.2 + force * 0.5 arousal, 2 * force pain, and the
	// same amount as orgasm progress. NTF force runs 1 (gentle) to 4 (brutal).
	var/arousal_amt = 1.2 + (force * 0.5)
	var/pain_amt = 2 * force
	var/orgasm_amt = arousal_amt

	show_action_message(user, "[user] [user.sexcon.get_generic_force_adjective()] spanks [target]'s butt.")
	play_slap_sound(target, user, "spank", 50)

	user.sexcon.perform_sex_action(target, arousal_amt, pain_amt, FALSE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

	// Flavor soreness lines only when the target actually accepts rough play;
	// without SEXPREF_ROUGH_SEX the controller discards the pain anyway.
	if(allows_rough(target))
		if(force >= SEX_FORCE_HIGH)
			to_chat(target, span_warning("Your butt is starting to feel sore from the spanking!"))
		else if(force == SEX_FORCE_MID)
			if(prob(30))
				to_chat(target, span_notice("You feel a pleasant sting on your rear."))
		else if(force == SEX_FORCE_LOW)
			if(prob(10))
				to_chat(target, span_notice("A gentle warmth spreads across your buttocks."))

/datum/sex_action/ported/spanking/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops spanking [target]."))

/datum/sex_action/ported/spanking/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE
