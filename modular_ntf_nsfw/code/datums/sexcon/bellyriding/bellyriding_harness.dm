// Attaches the bellyriding harness component to the module's existing gear
// harness while it is worn. Same-type proc overrides keep this module-only;
// no base clothing file is edited.

/obj/item/clothing/under/lewd/gear_harness/equipped(mob/user, slot)
	. = ..()
	if(!ishuman(user) || slot != SLOT_W_UNIFORM)
		return
	var/mob/living/carbon/human/wearer = user
	if(!wearer.GetComponent(/datum/component/bellyriding))
		wearer.AddComponent(/datum/component/bellyriding, src)

/obj/item/clothing/under/lewd/gear_harness/unequipped(mob/unequipper, slot)
	. = ..()
	remove_bellyriding_component(unequipper)

/obj/item/clothing/under/lewd/gear_harness/dropped(mob/user)
	. = ..()
	remove_bellyriding_component(user)

/obj/item/clothing/under/lewd/gear_harness/proc/remove_bellyriding_component(mob/user)
	if(!ishuman(user))
		return
	var/datum/component/bellyriding/comp = user.GetComponent(/datum/component/bellyriding)
	if(comp && comp.harness == src)
		qdel(comp)
