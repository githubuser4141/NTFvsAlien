// Checks for the adapted self-oral and head-guided oral actions.

/datum/unit_test/ntf_self_oral_head
	focus = FALSE

/datum/unit_test/ntf_self_oral_head/Run()
	var/list/expected = list(
		/datum/sex_action/self_oral/blowjob = "Self-blowjob",
		/datum/sex_action/self_oral/cunnilingus = "Self-cunnilingus",
		/datum/sex_action/self_oral/rimjob = "Self-rimjob",
		/datum/sex_action/self_oral/suckle = "Self-suckle",
		/datum/sex_action/head_oral/blowjob = "Head blowjob",
		/datum/sex_action/head_oral/cunnilingus = "Head cunnilingus",
		/datum/sex_action/thigh_head = "Thigh-tuck head",
	)
	for(var/action_type in expected)
		var/datum/sex_action/action = GLOB.sex_actions[action_type]
		if(!action)
			return Fail("Action [action_type] is missing from GLOB.sex_actions.")
		if(action.name != expected[action_type])
			return Fail("Action [action_type] has name '[action.name]', expected '[expected[action_type]]'.")

	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	actor.gender = MALE
	actor.cock = "human"
	actor.vagina = null
	actor.testicles = null
	actor.ass = "pair"
	actor.ass_size = 2
	actor.boobs = "pair"
	actor.boobs_size = 3

	var/datum/sex_action/self_oral/blowjob/self_bj = GLOB.sex_actions[/datum/sex_action/self_oral/blowjob]
	if(!self_bj.shows_on_menu(actor, actor) || self_bj.shows_on_menu(actor, target))
		return Fail("Self-blowjob menu visibility is wrong.")
	if(!self_bj.can_perform(actor, actor))
		return Fail("Self-blowjob can_perform rejected a penis-bearing actor.")
	if(self_bj.can_perform(actor, target))
		return Fail("Self-blowjob allowed a non-self target.")

	var/datum/sex_action/self_oral/cunnilingus/self_cun = GLOB.sex_actions[/datum/sex_action/self_oral/cunnilingus]
	actor.gender = FEMALE
	actor.cock = null
	actor.vagina = "human"
	if(!self_cun.can_perform(actor, actor))
		return Fail("Self-cunnilingus can_perform rejected a vagina-bearing actor.")

	var/datum/sex_action/self_oral/rimjob/self_rim = GLOB.sex_actions[/datum/sex_action/self_oral/rimjob]
	if(!self_rim.can_perform(actor, actor))
		return Fail("Self-rimjob can_perform rejected an actor with an ass.")
	actor.ass = null
	actor.ass_size = 0
	if(self_rim.can_perform(actor, actor))
		return Fail("Self-rimjob allowed a target with no ass.")
	actor.ass = "pair"
	actor.ass_size = 2

	var/datum/sex_action/self_oral/suckle/self_suckle = GLOB.sex_actions[/datum/sex_action/self_oral/suckle]
	if(!self_suckle.can_perform(actor, actor))
		return Fail("Self-suckle can_perform rejected an actor with breasts.")
	actor.boobs = null
	actor.boobs_size = 0
	if(self_suckle.can_perform(actor, actor))
		return Fail("Self-suckle allowed an actor with no breasts.")
	actor.boobs = "pair"
	actor.boobs_size = 3

	// Partner head-guided actions.
	actor.gender = MALE
	actor.cock = "human"
	actor.vagina = null
	var/datum/sex_action/head_oral/blowjob/head_bj = GLOB.sex_actions[/datum/sex_action/head_oral/blowjob]
	if(!head_bj.shows_on_menu(actor, target) || !head_bj.can_perform(actor, target))
		return Fail("Head blowjob did not show/perform for a penis-bearing actor and live target.")
	if(head_bj.shows_on_menu(actor, actor) || head_bj.can_perform(actor, actor))
		return Fail("Head blowjob allowed self-targeting.")
	if(head_bj.scene_interaction != SEX_SCENE_INTERACTION_ORAL || head_bj.scene_user_slot != SEX_SCENE_SLOT_PENIS || head_bj.scene_target_slot != SEX_SCENE_SLOT_MOUTH)
		return Fail("Head blowjob has wrong scene metadata.")

	actor.gender = FEMALE
	actor.cock = null
	actor.vagina = "human"
	var/datum/sex_action/head_oral/cunnilingus/head_cun = GLOB.sex_actions[/datum/sex_action/head_oral/cunnilingus]
	if(!head_cun.shows_on_menu(actor, target) || !head_cun.can_perform(actor, target))
		return Fail("Head cunnilingus did not show/perform for a vagina-bearing actor and live target.")
	if(head_cun.scene_user_slot != SEX_SCENE_SLOT_VAGINA)
		return Fail("Head cunnilingus has wrong scene metadata.")

	var/datum/sex_action/thigh_head/thigh = GLOB.sex_actions[/datum/sex_action/thigh_head]
	if(!thigh.shows_on_menu(actor, target) || !thigh.can_perform(actor, target))
		return Fail("Thigh-tuck head did not show/perform for two humans.")
	if(thigh.shows_on_menu(actor, actor) || thigh.can_perform(actor, actor))
		return Fail("Thigh-tuck head allowed self-targeting.")
	target.stat = DEAD
	if(head_cun.can_perform(actor, target))
		return Fail("Head cunnilingus allowed a dead target.")
	if(thigh.can_perform(actor, target))
		return Fail("Thigh-tuck head allowed a dead target.")
