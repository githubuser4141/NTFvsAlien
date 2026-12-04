/datum/censoringforaiaction/censored_ride_sex
	name = "Ride them"
	stamina_cost = 1.0
	aggro_grab_instead_same_tile = FALSE
	check_incapacitated = FALSE

/datum/censoringforaiaction/censored_ride_sex/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/censored_ride_sex/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/censored_ride_sex/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] gets on top of [target] and begins riding them with [user.p_their()] cunt!"))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/censoringforaiaction/censored_ride_sex/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] rides [target]."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)


	if(target.moocon.considered_limp())
		user.moocon.perform_censoringforaiaction(user, 1.2, 0, TRUE)
		user.moocon.perform_censoringforaiaction(target, 1.2, 3, TRUE)
	else
		user.moocon.perform_censoringforaiaction(user, 2.4, 0, TRUE)
		user.moocon.perform_censoringforaiaction(target, 2.4, 7, TRUE)
	user.moocon.handle_passive_ejaculation(target)

	if(target.moocon.check_active_ejaculation())
		target.visible_message(span_lovebold("[target] cums into [user]'s cunt!"))
		target.moocon.cum_into(FALSE, user)
	if(isxeno(user))
		var/mob/living/carbon/xenomorph/X = user
		X.xenoimpregify(target)




/datum/censoringforaiaction/censored_ride_sex/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] gets off [target]."))

/datum/censoringforaiaction/censored_ride_sex/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
