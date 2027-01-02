// Unit tests for the Rivermist adult port.
//
// These are compiled only in CI/test builds through the module include list's
// UNIT_TESTS guard. They deliberately use manual Fail() checks instead of the
// TEST_ASSERT macros because the bridge include list is processed after
// code/modules/unit_tests/_unit_tests.dm has undefined those macros.
//
// Set focus = TRUE on these tests temporarily when running only the NTF adult
// port checks; the committed state leaves focus = FALSE so the full suite runs.

/datum/unit_test/ntf_erp_preferences_roundtrip
	focus = FALSE

/datum/unit_test/ntf_erp_preferences_roundtrip/Run()
	var/datum/preferences/prefs = allocate(/datum/preferences)
	prefs.ensure_erp_preferences()

	if(!length(get_erp_preference_types()))
		return Fail("No ERP preference types were discovered.")

	var/datum/erp_preference/boolean/allow_horny_leeches/leech_pref = new
	if(leech_pref.get_value(prefs) != FALSE)
		return Fail("allow_horny_leeches did not default to FALSE.")

	if(!prefs.set_erp_pref(leech_pref.type, TRUE))
		return Fail("set_erp_pref refused allow_horny_leeches.")
	if(leech_pref.get_value(prefs) != TRUE)
		return Fail("allow_horny_leeches did not read back TRUE after setting it.")

	var/datum/erp_preference/bitflag/horny_mob_types/types_pref = new
	if(types_pref.get_value(prefs) != HORNY_MOB_TYPE_ALL)
		return Fail("horny_mob_types did not default to HORNY_MOB_TYPE_ALL.")

	if(!prefs.set_erp_pref(types_pref.type, HORNY_MOB_TYPE_BEASTS))
		return Fail("set_erp_pref refused horny_mob_types.")
	if(types_pref.get_value(prefs) != HORNY_MOB_TYPE_BEASTS)
		return Fail("horny_mob_types did not accept HORNY_MOB_TYPE_BEASTS.")

	// Unknown flag bits must be stripped by the sanitizer.
	prefs.set_erp_pref(types_pref.type, HORNY_MOB_TYPE_ALL | (1 << 20))
	prefs.sanitize_erp_preferences()
	if(types_pref.get_value(prefs) != HORNY_MOB_TYPE_ALL)
		return Fail("horny_mob_types did not sanitize to its allowed mask (got [types_pref.get_value(prefs)]).")

	var/datum/erp_preference/bitflag/horny_mobs/mobs_pref = new
	prefs.set_erp_pref(mobs_pref.type, HORNY_MOBS_TAG_MALES)
	if(mobs_pref.get_value(prefs) != HORNY_MOBS_TAG_MALES)
		return Fail("horny_mobs did not accept HORNY_MOBS_TAG_MALES.")

	// A mob cache must expose the same values without a client.
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(!human.has_erp_pref(leech_pref.type))
		return Fail("Mob cache did not expose allow_horny_leeches.")
	if(human.get_erp_pref(mobs_pref.type) != HORNY_MOBS_TAG_MALES)
		return Fail("Mob cache did not expose horny_mobs.")

	var/list/ui_groups = prefs.get_erp_preferences_ui_data(human)
	if(!length(ui_groups))
		return Fail("ERP UI data returned no groups.")
	var/list/first_group = ui_groups[1]
	if(first_group["category"] != "General")
		return Fail("First ERP UI group was not General (got [first_group["category"]]).")

	// allow_reach_under_armor must ignore only the outer suit layer.
	human.gender = FEMALE
	human.vagina = "human"
	var/obj/item/clothing/suit/armor/vest/vest = allocate(/obj/item/clothing/suit/armor/vest, human)
	human.wear_suit = vest
	if(human.sexcon_part_exposed("vagina"))
		return Fail("A blocking suit did not cover the vagina while allow_reach_under_armor was off.")
	prefs.set_erp_pref(/datum/erp_preference/boolean/allow_reach_under_armor, TRUE)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(!human.sexcon_part_exposed("vagina"))
		return Fail("allow_reach_under_armor did not allow access under the blocking suit.")

	// Disconnected-player consent is exposed through the cached-preference helpers.
	human.erp_preferences_owner_ckey = "ntf_unit_test"
	prefs.set_erp_pref(/datum/erp_preference/boolean/allow_player_erp_when_disconnected, TRUE)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(!human.is_disconnected_player_erp_body())
		return Fail("A clientless body with an owner ckey was not recognised as a disconnected player body.")
	if(!human.allows_player_erp_while_disconnected())
		return Fail("allow_player_erp_when_disconnected did not allow the disconnected body.")
	prefs.set_erp_pref(/datum/erp_preference/boolean/allow_player_erp_when_disconnected, FALSE)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(human.allows_player_erp_while_disconnected())
		return Fail("allow_player_erp_when_disconnected did not deny once turned off.")

