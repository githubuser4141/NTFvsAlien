GLOBAL_DATUM_INIT(bodyplan_menu_state, /datum/ui_state/bodyplan_menu, new)

/datum/ui_state/bodyplan_menu/can_use_topic(src_object, mob/user)
	. = UI_CLOSE
	if(check_rights_for(user.client, R_ADMIN))
		. = UI_INTERACTIVE
	else if(istype(src_object, /datum/bodyplan_menu))
		var/datum/bodyplan_menu/GM = src_object
		if(GM.human == user)
			. = UI_INTERACTIVE
