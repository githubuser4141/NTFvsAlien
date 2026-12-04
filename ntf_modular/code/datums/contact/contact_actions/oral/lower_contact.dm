/datum/contact_action/lower_contact
	name = "Lower contact (mouth)"
	check_same_tile = FALSE
	check_incapacitated = FALSE

/datum/contact_action/lower_contact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/lower_contact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/lower_contact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))


/datum/contact_action/lower_contact/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	user.make_drawing_noise()

	user.contact.perform_contact_action(target, 1, 3, TRUE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/lower_contact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))


/datum/contact_action/lower_contact/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE