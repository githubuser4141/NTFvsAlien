/datum/censoringforaiaction/flock_anus
	name = "Finger butt"
	heal_sex = FALSE

/datum/censoringforaiaction/flock_anus/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/flock_anus/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/flock_anus/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts fingering [user.p_their()] butt..."))

/datum/censoringforaiaction/flock_anus/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] fingers [user.p_their()] butt..."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.moocon.perform_censoringforaiaction(user, 2, 6, TRUE)
	user.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/flock_anus/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] stops fingering [user.p_their()] butt."))

/datum/censoringforaiaction/flock_anus/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
