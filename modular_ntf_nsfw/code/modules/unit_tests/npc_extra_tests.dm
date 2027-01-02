// Checks for the additional hidden NPC actions and their horny-AI act choice
// wiring (facesitting, anal riding, breast acts).

/datum/unit_test/ntf_npc_extra_actions
	focus = FALSE

/datum/unit_test/ntf_npc_extra_actions/Run()
	var/list/expected = list(
		/datum/sex_action/npc/npc_facesitting = "Facesitting",
		/datum/sex_action/npc/npc_anal_ride_sex = "Anal riding",
		/datum/sex_action/npc/npc_breast/suck = "Suck breasts",
		/datum/sex_action/npc/npc_breast/squeeze = "Squeeze breasts",
	)
	for(var/action_type in expected)
		var/datum/sex_action/action = GLOB.sex_actions[action_type]
		if(!action)
			return Fail("NPC action [action_type] is missing from GLOB.sex_actions.")
		if(action.name != expected[action_type])
			return Fail("NPC action [action_type] has name '[action.name]', expected '[expected[action_type]]'.")
		if(action.shows_on_menu(null, null))
			return Fail("NPC action [action_type] should stay hidden from the player menu.")

	var/datum/sex_action/npc/npc_facesitting/facesit = GLOB.sex_actions[/datum/sex_action/npc/npc_facesitting]
	if(facesit.scene_interaction != SEX_SCENE_INTERACTION_ORAL || facesit.scene_user_slot != SEX_SCENE_SLOT_VAGINA || facesit.scene_target_slot != SEX_SCENE_SLOT_MOUTH)
		return Fail("NPC facesitting does not have the expected oral scene roles.")
	var/datum/sex_action/npc/npc_anal_ride_sex/analride = GLOB.sex_actions[/datum/sex_action/npc/npc_anal_ride_sex]
	if(analride.scene_interaction != SEX_SCENE_INTERACTION_PENETRATION || analride.scene_user_slot != SEX_SCENE_SLOT_ANUS || analride.scene_target_slot != SEX_SCENE_SLOT_PENIS)
		return Fail("NPC anal riding does not have the expected penetration scene roles.")

	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	target.gender = FEMALE
	target.vagina = "human"
	target.cock = "human"
	target.boobs = "pair"
	target.boobs_size = 3
	var/datum/preferences/prefs = new
	target.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)

	// Male hunter with a penis: anal riding and breast acts become available.
	var/mob/living/simple_animal/hostile/bear/male_hunter = allocate(/mob/living/simple_animal/hostile/bear, test_turf)
	male_hunter.gender = MALE
	male_hunter.AIStatus = AI_OFF
	var/list/male_choices = get_horny_actor_act_choices(male_hunter, target)
	if(!(/datum/sex_action/npc/npc_anal_ride_sex in male_choices))
		return Fail("A penis-bearing hunter did not get NPC anal riding as an act choice.")
	if(!(/datum/sex_action/npc/npc_breast/suck in male_choices) || !(/datum/sex_action/npc/npc_breast/squeeze in male_choices))
		return Fail("A hunter facing a breasted target did not get the NPC breast acts.")

	// Female hunter: facesitting becomes available.
	var/mob/living/simple_animal/hostile/retaliate/goat/female_hunter = allocate(/mob/living/simple_animal/hostile/retaliate/goat, get_step(test_turf, WEST))
	female_hunter.gender = FEMALE
	female_hunter.AIStatus = AI_OFF
	var/list/female_choices = get_horny_actor_act_choices(female_hunter, target)
	if(!(/datum/sex_action/npc/npc_facesitting in female_choices))
		return Fail("A vagina-bearing hunter did not get NPC facesitting as an act choice.")
