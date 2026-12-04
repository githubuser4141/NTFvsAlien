/datum/censoringforaiaction/blowjob
	name = "Suck them off"
	check_same_tile = FALSE
	check_incapacitated = FALSE

/datum/censoringforaiaction/blowjob/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/blowjob/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/blowjob/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts sucking [target]'s moooooooo..."))

/datum/censoringforaiaction/blowjob/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] sucks [target]'s moooooooo..."))
	user.make_sucking_noise()
	do_thrust_animate(user, target)

	user.moocon.perform_censoringforaiaction(target, 2, 0, TRUE)
	if(!target.moocon.considered_limp())
		var/oxyloss = 1.3
		user.moocon.perform_deepthroat_oxyloss(user, oxyloss)
	if(target.moocon.check_active_ejaculation())
		target.visible_message(span_lovebold("[target] cums into [user]'s mouth!"))
		target.moocon.cum_into(TRUE, user)
		if(isxeno(target))
			var/mob/living/carbon/xenomorph/X = target
			X.impregify(user, HOLE_MOUTH)

/datum/censoringforaiaction/blowjob/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] stops sucking [target]'s moooooooo ..."))

/datum/censoringforaiaction/blowjob/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE
