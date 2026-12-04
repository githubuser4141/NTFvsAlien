/// Holder for the TGUI bodyplan menu.
/mob/living/carbon/human/var/datum/bodyplan_menu/bodyplan_menu = null

/mob/living/carbon/human/verb/bodyplan_select()
	set category = "IC"
	set name = "Bodyplan Selection"
	set desc = "Press 'em"
	set src = usr

	select_bodyplan(usr, src)

/mob/living/carbon/human/proc/select_bodyplan(mob/user, mob/target)
	if(!species?.has_bodyplan_selection)
		return

	if(isnull(bodyplan_menu))
		bodyplan_menu = new (src)

	bodyplan_menu.ui_interact(user)

/mob/living/carbon/human/Destroy()
	QDEL_NULL(bodyplan_menu)
	return ..()

/mob/living/carbon/human/Login()
	. = ..()
	if(client)
		update_bodyplan()
