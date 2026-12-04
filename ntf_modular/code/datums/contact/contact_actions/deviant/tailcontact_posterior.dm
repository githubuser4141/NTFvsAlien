/datum/contact_action/tailcontact_posterior
	name = "Tail contact (rear)"
	check_incapacitated = FALSE

/datum/contact_action/tailcontact_posterior/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(!user.contact.can_use_tail())
		return TRUE
	if(isxeno(user))
		return TRUE
	return FALSE

/datum/contact_action/tailcontact_posterior/can_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(!user.contact.can_use_tail())
		return TRUE
	if(isxeno(user))
		return TRUE
	return FALSE

/datum/contact_action/tailcontact_posterior/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))
	playsound(target, pick(list('ntf_modular/sound/misc/mat/insert (1).ogg','ntf_modular/sound/misc/mat/insert (2).ogg')), 20, TRUE, 7, ignore_walls = FALSE)

/datum/contact_action/tailcontact_posterior/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	playsound(target, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
	do_push_animate(user, target)


	if(user.contact.considered_limp())
		user.contact.perform_contact_action(target, 1.2, 4, FALSE)
	else
		user.contact.perform_contact_action(target, 2.4, 9, FALSE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/tailcontact_posterior/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))