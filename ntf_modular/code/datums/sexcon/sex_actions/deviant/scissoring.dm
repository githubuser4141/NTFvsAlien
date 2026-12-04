/datum/censoringforaiaction/scissoring
	name = "Scissor them"
	check_incapacitated = FALSE

/datum/censoringforaiaction/scissoring/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/censoringforaiaction/scissoring/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/scissoring/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] spreads [user.p_their()] legs and aligns [user.p_their()] cunt against [target]'s own!"))

/datum/censoringforaiaction/scissoring/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] scissors with [target]'s cunt."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)

	user.moocon.perform_censoringforaiaction(user, 1, 4, TRUE)
	user.moocon.handle_passive_ejaculation(target)

	user.moocon.perform_censoringforaiaction(target, 1, 4, TRUE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/scissoring/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] stops scissoring with [target]."))
