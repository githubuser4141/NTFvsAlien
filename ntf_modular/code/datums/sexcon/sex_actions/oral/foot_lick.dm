/datum/censoringforaiaction/foot_lick
	name = "Lick their feet"
	check_same_tile = FALSE
	check_incapacitated = FALSE
	heal_sex = FALSE

/datum/censoringforaiaction/foot_lick/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/foot_lick/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/foot_lick/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] starts licking [target]'s feet..."))

/datum/censoringforaiaction/foot_lick/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]"))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] licks [target]'s feet..."))
	user.make_sucking_noise()

/datum/censoringforaiaction/foot_lick/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops licking [target]'s feet ..."))
