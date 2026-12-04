/datum/censoringforaiaction/thighjob
	name = "Use their thighs to get off"

/datum/censoringforaiaction/thighjob/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/censoringforaiaction/thighjob/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/censoringforaiaction/thighjob/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] grabs [target]'s thighs and shoves [user.p_their()] moooooooo inbetween!"))

/datum/censoringforaiaction/thighjob/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] fucks [target]'s thighs."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 20, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)

	user.moocon.perform_censoringforaiaction(user, 2, 4, TRUE)
	user.moocon.handle_passive_ejaculation(target)

/datum/censoringforaiaction/thighjob/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] pulls [user.p_their()] moooooooo out from inbetween [target]'s thighs."))