/datum/unit_test/ntf_sexcon_mechanics
	focus = FALSE

/datum/unit_test/ntf_sexcon_mechanics/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))

	if(!actor.sexcon || !target.sexcon)
		return Fail("Human mobs did not receive a sexcon controller.")

	actor.sexcon.set_orgasm_progress(50)
	if(actor.sexcon.orgasm_progress != 50)
		return Fail("set_orgasm_progress failed (got [actor.sexcon.orgasm_progress]).")
	actor.sexcon.adjust_orgasm_progress(25)
	if(actor.sexcon.orgasm_progress != 75)
		return Fail("adjust_orgasm_progress failed (got [actor.sexcon.orgasm_progress]).")

	actor.sexcon.set_orgasm_progress(ORGASM_PROGRESS_CLIMAX)
	if(!actor.sexcon.check_orgasm_climax())
		return Fail("check_orgasm_climax did not trigger at the threshold.")
	actor.sexcon.set_orgasm_progress(ORGASM_PROGRESS_CLIMAX - 1)
	if(actor.sexcon.check_orgasm_climax())
		return Fail("check_orgasm_climax triggered below the threshold.")

	actor.sexcon.after_ejaculation()
	if(actor.sexcon.orgasm_progress != 0 || actor.sexcon.edging_charge != 0)
		return Fail("Climax did not reset orgasm progress and edging.")

	// External item stimulation used by the erotic leeches.
	actor.sexcon.set_arousal(0)
	actor.sexcon.set_orgasm_progress(0)
	if(!actor.sexcon.stimulate_from_leech(5, 3))
		return Fail("stimulate_from_leech returned FALSE for a living mob.")
	if(actor.sexcon.arousal <= 0 || actor.sexcon.orgasm_progress <= 0)
		return Fail("stimulate_from_leech did not add arousal and orgasm progress.")

	// Auto-clench preference gating and stamina cost.
	var/datum/preferences/prefs = new
	var/datum/erp_preference/boolean/auto_clench/auto_pref = new
	prefs.set_erp_pref(auto_pref.type, TRUE)
	target.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	target.a_intent = INTENT_HARM
	if(!target.sexcon.should_auto_clench_against(actor))
		return Fail("Combat-mode target with auto_clench did not arm auto-clench.")

	var/stamina_before = target.getStaminaLoss()
	var/clench_result = target.sexcon.perform_clench(actor, SEX_FORCE_MID, FALSE)
	if(clench_result == CLENCH_RESULT_NONE)
		return Fail("perform_clench returned NONE.")
	if(target.sexcon.last_clench_time <= 0)
		return Fail("perform_clench did not stamp last_clench_time.")
	if(target.getStaminaLoss() <= stamina_before)
		return Fail("perform_clench did not spend stamina.")

	// Deterministic clench mitigation: pre-arm the brace so auto-clench cannot
	// roll a failure, then check the next incoming act is muffled.
	target.sexcon.set_arousal(0)
	target.sexcon.set_orgasm_progress(0)
	target.sexcon.clench_active_until = world.time + CLENCH_MITIGATION_DURATION
	target.sexcon.incoming_attacker = actor
	target.sexcon.last_clench_time = world.time
	actor.sexcon.set_arousal(0)
	actor.sexcon.perform_sex_action(target, 10, 0, FALSE, 10)
	if(target.sexcon.orgasm_progress <= 0)
		return Fail("Clenched incoming act added no orgasm progress at all.")
	if(target.sexcon.orgasm_progress >= 10)
		return Fail("Clenched incoming act was not mitigated (got [target.sexcon.orgasm_progress]).")

	target.a_intent = INTENT_HELP

