/datum/censoringforaiaction/tonguebath
	name = "Bathe with tongue"
	check_incapacitated = FALSE
	heal_sex = FALSE

/datum/censoringforaiaction/tonguebath/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/tonguebath/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/tonguebath/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] sticks [user.p_their()] tongue out, getting close to [target]..."))

/datum/censoringforaiaction/tonguebath/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] bathes [target]'s body with [user.p_their()] tongue..."))
	user.make_sucking_noise()

	user.moocon.perform_censoringforaiaction(target, 0.5, 0, TRUE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/tonguebath/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops bathing [target]'s body ..."))

/datum/censoringforaiaction/tonguebath/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE
