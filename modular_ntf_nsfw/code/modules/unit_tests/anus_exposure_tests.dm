// Checks for the module-only anus presence/exposure model.

/datum/unit_test/ntf_anus_exposure
	focus = FALSE

/datum/unit_test/ntf_anus_exposure/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	actor.gender = MALE
	actor.cock = "human"
	actor.testicles = "pair"
	target.gender = FEMALE
	target.vagina = "human"
	target.cock = null
	target.testicles = null
	target.ass = null
	target.ass_size = 0
	target.nsfw_anus_present_override = null
	target.nsfw_anus_exposed_override = null

	var/datum/nsfw_custom_action_data/action_data = new
	action_data.name = "Test Anus Custom"
	action_data.required_user_part = NSFW_CUSTOM_PART_PENIS
	action_data.required_target_part = NSFW_CUSTOM_PART_ANUS
	action_data.stamina_cost = 0
	action_data.sound_kind = "none"
	var/datum/sex_action/nsfw_custom/anus_action = new(action_data)

	if(target.sexcon_has_ass(FALSE) || target.sexcon_has_anus(FALSE))
		return Fail("A target with no butt reported an anus in auto mode.")
	if(anus_action.can_perform(actor, target))
		return Fail("Custom anus action accepted a target with no anus.")

	// Explicit exposure also makes the anus present, even without a butt.
	if(target.nsfw_cycle_anus_exposure() != "exposed")
		return Fail("First anus cycle did not expose the anus.")
	if(!target.sexcon_has_anus(FALSE) || !target.sexcon_has_anus(TRUE))
		return Fail("Explicitly exposed anus was not present/exposed.")
	var/datum/nsfw_body/body = target.get_nsfw_body()
	body.sync(FALSE)
	var/datum/nsfw_organ/anus = body.get_nsfw_organ(NSFW_SLOT_ANUS)
	if(!anus || !anus.present || !anus.exposed)
		return Fail("Body adapter anus did not follow the explicit exposure model.")
	if(body.add_nsfw_fluid(NSFW_SLOT_ANUS, /datum/reagent/consumable/nutriment/cum, 5) != 5)
		return Fail("Explicitly exposed anus could not hold fluid.")
	if(!anus_action.can_perform(actor, target))
		return Fail("Custom anus action rejected an explicitly exposed anus.")

	// Hidden keeps it present but inaccessible to the custom anus check.
	if(target.nsfw_cycle_anus_exposure() != "hidden")
		return Fail("Second anus cycle did not hide the anus.")
	body.sync(FALSE)
	if(target.sexcon_has_anus(TRUE))
		return Fail("Hidden anus still reported as exposed.")
	if(anus_action.can_perform(actor, target))
		return Fail("Custom anus action accepted a hidden anus.")

	// Auto with no butt returns to absent.
	if(target.nsfw_cycle_anus_exposure() != "auto")
		return Fail("Third anus cycle did not return to auto.")
	if(target.sexcon_has_anus(FALSE))
		return Fail("Auto anus without a butt was still present.")

	// Auto with a butt follows the butt clothing exposure.
	target.ass = "pair"
	target.ass_size = 2
	body.sync(FALSE)
	if(!target.sexcon_has_anus(TRUE))
		return Fail("Auto anus with a naked butt was not exposed.")
	if(!anus_action.can_perform(actor, target))
		return Fail("Custom anus action rejected an exposed auto anus.")
	var/obj/item/clothing/under/color/grey/uniform = allocate(/obj/item/clothing/under/color/grey)
	target.equip_to_slot(uniform, SLOT_W_UNIFORM)
	body.sync(FALSE)
	if(target.sexcon_has_anus(TRUE))
		return Fail("Auto anus stayed exposed under a standard uniform.")
	if(anus_action.can_perform(actor, target))
		return Fail("Custom anus action accepted an anus covered by a uniform.")
	target.dropItemToGround(uniform)
	body.sync(FALSE)
	if(!target.sexcon_has_anus(TRUE))
		return Fail("Removing the uniform did not restore the auto anus.")