/datum/unit_test/ntf_erotic_leech_attachment
	focus = FALSE

/datum/unit_test/ntf_erotic_leech_attachment/Run()
	var/mob/living/carbon/human/host = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	host.gender = FEMALE
	host.vagina = "human"
	host.boobs = "pair"
	host.boobs_size = 3
	host.ass = "pair"
	host.ass_size = 2

	var/datum/preferences/prefs = new
	prefs.set_erp_pref(/datum/erp_preference/boolean/allow_horny_leeches, TRUE)
	prefs.set_erp_pref(/datum/erp_preference/boolean/allow_mob_breeding, TRUE)
	host.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)

	if(!host.leech_slot_available("vagina"))
		return Fail("Vagina leech slot was not available on a selected female human.")

	var/obj/item/natural/worms/leech/erotic/basic/leech = allocate(/obj/item/natural/worms/leech/erotic/basic, run_loc_floor_bottom_left)
	if(!host.attach_leech(leech, "vagina"))
		return Fail("attach_leech failed for a consenting host.")
	if(host.leech_attachments["vagina"] != leech)
		return Fail("Leech was not recorded in the host's attachment list.")
	if(!host.can_host_leech(leech, "vagina"))
		return Fail("can_host_leech returned FALSE immediately after attachment.")

	var/arousal_before = host.sexcon.arousal
	leech.do_attachment_tick(host, "vagina")
	if(host.sexcon.arousal <= arousal_before)
		return Fail("An erotic leech tick did not stimulate the host.")

	if(!host.detach_leech(leech))
		return Fail("detach_leech failed for an attached leech.")
	if(host.leech_attachments["vagina"])
		return Fail("detach_leech left the slot populated.")

	// Aphrodisiac variant: the tick tops the host up with the ported reagent.
	var/obj/item/natural/worms/leech/erotic/aphrodisiac/aphro = allocate(/obj/item/natural/worms/leech/erotic/aphrodisiac, run_loc_floor_bottom_left)
	if(!host.attach_leech(aphro, "vagina"))
		return Fail("Aphrodisiac leech did not attach to a consenting host.")
	aphro.do_attachment_tick(host, "vagina")
	if(host.reagents.get_reagent_amount(/datum/reagent/consumable/aphrodisiac) <= 0)
		return Fail("Aphrodisiac leech tick did not add aphrodisiac reagent.")
	host.detach_leech(aphro)

	// Milky variant: produces milk into its own reagents while latched.
	var/obj/item/natural/worms/leech/erotic/milky/milky = allocate(/obj/item/natural/worms/leech/erotic/milky, run_loc_floor_bottom_left)
	if(!host.attach_leech(milky, "nipple_l"))
		return Fail("Milky leech did not attach to a consenting lactating host.")
	milky.do_attachment_tick(host, "nipple_l")
	if(milky.reagents.get_reagent_amount(/datum/reagent/consumable/milk/human) <= 0)
		return Fail("Milky leech tick did not produce milk.")
	host.detach_leech(milky)

	// Burrowing variant: lays a hosted egg when oviposition and breeding allow it.
	var/obj/item/natural/worms/leech/erotic/burrowing/burrow = allocate(/obj/item/natural/worms/leech/erotic/burrowing, run_loc_floor_bottom_left)
	if(!host.attach_leech(burrow, "vagina"))
		return Fail("Burrowing leech did not attach to a consenting host.")
	if(!burrow.try_lay_leech_egg(host, "vagina"))
		return Fail("Burrowing leech did not lay an egg with breeding/oviposition enabled.")
	if(!length(host.leech_eggs))
		return Fail("Leech egg was not stored inside the host when allow_inside_hatching was on.")
	host.detach_leech(burrow)

	// Condom variant latches onto a penis.
	host.cock = "human"
	var/obj/item/natural/worms/leech/erotic/condom/condom = allocate(/obj/item/natural/worms/leech/erotic/condom, run_loc_floor_bottom_left)
	if(!host.attach_leech(condom, "penis"))
		return Fail("Condom leech did not attach to an exposed penis.")
	host.detach_leech(condom)

	// Without allow_horny_leeches the erotic leech must refuse to latch.
	var/datum/preferences/no_prefs = new
	host.set_cached_erp_preferences(no_prefs.ensure_erp_preferences(), no_prefs.erp_preferences_revision)
	var/obj/item/natural/worms/leech/erotic/velvet/velvet = allocate(/obj/item/natural/worms/leech/erotic/velvet, run_loc_floor_bottom_left)
	if(host.attach_leech(velvet, "vagina"))
		return Fail("Erotic leech attached even though allow_horny_leeches was off.")

