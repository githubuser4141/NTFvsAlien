/datum/contact_action/force_drain_bodyplan
	name = "Lower drain"
	check_same_tile = FALSE

/datum/contact_action/force_drain_bodyplan/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_drain_bodyplan/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	var/holding = user.get_active_held_item()
	if(!istype(holding, /obj/item/reagent_containers/glass) && !istype(holding, /obj/item/reagent_containers/cup) && !istype(holding, /obj/item/reagent_containers/food/drinks))
		return FALSE
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/force_drain_bodyplan/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] starts stroking [target] into [user.get_active_held_item()]..."))

/datum/contact_action/force_drain_bodyplan/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	playsound(user, 'ntf_modular/sound/misc/mat/fingering.ogg', 30, TRUE, 7, ignore_walls = FALSE)

	user.contact.perform_contact_action(target, 4, 4, TRUE)

	target.contact.handle_protrusion_milking(user)

/datum/contact_action/force_drain_bodyplan/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops stroking [target] into the container."))

/datum/contact_action/force_drain_bodyplan/is_finished(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(target.contact.finished_check())
		return TRUE
	return FALSE