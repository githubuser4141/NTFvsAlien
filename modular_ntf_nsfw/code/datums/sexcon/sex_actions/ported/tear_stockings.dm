// Port of Rivermist's other/tear_stockings.dm, adapted to NTF's socks
// underwear items. NTF already ships ripped sock variants; this action swaps a
// wearer's tearable socks for the matching ripped variant, preserving colour.

/// Returns the ripped variant for a pair of worn socks, or null when the socks
/// are not tearable (already ripped, or a type with no ripped sprite).
/proc/nsfw_ripped_socks_type(obj/item/clothing/underwear/socks/socks)
	if(!istype(socks))
		return null
	if(istype(socks, /obj/item/clothing/underwear/socks/stockings_ripped) || istype(socks, /obj/item/clothing/underwear/socks/thigh_high_ripped) || istype(socks, /obj/item/clothing/underwear/socks/pantyhose_ripped) || istype(socks, /obj/item/clothing/underwear/socks/pantyhose_ripped_stir))
		return null
	switch(socks.icon_state)
		if("white_thigh", "thin_thigh", "black_thigh")
			return /obj/item/clothing/underwear/socks/thigh_high_ripped
		// Ankle/crew-length plain socks and short socks use the ripped knee-high
		// stockings variant; colour is carried over below so black/white pairs
		// keep their tone (and greyscale pairs keep their custom colour).
		if("white_norm", "white_short", "black_norm", "black_short")
			return /obj/item/clothing/underwear/socks/stockings_ripped
		if("white_knee", "thin_knee", "black_knee")
			return /obj/item/clothing/underwear/socks/stockings_ripped
		if("pantyhose")
			return /obj/item/clothing/underwear/socks/pantyhose_ripped
		if("pantyhose-stir")
			return /obj/item/clothing/underwear/socks/pantyhose_ripped_stir
	return null

/// Returns [target]'s worn tearable socks, or null.
/proc/nsfw_get_tearable_socks(mob/living/carbon/human/target)
	if(!ishuman(target))
		return null
	var/obj/item/clothing/underwear/socks/socks = target.w_socks
	if(!nsfw_ripped_socks_type(socks))
		return null
	return socks

/// Tear [target]'s worn socks, replacing them with the matching ripped variant.
/// Returns the new item, or null if there was nothing tearable.
/proc/nsfw_tear_target_stockings(mob/living/carbon/human/target)
	if(!ishuman(target))
		return null
	var/obj/item/clothing/underwear/socks/old_socks = nsfw_get_tearable_socks(target)
	if(!old_socks)
		return null
	var/ripped_type = nsfw_ripped_socks_type(old_socks)
	var/obj/item/clothing/underwear/socks/ripped_socks = new ripped_type(target)
	ripped_socks.color = old_socks.color
	// Plain black ankle/short socks are not greyscale items; carry their tone
	// onto the greyscale ripped variant instead of leaving it default white.
	if(isnull(ripped_socks.color) && (old_socks.icon_state in list("black", "black_norm", "black_short", "black_knee", "black_thigh")))
		ripped_socks.color = "#222222"
	ripped_socks.update_greyscale()
	target.w_socks = ripped_socks
	target.update_inv_socks()
	qdel(old_socks)
	return ripped_socks

/datum/sex_action/tear_stockings
	name = "Tear stockings"
	check_same_tile = FALSE
	continous = FALSE
	do_time = 3 SECONDS
	stamina_cost = 0.3
	heal_sex = FALSE

/datum/sex_action/tear_stockings/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(target))
		return FALSE
	if(!nsfw_get_tearable_socks(target))
		return FALSE
	// Need at least one free hand to hook fingers into the stockings.
	if(user.get_active_held_item() && user.get_inactive_held_item())
		return FALSE
	return TRUE

/datum/sex_action/tear_stockings/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(target))
		return FALSE
	if(!nsfw_get_tearable_socks(target))
		return FALSE
	if(user.get_active_held_item() && user.get_inactive_held_item())
		return FALSE
	return ..()

/datum/sex_action/tear_stockings/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/obj/item/clothing/underwear/socks/socks = nsfw_get_tearable_socks(target)
	if(!socks)
		return
	var/whose = user == target ? "[user.p_their()] own" : "[target]'s"
	user.visible_message(span_warning("[user] hooks [user.p_their()] fingers into [whose] [socks.name]..."))

/datum/sex_action/tear_stockings/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/obj/item/clothing/underwear/socks/socks = nsfw_get_tearable_socks(target)
	if(!socks)
		return
	var/whose = user == target ? "[user.p_their()] own" : "[target]'s"
	var/socks_name = socks.name
	user.visible_message(span_warning("[user] rips [whose] [socks_name] into ragged ladders!"))
	var/obj/item/clothing/underwear/socks/ripped = nsfw_tear_target_stockings(target)
	if(ripped && target != user)
		to_chat(target, span_warning("Your [socks_name] are torn into ragged ladders!"))

/datum/sex_action/tear_stockings/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	// Nothing extra: the tear line is the completion message.
