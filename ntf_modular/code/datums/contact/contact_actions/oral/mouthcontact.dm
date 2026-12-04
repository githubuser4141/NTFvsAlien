/datum/contact_action/mouthcontact
	name = "Mouth contact"
	check_same_tile = FALSE
	check_incapacitated = FALSE

/datum/contact_action/mouthcontact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/mouthcontact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/mouthcontact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/mouthcontact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	user.make_drawing_noise()
	do_push_animate(user, target)

	user.contact.perform_contact_action(target, 2, 0, TRUE)
	if(!target.contact.considered_limp())
		var/oxyloss = 1.3
		user.contact.perform_deepthroat_oxyloss(user, oxyloss)
	if(target.contact.check_active_outflow())
		target.visible_message(span_lovebold("[user] makes contact with [target]."))
		target.contact.fluid_into(TRUE, user)
		if(isxeno(target))
			var/mob/living/carbon/xenomorph/X = target
			X.impregify(user, OPENING_MOUTH)

/datum/contact_action/mouthcontact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/mouthcontact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE