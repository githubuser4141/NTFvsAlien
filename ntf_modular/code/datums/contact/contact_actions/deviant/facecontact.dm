/datum/contact_action/facecontact
	name = "Face contact"
	check_incapacitated = FALSE

/datum/contact_action/facecontact/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/facecontact/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/facecontact/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/facecontact/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.do_message_signature("[type]"))
		user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	target.make_drawing_noise()
	do_push_animate(user, target)

	user.contact.perform_contact_action(user, 1, 3, TRUE)
	user.contact.handle_passive_outflow(target)

	var/oxyloss = 1.3
	if(isxeno(user))
		oxyloss *= 2
	user.contact.perform_deepthroat_oxyloss(target, oxyloss)
	user.contact.perform_contact_action(target, 0, 2, FALSE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/facecontact/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/facecontact/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE

/datum/contact_action/face_contacttwo
	name = "Face contact (front)"

/datum/contact_action/face_contacttwo/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/face_contacttwo/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/contact_action/face_contacttwo/on_start(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/face_contacttwo/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(user.contact.spanify_force("[user] makes contact with [target]."))
	target.make_drawing_noise()

	user.contact.perform_contact_action(user, 1, 3, TRUE)
	user.contact.handle_passive_outflow(target)

	var/oxyloss = 1.3
	if(isxeno(user))
		oxyloss *= 2
	user.contact.perform_deepthroat_oxyloss(target, oxyloss)
	user.contact.perform_contact_action(target, 0, 2, FALSE)
	target.contact.handle_passive_outflow(user)

/datum/contact_action/face_contacttwo/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	playsound(src, pick(list('ntf_modular/sound/misc/cork_pop.ogg','ntf_modular/sound/misc/cork_pop (2).ogg')), 75, TRUE, 7, ignore_walls = FALSE)
	user.visible_message(span_warning("[user] makes contact with [target]."))

/datum/contact_action/face_contacttwo/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user.contact.finished_check())
		return TRUE
	return FALSE