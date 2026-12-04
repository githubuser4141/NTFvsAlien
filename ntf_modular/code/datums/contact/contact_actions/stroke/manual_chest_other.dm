/datum/contact_action/manual_chest_other
	name = "Chest contact"
	check_same_tile = FALSE
	heal_contact = FALSE

/datum/contact_action/manual_chest_other/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/manual_chest_other/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/manual_chest_other/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/manual_chest_other/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))

	user.contact.perform_contact_action(target, 1, 4, TRUE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/manual_chest_other/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/manual_chest_other/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE