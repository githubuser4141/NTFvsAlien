/datum/censoringforaiaction/force_nipple_sex
	name = "Force them to fuck nipple"
	require_grab = TRUE
	stamina_cost = 1.0

/datum/censoringforaiaction/force_nipple_sex/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/force_nipple_sex/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/force_nipple_sex/on_start(mob/living/carbon/user, mob/living/carbon/target)
	target.visible_message(span_warning("[user] grabs [target] and shoves [target.p_their()] moooooooo into [user.p_their()]  own nipple!"))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/censoringforaiaction/force_nipple_sex/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] fucks [user.p_their()]  nipple against [target]'s moooooooo forcibly."))
	target.make_sucking_noise()

	user.moocon.perform_censoringforaiaction(user, 2, 4, TRUE)
	if(target.moocon.check_active_ejaculation())
		user.visible_message(span_love("[target] cums into [user]'s nipple!"))
		target.moocon.cum_into(FALSE, user)
		if(isxeno(target))
			var/mob/living/carbon/xenomorph/X = target
			X.impregify(user, HOLE_NIPPLE)

	if(user.moocon.considered_limp())
		user.moocon.perform_censoringforaiaction(target, 1.2, 3, FALSE)
	else
		user.moocon.perform_censoringforaiaction(target, 2.4, 7, FALSE)
	user.moocon.handle_passive_ejaculation(target)

/datum/censoringforaiaction/force_nipple_sex/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] pulls [target]'s moooooooo out of [user.p_their()]  nipple."))

/datum/censoringforaiaction/force_nipple_sex/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