/datum/unit_test/ntf_horny_ai_consent
	focus = FALSE

/datum/unit_test/ntf_horny_ai_consent/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/simple_animal/hostile/bear/bear = allocate(/mob/living/simple_animal/hostile/bear, get_step(test_turf, EAST))
	bear.AIStatus = AI_OFF
	bear.gender = MALE

	var/datum/preferences/prefs = new
	prefs.set_erp_pref(/datum/erp_preference/bitflag/horny_mobs, HORNY_MOBS_TAG_MALES)
	prefs.set_erp_pref(/datum/erp_preference/bitflag/horny_mob_types, HORNY_MOB_TYPE_BEASTS)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)

	var/datum/horny_ai/ai = new(bear)
	if(!ai.is_selected_horny_target(human))
		return Fail("A male bear did not select a player who enabled male beasts.")

	bear.gender = FEMALE
	if(ai.is_selected_horny_target(human))
		return Fail("A female bear selected a player who only enabled male mobs.")
	bear.gender = MALE

	human.a_intent = INTENT_HARM
	if(ai.is_selected_horny_target(human))
		return Fail("A combat-mode player was still selected as a horny target.")
	human.a_intent = INTENT_HELP

	prefs.set_erp_pref(/datum/erp_preference/bitflag/horny_mob_types, HORNY_MOB_TYPE_AQUATIC)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(ai.is_selected_horny_target(human))
		return Fail("A player who only enabled aquatic mobs was selected by a bear.")

	// Every NPC action must be in the action registry and hidden from the player menu.
	var/list/npc_action_types = list(
		/datum/sex_action/npc/npc_body_rub,
		/datum/sex_action/npc/npc_vaginal_sex,
		/datum/sex_action/npc/npc_anal_sex,
		/datum/sex_action/npc/npc_vaginal_ride_sex,
		/datum/sex_action/npc/npc_throat_sex,
		/datum/sex_action/npc/npc_handjob,
	)
	for(var/action_type in npc_action_types)
		if(!GLOB.sex_actions[action_type])
			return Fail("NPC action [action_type] was not registered in GLOB.sex_actions.")
		var/datum/sex_action/npc/npc_action = SEX_ACTION(action_type)
		if(npc_action.shows_on_menu(human, human))
			return Fail("NPC action [action_type] leaked into the player action menu.")

	var/list/choices = get_horny_actor_act_choices(bear, human)
	if(!length(choices))
		return Fail("A male bear had no NPC action choices for a human target.")
	var/has_body_rub = FALSE
	for(var/choice in choices)
		if(choice == /datum/sex_action/npc/npc_body_rub)
			has_body_rub = TRUE
			break
	if(!has_body_rub)
		return Fail("The always-available body rub fallback was missing from the horny AI choices.")

	qdel(ai)
