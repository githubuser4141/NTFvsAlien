/datum/contact_action/contact_alt_lower_2
	name = "Alternate nuzzle"
	require_grab = TRUE
	stamina_cost = 1.0
	heal_contact = FALSE


/datum/contact_action/contact_alt_lower_2/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_lower_2/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_lower_2/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/contact_alt_lower_2/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))

	user.contact.perform_contact_action(user, 0.5, 0, TRUE)
	user.contact.handle_passive_outflow(target)

/datum/contact_action/contact_alt_lower_2/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/contact_alt_lower_2/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE