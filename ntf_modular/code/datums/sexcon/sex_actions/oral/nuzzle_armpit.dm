/datum/censoringforaiaction/armpit_nuzzle
	name = "Nuzzle their armpit"
	check_incapacitated = FALSE
	heal_sex = FALSE

/datum/censoringforaiaction/armpit_nuzzle/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/armpit_nuzzle/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return TRUE

/datum/censoringforaiaction/armpit_nuzzle/on_start(mob/living/carbon/user, mob/living/carbon/target)
	..()
	user.visible_message(span_warning("[user] moves [user.p_their()] head against [target]'s armpit..."))


/datum/censoringforaiaction/armpit_nuzzle/on_perform(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(user.moocon.do_message_signature("[type]", FALSE))
		user.visible_message(user.moocon.spanify_force("[user] [user.moocon.get_generic_force_adjective()] nuzzles [target]'s armpit..."))

/datum/censoringforaiaction/armpit_nuzzle/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	user.visible_message(span_warning("[user] stops nuzzling [target]'s armpit..."))
