/datum/censoringforaiaction/flock_breasts
	name = "Rub breasts"
	heal_sex = FALSE

/datum/censoringforaiaction/flock_breasts/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE

	return TRUE

/datum/censoringforaiaction/flock_breasts/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE


	return TRUE

/datum/censoringforaiaction/flock_breasts/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts rubbing [user.p_their()] breasts..."))

/datum/censoringforaiaction/flock_breasts/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] fondles [user.p_their()] breasts..."))

	user.moocon.perform_censoringforaiaction(user, 1, 4, TRUE)
	user.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/flock_breasts/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops fondling [user.p_their()] breasts."))

/datum/censoringforaiaction/flock_breasts/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
