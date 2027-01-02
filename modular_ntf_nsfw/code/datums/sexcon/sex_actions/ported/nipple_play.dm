// Dedicated nipple stimulation actions ported from Rivermist's
// masturbation/nipples.dm. NTF had generic breast fondling and nipple
// penetration/sucking but no direct self/other nipple-rubbing actions.

/// Chest shape wording for nipple actions; mirrors the reference helper while
/// using NTF's boobs_size scale.
/proc/sexcon_chest_description(mob/living/target)
	if(ishuman(target))
		var/mob/living/carbon/human/human = target
		if(human.boobs_size <= 1)
			return "flat chest"
		if(human.boobs_size <= 2)
			return "small breasts"
		if(human.boobs_size >= 4)
			return "full breasts"
		return "breasts"
	if(target.gender == MALE)
		return "broad chest"
	if(target.gender == FEMALE)
		return "soft chest"
	return "chest"

/datum/sex_action/masturbate_nipples
	name = "Rub nipples"
	heal_sex = FALSE
	require_user_breasts = TRUE

/datum/sex_action/masturbate_nipples/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/sex_action/masturbate_nipples/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return ..()

/datum/sex_action/masturbate_nipples/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] starts rubbing the nipples on [user.p_their()] [sexcon_chest_description(user)]..."))

/datum/sex_action/masturbate_nipples/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	var/action_text = "rubs"
	var/arousal_amt = 1.0
	var/pain_amt = 0
	var/orgasm_amt = 0.4
	switch(user.sexcon.force)
		if(SEX_FORCE_MID)
			arousal_amt = 1.4
			pain_amt = 0.2
			orgasm_amt = 0.6
		if(SEX_FORCE_HIGH)
			action_text = "tugs on"
			arousal_amt = 1.3
			pain_amt = 1.1
			orgasm_amt = 0.5
		if(SEX_FORCE_EXTREME)
			action_text = "pulls at"
			arousal_amt = 1.0
			pain_amt = 1.9
			orgasm_amt = 0.3
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [action_text] the nipples on [user.p_their()] [sexcon_chest_description(user)]..."))
	playsound(user, 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg', 25, TRUE, 5, ignore_walls = FALSE)
	user.sexcon.perform_sex_action(user, arousal_amt, pain_amt, TRUE, orgasm_amt)
	user.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/masturbate_nipples/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] stops touching [user.p_their()] nipples."))

/datum/sex_action/masturbate_nipples/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.sexcon.finished_check())
		return TRUE
	return FALSE

/datum/sex_action/masturbate_other_nipples
	name = "Nipple rubbing"
	check_same_tile = FALSE
	heal_sex = FALSE
	require_target_breasts = TRUE

/datum/sex_action/masturbate_other_nipples/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/sex_action/masturbate_other_nipples/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return ..()

/datum/sex_action/masturbate_other_nipples/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] starts rubbing the nipples on [target]'s [sexcon_chest_description(target)]..."))

/datum/sex_action/masturbate_other_nipples/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	. = ..()
	var/action_text = "rubs"
	var/arousal_amt = 1.0
	var/pain_amt = 0
	var/orgasm_amt = 0.4
	switch(user.sexcon.force)
		if(SEX_FORCE_MID)
			arousal_amt = 1.4
			pain_amt = 0.2
			orgasm_amt = 0.6
		if(SEX_FORCE_HIGH)
			action_text = "tugs on"
			arousal_amt = 1.3
			pain_amt = 1.1
			orgasm_amt = 0.5
		if(SEX_FORCE_EXTREME)
			action_text = "pulls at"
			arousal_amt = 1.0
			pain_amt = 1.9
			orgasm_amt = 0.3
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [action_text] the nipples on [target]'s [sexcon_chest_description(target)]..."))
	playsound(user, 'modular_ntf_nsfw/sound/misc/mat/fingering.ogg', 25, TRUE, 5, ignore_walls = FALSE)
	user.sexcon.perform_sex_action(target, arousal_amt, pain_amt, TRUE, orgasm_amt)
	target.sexcon.handle_passive_ejaculation(user)

/datum/sex_action/masturbate_other_nipples/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	user.visible_message(span_warning("[user] stops touching [target]'s nipples."))

/datum/sex_action/masturbate_other_nipples/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.sexcon.finished_check())
		return TRUE
	return FALSE
