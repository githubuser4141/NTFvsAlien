// Focused checks for the additional foot and nipple actions ported from
// Rivermist's foot_tail.dm / masturbation/nipples.dm. Kept separate from the
// scene/body/prefs suites so menu/anatomy regressions are easy to spot.

/datum/unit_test/ntf_port_extra_actions
	focus = FALSE

/datum/unit_test/ntf_port_extra_actions/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	actor.gender = FEMALE
	target.gender = FEMALE
	actor.vagina = "human"
	target.vagina = "human"
	actor.boobs = "pair"
	actor.boobs_size = 3
	target.boobs = "pair"
	target.boobs_size = 3

	var/list/expected_types = list(
		/datum/sex_action/footjob_vagina = "Foot-rub pussy",
		/datum/sex_action/foot_grind_vagina = "Foot-grind pussy",
		/datum/sex_action/use_their_feet_vagina = "Ride feet",
		/datum/sex_action/masturbate_nipples = "Rub nipples",
		/datum/sex_action/masturbate_other_nipples = "Nipple rubbing",
	)
	for(var/action_type in expected_types)
		var/datum/sex_action/action = GLOB.sex_actions[action_type]
		if(!action)
			return Fail("Action [action_type] is missing from GLOB.sex_actions.")
		if(action.name != expected_types[action_type])
			return Fail("Action [action_type] has name '[action.name]', expected '[expected_types[action_type]]'.")

	var/datum/sex_action/footjob_vagina/rub = GLOB.sex_actions[/datum/sex_action/footjob_vagina]
	if(!rub.shows_on_menu(actor, target))
		return Fail("Foot-rub pussy does not show for an actor with legs and a target with a pussy.")
	if(!rub.meets_anatomy_requirements(actor, target))
		return Fail("Foot-rub pussy anatomy requirements rejected a target with an exposed pussy.")
	var/datum/sex_action/foot_grind_vagina/grind = GLOB.sex_actions[/datum/sex_action/foot_grind_vagina]
	if(!grind.meets_anatomy_requirements(actor, target))
		return Fail("Foot-grind pussy anatomy requirements rejected a target with an exposed pussy.")
	var/datum/sex_action/use_their_feet_vagina/ride = GLOB.sex_actions[/datum/sex_action/use_their_feet_vagina]
	if(!ride.shows_on_menu(actor, target))
		return Fail("Ride feet does not show when both mobs have legs.")
	if(!ride.meets_anatomy_requirements(actor, target))
		return Fail("Ride feet anatomy requirements rejected an actor with an exposed pussy.")

	var/datum/sex_action/masturbate_nipples/self_nipples = GLOB.sex_actions[/datum/sex_action/masturbate_nipples]
	if(!self_nipples.shows_on_menu(actor, actor))
		return Fail("Rub nipples does not show as a self action.")
	if(self_nipples.shows_on_menu(actor, target))
		return Fail("Rub nipples showed as a partner action.")
	if(!self_nipples.meets_anatomy_requirements(actor, actor))
		return Fail("Rub nipples anatomy requirements rejected an exposed chest.")
	var/datum/sex_action/masturbate_other_nipples/other_nipples = GLOB.sex_actions[/datum/sex_action/masturbate_other_nipples]
	if(!other_nipples.shows_on_menu(actor, target))
		return Fail("Nipple rubbing does not show as a partner action.")
	if(!other_nipples.meets_anatomy_requirements(actor, target))
		return Fail("Nipple rubbing anatomy requirements rejected an exposed chest.")

	if(sexcon_chest_description(actor) != "breasts")
		return Fail("sexcon_chest_description did not describe a size-3 chest as 'breasts'.")
	actor.boobs_size = 1
	if(sexcon_chest_description(actor) != "flat chest")
		return Fail("sexcon_chest_description did not describe a size-1 chest as 'flat chest'.")

	// Foot covering multipliers: bare > stockings > shoes.
	var/list/bare = sexcon_foot_covering_info(actor)
	if(bare["desc"] != "bare" || bare["mult"] != 1)
		return Fail("Bare feet did not return the bare multiplier.")
	var/obj/item/clothing/underwear/socks/socks = new(actor)
	actor.w_socks = socks
	var/list/stocking = sexcon_foot_covering_info(actor)
	if(stocking["desc"] != "stocking-clad" || stocking["mult"] != 0.8)
		return Fail("Socks did not count as stocking-clad feet.")
