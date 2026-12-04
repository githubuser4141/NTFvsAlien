/datum/contact_action/manual_chest
	name = "Chest contact"
	heal_contact = FALSE

/datum/contact_action/manual_chest/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE

	return TRUE

/datum/contact_action/manual_chest/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user != target)
		return FALSE


	return TRUE

/datum/contact_action/manual_chest/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/manual_chest/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))

	user.contact.perform_contact_action(user, 1, 4, TRUE)
	user.contact.handle_passive_outflow(user)

/datum/contact_action/manual_chest/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/manual_chest/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE