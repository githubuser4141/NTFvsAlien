/datum/contact_action/manual_rear
	name = "Manual contact (rear)"
	heal_contact = FALSE

/datum/contact_action/manual_rear/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/contact_action/manual_rear/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user != target)
		return FALSE
	return TRUE

/datum/contact_action/manual_rear/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/manual_rear/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 5, ignore_walls = FALSE)

	user.contact.perform_contact_action(user, 2, 6, TRUE)
	user.contact.handle_passive_outflow(user)

/datum/contact_action/manual_rear/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/manual_rear/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE