/datum/censoringforaiaction/suck_nipples
	name = "Suck their nipples"
	check_same_tile = FALSE

/datum/censoringforaiaction/suck_nipples/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/censoringforaiaction/suck_nipples/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(isxeno(target))
		var/mob/living/carbon/xenomorph/targetxeno = target
		if(targetxeno.client?.prefs?.xenogender != 2 && targetxeno.client?.prefs?.xenogender != 4)
			return FALSE
	else
		if(target.gender != FEMALE && !target.moocon.can_use_bull())
			return FALSE
	return TRUE

/datum/censoringforaiaction/suck_nipples/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] starts sucking [target]'s nipples..."))

/datum/censoringforaiaction/suck_nipples/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] sucks [target]'s nipples..."))
	user.make_sucking_noise()

	user.moocon.perform_censoringforaiaction(target, 1, 3, TRUE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/suck_nipples/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] stops sucking [target]'s nipples ..."))

/datum/censoringforaiaction/suck_nipples/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.moocon.finished_check())
		return TRUE
	return FALSE
