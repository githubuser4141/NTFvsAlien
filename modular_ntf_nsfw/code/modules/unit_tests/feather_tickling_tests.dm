// Checks for the Feather tickle action, feather item and zone helpers.

/datum/unit_test/ntf_feather_tickling
	focus = FALSE

/datum/unit_test/ntf_feather_tickling/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	target.gender = FEMALE
	target.vagina = "human"
	target.cock = null
	target.testicles = null
	target.boobs = "pair"
	target.boobs_size = 3

	var/datum/sex_action/feather_tickling/action = GLOB.sex_actions[/datum/sex_action/feather_tickling]
	if(!action)
		return Fail("Feather tickle is missing from GLOB.sex_actions.")
	if(action.name != "Feather tickle")
		return Fail("Feather tickle has name '[action.name]'.")

	var/obj/item/feather/feather = new(actor)
	if(!actor.put_in_active_hand(feather))
		return Fail("Could not put the feather into the actor's active hand.")
	if(feather.icon_state != "feather")
		return Fail("Feather item did not keep its icon state.")

	actor.zone_selected = BODY_ZONE_CHEST
	if(nsfw_find_held_feather(actor) != feather)
		return Fail("Held feather was not found.")
	if(!nsfw_feather_zone_supported(BODY_ZONE_CHEST))
		return Fail("Chest was not a supported feather zone.")
	if(!action.shows_on_menu(actor, target))
		return Fail("Feather tickle did not show for an exposed chest with a held feather.")
	if(!action.can_perform(actor, target))
		return Fail("Feather tickle can_perform rejected an exposed chest with a held feather.")
	if(action.area_name(target, BODY_ZONE_CHEST) != "nipples on her breasts")
		return Fail("Unexpected chest area wording: [action.area_name(target, BODY_ZONE_CHEST)]")

	actor.zone_selected = BODY_ZONE_PRECISE_GROIN
	if(!action.shows_on_menu(actor, target) || !action.can_perform(actor, target))
		return Fail("Feather tickle rejected an exposed pussy on the groin zone.")
	if(action.area_name(target, BODY_ZONE_PRECISE_GROIN) != "cunt and inner thighs")
		return Fail("Unexpected groin area wording: [action.area_name(target, BODY_ZONE_PRECISE_GROIN)]")

	// Unsupported zones and missing feathers hide the action.
	actor.zone_selected = "back"
	if(action.shows_on_menu(actor, target) || action.can_perform(actor, target))
		return Fail("Feather tickle accepted an unsupported zone.")
	actor.zone_selected = BODY_ZONE_CHEST
	actor.dropItemToGround(feather)
	if(nsfw_find_held_feather(actor))
		return Fail("Dropped feather was still found in hand.")
	if(action.shows_on_menu(actor, target) || action.can_perform(actor, target))
		return Fail("Feather tickle still showed/performed without a held feather.")

	var/datum/supply_packs/supplies/feathers/pack = new
	if(!pack.contains || !length(pack.contains))
		return Fail("Feather bundle supply pack has no contents.")
