// Checks for the adapted Lap (spider lap) NPC action and its fluid selection.

/datum/unit_test/ntf_spider_lap
	focus = FALSE

/datum/unit_test/ntf_spider_lap/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	target.stat = CONSCIOUS
	target.gender = FEMALE
	target.vagina = "human"
	target.testicles = null
	target.boobs = null

	var/datum/sex_action/npc/npc_spider_lap/action = GLOB.sex_actions[/datum/sex_action/npc/npc_spider_lap]
	if(!action)
		return Fail("Lap is missing from GLOB.sex_actions.")
	if(action.name != "Lap")
		return Fail("Lap has name '[action.name]'.")
	if(action.shows_on_menu(target, target))
		return Fail("Lap should stay hidden from the player menu.")

	if(nsfw_has_lappable_fluid(target))
		return Fail("A target with no fluid was considered lappable.")

	var/datum/nsfw_body/body = target.get_nsfw_body()
	if(!body)
		return Fail("Target did not get a body adapter.")
	body.add_nsfw_fluid(NSFW_SLOT_VAGINA, /datum/reagent/consumable/nutriment/cum/girl, 20)
	if(!nsfw_has_lappable_fluid(target))
		return Fail("A target with vaginal fluid was not considered lappable.")
	if(action.pick_lap_slot(target) != NSFW_SLOT_VAGINA)
		return Fail("Lap did not pick the vagina with fluid.")
	var/before = body.get_nsfw_fluid(NSFW_SLOT_VAGINA)
	var/taken = action.lap_fluid(target, target, NSFW_SLOT_VAGINA)
	if(taken != 2)
		return Fail("Lap took [taken] units instead of 2.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != before - 2)
		return Fail("Lap did not remove the taken units from the vagina.")

	// A penis-bearing target's cum behind the cock is also lappable.
	body.clear_nsfw_fluids(NSFW_SLOT_VAGINA)
	target.testicles = "pair"
	body.sync(FALSE)
	body.add_nsfw_fluid(NSFW_SLOT_TESTICLES, /datum/reagent/consumable/nutriment/cum, 5)
	if(action.pick_lap_slot(target) != NSFW_SLOT_TESTICLES)
		return Fail("Lap did not pick testicles when they held fluid.")

	// The horny AI adds Lap when the target has lappable fluid.
	var/mob/living/simple_animal/hostile/bear/hunter = allocate(/mob/living/simple_animal/hostile/bear, test_turf)
	hunter.AIStatus = AI_OFF
	var/list/choices = get_horny_actor_act_choices(hunter, target)
	if(!(/datum/sex_action/npc/npc_spider_lap in choices))
		return Fail("Horny AI did not include Lap for a target with fluid.")
