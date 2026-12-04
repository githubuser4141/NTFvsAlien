/datum/censoringforaiaction/frotting
	name = "Frot them"
	check_incapacitated = FALSE

/datum/censoringforaiaction/frotting/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/frotting/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/frotting/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] shoves [user.p_their()] moooooooo against [target]'s own!"))

/datum/censoringforaiaction/frotting/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] frots cocks together with [target]'s."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 20, TRUE, 5, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(user, 1, 4, TRUE)
	user.moocon.handle_passive_ejaculation(target)

	user.moocon.perform_censoringforaiaction(target, 1, 4, TRUE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/frotting/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] lets go of both their cocks."))
