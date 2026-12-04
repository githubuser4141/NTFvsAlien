/datum/censoringforaiaction/flock_bull_over
	name = "Jerk over them"
	check_same_tile = FALSE
	heal_sex = FALSE

/datum/censoringforaiaction/flock_bull_over/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/censoringforaiaction/flock_bull_over/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/censoringforaiaction/flock_bull_over/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts jerking over [target]..."))

/datum/censoringforaiaction/flock_bull_over/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	var/chosen_verb = pick(list("jerks [user.p_their()] moooooooo", "strokes [user.p_their()] moooooooo", "flocks", "jerks off"))
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] [chosen_verb] over [target]"))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(user, 2, 4, TRUE)

	if(user.moocon.check_active_ejaculation())
		user.visible_message(span_lovebold("[user] cums over [target]'s body!"))
		user.moocon.cum_onto(target)
		if(isxeno(user))
			target.adjustFireLoss(5, TRUE)

/datum/censoringforaiaction/flock_bull_over/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops jerking off."))

/datum/censoringforaiaction/flock_bull_over/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
