/datum/censoringforaiaction/facesitting
	name = "Sit on their face"
	check_incapacitated = FALSE

/datum/censoringforaiaction/facesitting/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/facesitting/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/facesitting/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] sits [user.p_their()] butt on [target]'s face!"))

/datum/censoringforaiaction/facesitting/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/verbstring = pick(list("rubs", "smushes", "forces"))
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] [verbstring] [user.p_their()] butt against [target] face."))
	target.make_sucking_noise()
	do_thrust_animate(user, target)

	user.moocon.perform_censoringforaiaction(user, 1, 3, TRUE)
	user.moocon.handle_passive_ejaculation(target)

	var/oxyloss = 1.3
	if(isxeno(user))
		oxyloss *= 2
	user.moocon.perform_deepthroat_oxyloss(target, oxyloss)
	user.moocon.perform_censoringforaiaction(target, 0, 2, FALSE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/facesitting/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] gets off [target]'s face."))

/datum/censoringforaiaction/facesitting/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE

/datum/censoringforaiaction/facesittingtwo
	name = "Sit on their face with cunt"

/datum/censoringforaiaction/facesittingtwo/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/facesittingtwo/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/facesittingtwo/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] sits [user.p_their()] cunt on [target]'s face!"))

/datum/censoringforaiaction/facesittingtwo/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	var/verbstring = pick(list("rubs", "smushes", "forces"))
	user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] [verbstring] their cunt against [target] face."))
	target.make_sucking_noise()

	user.moocon.perform_censoringforaiaction(user, 1, 3, TRUE)
	user.moocon.handle_passive_ejaculation(target)

	var/oxyloss = 1.3
	if(isxeno(user))
		oxyloss *= 2
	user.moocon.perform_deepthroat_oxyloss(target, oxyloss)
	user.moocon.perform_censoringforaiaction(target, 0, 2, FALSE)
	target.moocon.handle_passive_ejaculation(user)

/datum/censoringforaiaction/facesittingtwo/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] gets off [target]'s face."))

/datum/censoringforaiaction/facesittingtwo/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.moocon.finished_check())
		return TRUE
	return FALSE
