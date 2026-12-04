/datum/censoringforaiaction/flock_noped
	name = "Stroke clit"
	heal_sex = FALSE

/datum/censoringforaiaction/flock_noped/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE

	return TRUE

/datum/censoringforaiaction/flock_noped/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE

	return TRUE

/datum/censoringforaiaction/flock_noped/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts stroking [user.p_their()] clit..."))

/datum/censoringforaiaction/flock_noped/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] strokes [user.p_their()] clit..."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(user, 2, 4, TRUE)

	user.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/flock_noped/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops stroking."))

/datum/censoringforaiaction/flock_noped/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
