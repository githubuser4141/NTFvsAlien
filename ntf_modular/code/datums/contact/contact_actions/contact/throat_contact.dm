/datum/contact_action/throat_contact
	name = "Throat contact"
	stamina_cost = 1.0


/datum/contact_action/throat_contact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/contact_action/throat_contact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/throat_contact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/contact_action/throat_contact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_push_animate(user, target)

	user.contact.perform_contact_action(user, 2, 0, TRUE)
	if(user.contact.check_active_outflow())
		user.visible_message(span_lovebold("[user] makes contact with [target]."))
		user.contact.fluid_into(TRUE, target)
		if(isxeno(user))
			var/mob/living/carbon/xenomorph/X = user
			X.impregify(target, OPENING_MOUTH)

	if(user.contact.considered_limp())
		user.contact.perform_contact_action(target, 0, 2, FALSE)
	else
		var/oxyloss = 1.3
		user.contact.perform_contact_action(target, 0, 7, FALSE)
		if(isxeno(user))
			oxyloss *= 2
		user.contact.perform_deepthroat_oxyloss(target, oxyloss)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/throat_contact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/throat_contact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE