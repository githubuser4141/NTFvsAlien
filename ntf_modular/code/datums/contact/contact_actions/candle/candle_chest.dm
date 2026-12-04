/datum/contact_action/candle_chest
	name = "Apply warm wax to their chest"
	heal_contact = FALSE

/datum/contact_action/candle_chest/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!get_candle_in_either_hand(user))
		return FALSE
	return TRUE

/datum/contact_action/candle_chest/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE

	if(!get_candle_in_either_hand(user))
		return FALSE
	var/obj/item/tool/candle/C = get_candle_in_either_hand(user)
	if(!C.heat)
		to_chat(usr, span_warning("Light it first!"))
		return FALSE

	return TRUE

/datum/contact_action/candle_chest/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/candle_chest/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))

	user.contact.perform_contact_action(target, 0.5, 0, TRUE)
	target.contact.handle_passive_outflow(user)

	if(prob(33))
		to_chat(target, span_warning("It's hot!"))
		playsound(src, 'sound/items/cig_snuff.ogg', 20, FALSE, 7, ignore_walls = FALSE)

/datum/contact_action/candle_chest/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/candle_chest/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE