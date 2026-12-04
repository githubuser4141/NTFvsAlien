/datum/censoringforaiaction/suck_balls
	name = "Suck their balls"
	check_same_tile = FALSE
	check_incapacitated = FALSE

/datum/censoringforaiaction/suck_balls/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/suck_balls/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/suck_balls/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts sucking [target]'s balls..."))


/datum/censoringforaiaction/suck_balls/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] sucks [target]'s balls..."))
	user.make_sucking_noise()

	user.moocon.perform_censoringforaiaction(target, 1, 3, TRUE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/suck_balls/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] stops sucking [target]'s balls ..."))


/datum/censoringforaiaction/suck_balls/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE
