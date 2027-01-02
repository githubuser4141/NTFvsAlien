// Checks for the NTF-adapted Tear stockings action and its sock swap mapping.

/datum/unit_test/ntf_tear_stockings
	focus = FALSE

/datum/unit_test/ntf_tear_stockings/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, test_turf)
	target.stat = CONSCIOUS

	var/datum/sex_action/tear_stockings/tear = GLOB.sex_actions[/datum/sex_action/tear_stockings]
	if(!tear)
		return Fail("Tear stockings is missing from GLOB.sex_actions.")
	if(tear.name != "Tear stockings")
		return Fail("Tear stockings has name '[tear.name]'.")
	if(tear.shows_on_menu(target, target))
		return Fail("Tear stockings shows when the target is not wearing socks.")

	var/obj/item/clothing/underwear/socks/white_thigh/socks = new(target)
	target.w_socks = socks
	if(nsfw_ripped_socks_type(socks) != /obj/item/clothing/underwear/socks/thigh_high_ripped)
		return Fail("Thigh-high socks did not map to ripped thigh highs.")
	if(nsfw_get_tearable_socks(target) != socks)
		return Fail("Thigh-high socks were not found as tearable.")
	if(!tear.shows_on_menu(target, target))
		return Fail("Tear stockings does not show for worn thigh-high socks.")
	if(!tear.can_perform(target, target))
		return Fail("Tear stockings can_perform rejected worn thigh-high socks with free hands.")

	var/obj/item/clothing/underwear/socks/ripped = nsfw_tear_target_stockings(target)
	if(!istype(ripped, /obj/item/clothing/underwear/socks/thigh_high_ripped))
		return Fail("Tearing thigh-high socks produced [ripped ? ripped.type : "null"].")
	if(target.w_socks != ripped)
		return Fail("Tearing stockings did not equip the ripped variant.")
	if(!QDELETED(socks))
		return Fail("Old socks were not cleaned up after tearing.")
	if(nsfw_get_tearable_socks(target))
		return Fail("Ripped socks were still considered tearable.")
	if(tear.shows_on_menu(target, target))
		return Fail("Tear stockings still shows after the socks are already ripped.")

	var/obj/item/clothing/underwear/socks/pantyhose/pantyhose = new(target)
	target.w_socks = pantyhose
	if(nsfw_ripped_socks_type(pantyhose) != /obj/item/clothing/underwear/socks/pantyhose_ripped)
		return Fail("Pantyhose did not map to ripped pantyhose.")
	var/obj/item/clothing/underwear/socks/ripped_pantyhose = nsfw_tear_target_stockings(target)
	if(!istype(ripped_pantyhose, /obj/item/clothing/underwear/socks/pantyhose_ripped))
		return Fail("Tearing pantyhose did not produce ripped pantyhose.")

	var/obj/item/clothing/underwear/socks/plain = new(target)
	target.w_socks = plain
	if(nsfw_ripped_socks_type(plain))
		return Fail("Plain short socks should not have a ripped mapping.")
	if(nsfw_tear_target_stockings(target))
		return Fail("Plain short socks were torn despite having no ripped variant.")
