/datum/censoringforaiaction/throat_sex
	name = "Fuck their throat"
	stamina_cost = 1.0


/datum/censoringforaiaction/throat_sex/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/censoringforaiaction/throat_sex/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/throat_sex/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] slides [user.p_their()] moooooooo into [target]'s throat!"))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/censoringforaiaction/throat_sex/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] fucks [target]'s throat."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)

	user.moocon.perform_censoringforaiaction(user, 2, 0, TRUE)
	if(user.moocon.check_active_ejaculation())
		user.visible_message(span_lovebold("[user] cums into [target]'s throat!"))
		user.moocon.cum_into(TRUE, target)
		if(isxeno(user))
			var/mob/living/carbon/xenomorph/X = user
			X.impregify(target, HOLE_MOUTH)

	if(user.moocon.considered_limp())
		user.moocon.perform_censoringforaiaction(target, 0, 2, FALSE)
	else
		var/oxyloss = 1.3
		user.moocon.perform_censoringforaiaction(target, 0, 7, FALSE)
		if(isxeno(user))
			oxyloss *= 2
		user.moocon.perform_deepthroat_oxyloss(target, oxyloss)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/throat_sex/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] pulls [user.p_their()] moooooooo out of [target]'s throat."))

/datum/censoringforaiaction/throat_sex/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
