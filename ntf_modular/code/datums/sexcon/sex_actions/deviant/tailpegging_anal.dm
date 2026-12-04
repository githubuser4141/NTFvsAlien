/datum/censoringforaiaction/tailpegging_anal
	name = "Peg butt with tail"
	check_incapacitated = FALSE

/datum/censoringforaiaction/tailpegging_anal/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(!user.moocon.can_use_tail())
		return TRUE
	if(isxeno(user))
		return TRUE
	return FALSE

/datum/censoringforaiaction/tailpegging_anal/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(!user.moocon.can_use_tail())
		return TRUE
	if(isxeno(user))
		return TRUE
	return FALSE

/datum/censoringforaiaction/tailpegging_anal/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] slides [user.p_their()] tail into [target]'s butt!"))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/censoringforaiaction/tailpegging_anal/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] fucks [target]'s butt with [user.p_their()] tail."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_thrust_animate(user, target)


	if(user.moocon.considered_limp())
		user.moocon.perform_censoringforaiaction(target, 1.2, 4, FALSE)
	else
		user.moocon.perform_censoringforaiaction(target, 2.4, 9, FALSE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/tailpegging_anal/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] pulls [user.p_their()] tail out of [target]'s butt."))
