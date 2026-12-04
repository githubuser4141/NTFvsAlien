/datum/contact_action/contact_alt_armpit
	name = "Alternate armpit contact"
	require_grab = TRUE
	stamina_cost = 1.0
	heal_contact = FALSE


/datum/contact_action/contact_alt_armpit/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_armpit/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_armpit/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/contact_alt_armpit/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]", FALSE))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	do_push_animate(target, user)

	user.contact.perform_contact_action(user, 0.5, 0, TRUE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/contact_alt_armpit/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/contact_alt_armpit/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE