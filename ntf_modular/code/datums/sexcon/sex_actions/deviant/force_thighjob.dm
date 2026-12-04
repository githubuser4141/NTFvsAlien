/datum/censoringforaiaction/force_thighjob
	name = "Jerk them off with thighs"

/datum/censoringforaiaction/force_thighjob/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/force_thighjob/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/force_thighjob/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] moves [user.p_their()] thighs around [target]'s moooooooo..."))

/datum/censoringforaiaction/force_thighjob/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] jerks [target]'s moooooooo with [user.p_their()] thighs..."))

	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(target, user)

	user.moocon.perform_censoringforaiaction(target, 2, 4, TRUE)

	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/force_thighjob/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops jerking [target] off with [user.p_their()] thighs..."))

/datum/censoringforaiaction/force_thighjob/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE
