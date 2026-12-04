/datum/contact_action/force_lower_nuzzle
	name = "Guided nuzzle"
	require_grab = TRUE
	stamina_cost = 1.0
	heal_contact = FALSE


/datum/contact_action/force_lower_nuzzle/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_lower_nuzzle/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_lower_nuzzle/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/force_lower_nuzzle/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))

	user.contact.perform_contact_action(user, 0.5, 0, TRUE)
	user.contact.handle_passive_outflow(target)

/datum/contact_action/force_lower_nuzzle/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/force_lower_nuzzle/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE