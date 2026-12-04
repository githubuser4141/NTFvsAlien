/datum/censoringforaiaction/footjob
	name = "Jerk them off with feet"
	check_same_tile = FALSE
	check_incapacitated = FALSE

/datum/censoringforaiaction/footjob/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return TRUE

/datum/censoringforaiaction/footjob/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!user.has_legs())
		return FALSE
	return TRUE

/datum/censoringforaiaction/footjob/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] puts [user.p_their()] feet on [target]'s moooooooo..."))

/datum/censoringforaiaction/footjob/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] jerks [target]'s moooooooo with [user.p_their()] feet..."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(target, 2, 4, TRUE)

	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/footjob/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops jerking [target] off with [user.p_their()] feet."))

/datum/censoringforaiaction/footjob/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE
