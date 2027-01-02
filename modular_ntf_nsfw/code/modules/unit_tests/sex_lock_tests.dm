// Checks for the module-only sex-lock resource registry.

/datum/unit_test/ntf_sex_locks
	focus = FALSE

/datum/unit_test/ntf_sex_locks/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/partner = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	var/mob/living/carbon/human/third = allocate(/mob/living/carbon/human, get_step(test_turf, WEST))
	actor.stat = CONSCIOUS
	partner.stat = CONSCIOUS
	third.stat = CONSCIOUS
	actor.gender = MALE
	actor.cock = "human"
	actor.vagina = null
	partner.gender = FEMALE
	partner.vagina = "human"
	partner.ass = "pair"
	partner.ass_size = 2
	nsfw_clear_locks_for_mob(actor)
	nsfw_clear_locks_for_mob(partner)
	nsfw_clear_locks_for_mob(third)

	var/datum/sex_action/vaginal_sex/vaginal = GLOB.sex_actions[/datum/sex_action/vaginal_sex]
	if(!vaginal)
		return Fail("Vaginal sex action is missing.")
	var/list/resources = nsfw_action_lock_resources(vaginal, actor, partner)
	var/has_actor_penis = FALSE
	var/has_target_vagina = FALSE
	for(var/list/resource as anything in resources)
		if(resource["host"] == actor && resource["slot"] == "penis")
			has_actor_penis = TRUE
		if(resource["host"] == partner && resource["slot"] == "vagina")
			has_target_vagina = TRUE
	if(!has_actor_penis || !has_target_vagina)
		return Fail("Vaginal sex lock resources did not include the actor penis and target vagina.")

	if(!nsfw_can_acquire_action_locks(vaginal, actor, partner, actor.sexcon))
		return Fail("Free resources were reported as locked.")
	var/list/acquired = nsfw_acquire_action_locks(vaginal, actor, partner, actor.sexcon)
	if(!length(acquired))
		return Fail("Lock acquisition returned no locks.")
	if(!nsfw_find_sex_lock(actor, "penis") || !nsfw_find_sex_lock(partner, "vagina"))
		return Fail("Acquired locks were not findable.")
	if(!nsfw_can_acquire_action_locks(vaginal, actor, partner, actor.sexcon))
		return Fail("Same owner was treated as blocked by its own locks.")
	if(nsfw_can_acquire_action_locks(vaginal, actor, partner, third.sexcon))
		return Fail("A second controller was allowed to claim locked resources.")
	if(!nsfw_get_action_lock_reason(vaginal, actor, partner, third.sexcon))
		return Fail("Locked action had no user-facing reason.")
	if(nsfw_get_action_lock_reason(vaginal, actor, partner, actor.sexcon))
		return Fail("Owner saw its own lock as a block reason.")
	nsfw_release_action_locks(actor.sexcon)
	if(nsfw_find_sex_lock(actor, "penis") || nsfw_find_sex_lock(partner, "vagina"))
		return Fail("Releasing action locks left entries behind.")
	if(!nsfw_can_acquire_action_locks(vaginal, actor, partner, third.sexcon))
		return Fail("Resources stayed blocked after release.")

	// Explicit lock helpers on the controller.
	var/datum/nsfw_sex_lock/explicit = actor.sexcon.add_sex_lock(partner, "anus")
	if(!explicit)
		return Fail("add_sex_lock() failed.")
	if(!third.sexcon.check_sex_lock(partner, "anus"))
		return Fail("check_sex_lock() did not report another controller's explicit lock.")
	if(actor.sexcon.check_sex_lock(partner, "anus"))
		return Fail("check_sex_lock() reported the owner's own lock as a conflict.")
	if(!nsfw_find_sex_lock(partner, "anus", null, third.sexcon))
		return Fail("Explicit lock was not visible to another controller.")
	nsfw_release_action_locks(actor.sexcon)

	// Held/storage actions also reserve the active hand.
	var/datum/sex_action/held_mob_fuck/vaginal/held_vaginal = GLOB.sex_actions[/datum/sex_action/held_mob_fuck/vaginal]
	if(!held_vaginal)
		return Fail("Held vaginal action is missing.")
	var/list/held_resources = nsfw_action_lock_resources(held_vaginal, actor, partner)
	var/has_hand_lock = FALSE
	for(var/list/resource as anything in held_resources)
		if(resource["host"] == actor && istext(resource["slot"]) && findtext(resource["slot"], "hand") == 1)
			has_hand_lock = TRUE
	if(!has_hand_lock)
		return Fail("Held-mob action did not reserve the active hand.")

	nsfw_clear_locks_for_mob(actor)
	nsfw_clear_locks_for_mob(partner)
	nsfw_clear_locks_for_mob(third)
	if(length(GLOB.nsfw_sex_locks))
		return Fail("Locks remained globally after cleanup.")
