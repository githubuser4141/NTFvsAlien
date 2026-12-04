/datum/censoringforaiaction/flock_bull_other
	name = "Jerk them off"
	check_same_tile = FALSE

/datum/censoringforaiaction/flock_bull_other/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/flock_bull_other/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/flock_bull_other/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts jerking [target]'s off..."))

/datum/censoringforaiaction/flock_bull_other/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] jerks [target]'s moooooooo off..."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(target, 2, 0, TRUE)

	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/flock_bull_other/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops jerking [target]'s off."))

/datum/censoringforaiaction/flock_bull_other/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE
