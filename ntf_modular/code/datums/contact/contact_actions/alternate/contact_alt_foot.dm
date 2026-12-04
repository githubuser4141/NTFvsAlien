/datum/contact_action/contact_alt_foot
	name = "Alternate foot contact"
	check_same_tile = FALSE
	require_grab = TRUE
	stamina_cost = 1.0
	heal_contact = FALSE

/datum/contact_action/contact_alt_foot/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_foot/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/contact_alt_foot/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] shoves [user.p_their()] feet against [target]'s head!"))

/datum/contact_action/contact_alt_foot/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	target.make_drawing_noise()

/datum/contact_action/contact_alt_foot/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] pulls [user.p_their()] feet away from [target]'s head."))