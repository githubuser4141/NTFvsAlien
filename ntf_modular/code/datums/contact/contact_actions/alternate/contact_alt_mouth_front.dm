/datum/contact_action/contact_alt_mouth_front
	name = "Alternate front contact"
	require_grab = TRUE
	stamina_cost = 1.0


/datum/contact_action/contact_alt_mouth_front/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/contact_action/contact_alt_mouth_front/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_mouth_front/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/contact_alt_mouth_front/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	target.make_drawing_noise()
	do_push_animate(target, user)

	user.contact.perform_contact_action(user, 2, 4, TRUE)
	user.contact.handle_passive_outflow(target)

	user.contact.perform_contact_action(target, 0, 2, FALSE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/contact_alt_mouth_front/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] pulls [target]'s head away."))

/datum/contact_action/contact_alt_mouth_front/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE