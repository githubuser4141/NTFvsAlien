/datum/contact_action/legcross
	name = "Leg contact (paired)"
	check_incapacitated = FALSE

/datum/contact_action/legcross/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE


/datum/contact_action/legcross/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/legcross/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/legcross/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_push_animate(user, target)

	user.contact.perform_contact_action(user, 1, 4, TRUE)
	user.contact.handle_passive_outflow(target)

	user.contact.perform_contact_action(target, 1, 4, TRUE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/legcross/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] stops legcross with [target]."))