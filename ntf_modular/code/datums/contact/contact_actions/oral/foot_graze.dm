/datum/contact_action/foot_graze
	name = "Foot contact (graze)"
	check_same_tile = FALSE
	check_incapacitated = FALSE
	heal_contact = FALSE

/datum/contact_action/foot_graze/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/foot_graze/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/foot_graze/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts grazing [target]'s feet..."))

/datum/contact_action/foot_graze/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	user.make_drawing_noise()

/datum/contact_action/foot_graze/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops grazing [target]'s feet ..."))