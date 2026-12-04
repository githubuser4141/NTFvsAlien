/datum/censoringforaiaction/force_footjob
	name = "Use their feet to get off"
	check_same_tile = FALSE
	require_grab = TRUE
	stamina_cost = 1.0

/datum/censoringforaiaction/force_footjob/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.has_legs())
		return FALSE
	return TRUE

/datum/censoringforaiaction/force_footjob/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!target.has_legs())
		return FALSE
	return TRUE


/datum/censoringforaiaction/force_footjob/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] grabs [target]'s feet and clamps them around [user.p_their()] moooooooo!"))

/datum/censoringforaiaction/force_footjob/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] uses [target] feet to jerk off."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 20, TRUE, 7, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(user, 2, 4, TRUE)
	user.moocon.handle_passive_ejaculation(target)

/datum/censoringforaiaction/force_footjob/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] pulls [user.p_their()] moooooooo out from inbetween [target]'s feet."))
