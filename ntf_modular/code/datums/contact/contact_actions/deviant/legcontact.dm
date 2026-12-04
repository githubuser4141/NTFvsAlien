/datum/contact_action/legcontact
	name = "Leg contact"

/datum/contact_action/legcontact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/contact_action/legcontact/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/contact_action/legcontact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/legcontact/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] [user.contact.get_generic_force_adjective()] presses [target]'s thighs."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 20, TRUE, 5, ignore_walls = FALSE)
	do_push_animate(user, target)

	user.contact.perform_contact_action(user, 2, 4, TRUE)
	user.contact.handle_passive_outflow(target)

/datum/contact_action/legcontact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))