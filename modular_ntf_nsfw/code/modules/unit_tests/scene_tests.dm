// Focused unit tests for Stage 1 of the Rivermist scene port.
//
// Reference for expected behaviour:
//   tmp/ref-rivermist/code/modules/unit_tests/sex_scene.dm:565-721
//   tmp/ref-rivermist/code/modules/unit_tests/sex_scene.dm:12-107
//
// Manual Fail() checks are used instead of TEST_ASSERT macros because this
// file is included through the NTF adult module bridge after the base test
// macros have been undefined (same convention as rivermist_port_tests.dm).

/datum/ntf_scene_climax_probe
	var/received = FALSE
	var/climax_count = 0
	var/datum/sex_action/action

/datum/ntf_scene_climax_probe/proc/on_climax(datum/source, mob/living/climaxer, datum/sex_scene_action/runtime_action)
	SIGNAL_HANDLER
	received = TRUE
	climax_count++
	action = runtime_action?.action

/datum/unit_test/ntf_scene_recognizes_spitroast_pattern
	focus = FALSE

/datum/unit_test/ntf_scene_recognizes_spitroast_pattern/Run()
	var/mob/living/carbon/human/focus = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/oral_partner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/penetrating_partner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/sex_controller/oral_session = focus.sexcon
	var/datum/sex_controller/penetration_session = penetrating_partner.sexcon
	if(!oral_session || !penetration_session)
		return Fail("Allocated humans did not receive sex controllers.")

	oral_session.set_target(oral_partner)
	penetration_session.set_target(focus)
	var/datum/sex_scene_action/oral_action = oral_session.start_scene_action(SEX_ACTION(/datum/sex_action/blowjob))
	if(!oral_action)
		return Fail("blowjob did not register a runtime scene action.")
	if(!focus.sex_scene)
		return Fail("Starting an action did not bind the actor to a scene.")
	if(oral_session.scene != focus.sex_scene)
		return Fail("The initiating controller did not join the shared scene.")

	var/list/oral_roles = focus.sex_scene.get_roles_for(focus, SEX_SCENE_INTERACTION_ORAL, SEX_SCENE_ROLE_GIVER)
	if(length(oral_roles) != 1)
		return Fail("Expected one oral-giver role on the focus, got [length(oral_roles)].")
	var/datum/sex_scene_role/oral_role = oral_roles[1]
	if(oral_role.body_slot != SEX_SCENE_SLOT_MOUTH)
		return Fail("The oral-giver role did not occupy the focus's mouth (got [oral_role.body_slot]).")
	if(focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_SPITROAST))
		return Fail("One action should not form a multi-action pattern.")

	// Pattern desirability used by future AI acquisition.
	var/datum/sex_action/compatible_ai_action = SEX_ACTION(/datum/sex_action/npc/npc_vaginal_sex)
	var/datum/sex_action/incompatible_ai_action = SEX_ACTION(/datum/sex_action/npc/npc_throat_sex)
	if(!compatible_ai_action || !incompatible_ai_action)
		return Fail("Expected NPC sex actions to exist in GLOB.sex_actions.")
	var/compatible_partner_desirability = focus.sex_scene.get_action_pattern_desirability(compatible_ai_action, penetrating_partner, focus, TRUE)
	if(compatible_partner_desirability != 4)
		return Fail("A distinct partner penetrating the focus should receive the spit-roast AI desirability (got [compatible_partner_desirability]).")
	var/same_partner_desirability = focus.sex_scene.get_action_pattern_desirability(compatible_ai_action, oral_partner, focus)
	if(same_partner_desirability != 0)
		return Fail("The oral partner should not satisfy the pattern's distinct-partner requirement (got [same_partner_desirability]).")
	var/incompatible_action_desirability = focus.sex_scene.get_action_pattern_desirability(incompatible_ai_action, penetrating_partner, focus, TRUE)
	if(incompatible_action_desirability != 0)
		return Fail("An action which does not fill the missing penetration role should not receive a pattern bonus (got [incompatible_action_desirability]).")

	var/datum/sex_scene_action/penetration_action = penetration_session.start_scene_action(SEX_ACTION(/datum/sex_action/vaginal_sex))
	if(!penetration_action)
		return Fail("vaginal_sex did not register a runtime scene action.")
	if(penetration_session.scene != focus.sex_scene)
		return Fail("The second actor did not join the focus's shared scene.")

	var/list/pattern_matches = focus.get_active_sex_scene_patterns(SEX_SCENE_PATTERN_SPITROAST)
	if(length(pattern_matches) != 1)
		return Fail("Oral giving plus vaginal penetration should form one spit-roast pattern (got [length(pattern_matches)]).")
	var/datum/sex_scene_pattern_match/pattern_match = pattern_matches[1]
	if(pattern_match.focus != focus)
		return Fail("The pattern did not identify the participant occupying both required roles.")
	if(length(pattern_match.actions) != 2)
		return Fail("The pattern did not retain both contributing actions.")
	if(length(pattern_match.participants) != 3)
		return Fail("The pattern did not retain all three participants.")
	if(length(pattern_match.counterparts) != 2)
		return Fail("The pattern did not preserve requirement-ordered partners for presentation.")
	if(!oral_partner.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_SPITROAST))
		return Fail("Partners should be able to query patterns involving them.")
	if(!penetrating_partner.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_SPITROAST))
		return Fail("All involved mobs should share the recognized pattern.")
	var/start_message = pattern_match.pattern.get_start_message(pattern_match)
	var/end_message = pattern_match.pattern.get_end_message(pattern_match)
	var/climax_message = pattern_match.pattern.get_climax_message(pattern_match, focus)
	if(!findtext(start_message, "[focus]"))
		return Fail("The pattern did not provide a focus-aware start message.")
	if(!findtext(end_message, "[focus]"))
		return Fail("The pattern did not provide a focus-aware end message.")
	if(!findtext(climax_message, "[focus]"))
		return Fail("The pattern did not provide a focus-aware climax message.")

	// UI projection for the session that owns the focus and for a partner.
	var/list/pattern_ui_data = oral_session.get_scene_patterns_ui_data()
	if(length(pattern_ui_data) != 1)
		return Fail("An involved session should expose the active pattern to its UI (got [length(pattern_ui_data)]).")
	var/list/pattern_ui_entry = pattern_ui_data[1]
	if(pattern_ui_entry["name"] != "Spit-roasting")
		return Fail("The UI received the wrong pattern label (got [pattern_ui_entry["name"]]).")
	if(!pattern_ui_entry["isFocus"])
		return Fail("The focus's session should mark the pattern as centered on its user.")
	var/list/partner_pattern_ui_data = penetration_session.get_scene_patterns_ui_data()
	if(length(partner_pattern_ui_data) != 1)
		return Fail("An involved partner's session should expose the active pattern.")
	var/list/partner_pattern_ui_entry = partner_pattern_ui_data[1]
	if(partner_pattern_ui_entry["isFocus"])
		return Fail("A partner's session should not mark the pattern as centered on its user.")
	if(partner_pattern_ui_entry["focusName"] != focus.name)
		return Fail("A partner's session should identify the pattern's focus.")

	// Direct effect-context modification and receive_sex_action integration.
	var/datum/sex_scene_effect/focus_effect = new(oral_action, focus, oral_partner, TRUE)
	focus_effect.arousal_amt = 10
	focus_effect.orgasm_amt = 10
	focus.sex_scene.modify_action_effect(focus_effect)
	if(abs(focus_effect.arousal_amt - 11.5) > 0.01 || abs(focus_effect.orgasm_amt - 11.5) > 0.01)
		return Fail("The focus did not receive the spit-roast pleasure multiplier (arousal=[focus_effect.arousal_amt], orgasm=[focus_effect.orgasm_amt]).")
	qdel(focus_effect)

	var/datum/sex_scene_effect/partner_effect = new(oral_action, oral_partner, focus, FALSE)
	partner_effect.arousal_amt = 10
	partner_effect.orgasm_amt = 10
	focus.sex_scene.modify_action_effect(partner_effect)
	if(abs(partner_effect.arousal_amt - 10.5) > 0.01 || abs(partner_effect.orgasm_amt - 10.5) > 0.01)
		return Fail("Other involved participants did not receive their pattern multiplier (arousal=[partner_effect.arousal_amt], orgasm=[partner_effect.orgasm_amt]).")
	qdel(partner_effect)

	focus.sexcon.set_arousal(0)
	focus.sexcon.set_orgasm_progress(0)
	focus.sexcon.clench_active_until = 0
	focus.a_intent = INTENT_HELP
	penetration_session.perform_sex_action(focus, 10, 0, FALSE, 10)
	if(abs(focus.sexcon.arousal - 11.5) > 0.01)
		return Fail("receive_sex_action did not apply the focus pleasure multiplier (arousal=[focus.sexcon.arousal]).")
	if(focus.sexcon.orgasm_progress <= 0)
		return Fail("receive_sex_action did not build orgasm progress under the pattern.")

	// Climax hook: one pattern announcement per climax, fanned out as a signal.
	var/datum/ntf_scene_climax_probe/probe = allocate(/datum/ntf_scene_climax_probe)
	probe.RegisterSignal(focus, COMSIG_SEX_SCENE_CLIMAX, TYPE_PROC_REF(/datum/ntf_scene_climax_probe, on_climax))
	if(!focus.sexcon.handle_scene_climax())
		return Fail("handle_scene_climax did not dispatch the active pattern.")
	if(!probe.received || probe.climax_count != 1)
		return Fail("The scene climax signal did not reach the participant exactly once (got [probe.climax_count]).")
	if(probe.action != SEX_ACTION(/datum/sex_action/blowjob))
		return Fail("The scene climax signal did not carry the live runtime action.")
	if(focus.sexcon.handle_scene_climax())
		return Fail("A second climax within the guard window announced twice.")
	probe.UnregisterSignal(focus, COMSIG_SEX_SCENE_CLIMAX)

	var/active_pattern_desirability = focus.sex_scene.get_action_pattern_desirability(compatible_ai_action, penetrating_partner, focus)
	if(active_pattern_desirability != 0)
		return Fail("An already-active pattern should not keep attracting redundant AI actions.")

	// Removing the oral action must clear the pattern immediately.
	oral_session.stop_scene_action()
	if(focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_SPITROAST))
		return Fail("Removing a required action did not end the pattern immediately.")

	penetration_session.stop_scene_action()
	if(focus.sex_scene)
		return Fail("The scene was not cleaned up after every action ended.")
	if(oral_session.scene || penetration_session.scene)
		return Fail("A controller retained its scene after the scene ended.")

/datum/unit_test/ntf_scene_supersedes_late_joins_and_falls_back
	focus = FALSE

/datum/unit_test/ntf_scene_supersedes_late_joins_and_falls_back/Run()
	var/mob/living/carbon/human/focus = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/oral_partner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/vaginal_partner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/anal_partner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/late_partner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)

	var/datum/sex_controller/oral_session = focus.sexcon
	var/datum/sex_controller/vaginal_session = vaginal_partner.sexcon
	var/datum/sex_controller/anal_session = anal_partner.sexcon
	var/datum/sex_controller/late_session = late_partner.sexcon
	if(!oral_session || !vaginal_session || !anal_session || !late_session)
		return Fail("Allocated humans did not receive sex controllers.")

	oral_session.set_target(oral_partner)
	vaginal_session.set_target(focus)
	anal_session.set_target(focus)

	var/datum/sex_scene_action/oral_action = oral_session.start_scene_action(SEX_ACTION(/datum/sex_action/blowjob))
	var/datum/sex_scene_action/vaginal_action = vaginal_session.start_scene_action(SEX_ACTION(/datum/sex_action/vaginal_sex))
	if(!oral_action || !vaginal_action)
		return Fail("The oral/vaginal actions did not register with the shared scene.")
	if(!focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_SPITROAST))
		return Fail("Oral plus one penetration should begin as a spit-roast.")

	var/datum/sex_scene_action/anal_action = anal_session.start_scene_action(SEX_ACTION(/datum/sex_action/anal_sex))
	if(!anal_action)
		return Fail("The anal action did not register with the shared scene.")
	if(!focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_AIRTIGHT))
		return Fail("Oral, vaginal and anal roles with distinct partners should form an airtight pattern.")
	if(focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_SPITROAST))
		return Fail("The complete airtight pattern should suppress its smaller spit-roast subsets.")
	if(focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_DOUBLE_PENETRATION))
		return Fail("The complete airtight pattern should suppress its double-penetration subset.")

	var/list/airtight_matches = focus.get_active_sex_scene_patterns(SEX_SCENE_PATTERN_AIRTIGHT)
	if(length(airtight_matches) != 1)
		return Fail("The four-participant arrangement should expose one maximal pattern (got [length(airtight_matches)]).")
	var/datum/sex_scene_pattern_match/airtight_match = airtight_matches[1]
	if(length(airtight_match.actions) != 3 || length(airtight_match.participants) != 4)
		return Fail("The airtight match did not retain all three actions and four participants.")

	// A late partner using an already-occupied hole must not replace the
	// established match actors or duplicate its modifiers.
	late_session.set_target(focus)
	var/datum/sex_scene_action/late_action = late_session.start_scene_action(SEX_ACTION(/datum/sex_action/npc/npc_vaginal_sex))
	if(!late_action)
		return Fail("A late participant could not register an action on the occupied hole.")
	airtight_matches = focus.get_active_sex_scene_patterns(SEX_SCENE_PATTERN_AIRTIGHT)
	if(length(airtight_matches) != 1)
		return Fail("An extra compatible action should not duplicate an established pattern (got [length(airtight_matches)]).")
	if(airtight_matches[1] != airtight_match)
		return Fail("A late participant should not replace the established pattern actors.")

	var/datum/sex_scene_effect/focus_effect = new(vaginal_action, focus, vaginal_partner, FALSE)
	focus_effect.arousal_amt = 10
	focus_effect.orgasm_amt = 10
	focus.sex_scene.modify_action_effect(focus_effect)
	var/expected_focus_amt = 10 * airtight_match.pattern.focus_pleasure_multiplier
	if(abs(focus_effect.arousal_amt - expected_focus_amt) > 0.01 || abs(focus_effect.orgasm_amt - expected_focus_amt) > 0.01)
		return Fail("Only the maximal airtight modifier should apply to its focus (arousal=[focus_effect.arousal_amt], expected=[expected_focus_amt]).")
	qdel(focus_effect)

	// Removing the oral action drops all three participants to double penetration.
	oral_session.stop_scene_action()
	if(focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_AIRTIGHT))
		return Fail("Removing oral should end the airtight pattern.")
	if(!focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_DOUBLE_PENETRATION))
		return Fail("The remaining vaginal and anal actions should fall back to double penetration.")
	var/list/dp_matches = focus.get_active_sex_scene_patterns(SEX_SCENE_PATTERN_DOUBLE_PENETRATION)
	if(length(dp_matches) != 1)
		return Fail("The fallback double penetration should be canonical around the focus (got [length(dp_matches)]).")
	var/datum/sex_scene_pattern_match/dp_match = dp_matches[1]
	if(!(vaginal_action in dp_match.actions) || !(anal_action in dp_match.actions))
		return Fail("The fallback double penetration did not preserve the established actors.")
	if(late_action in dp_match.actions)
		return Fail("The late partner replaced the established double-penetration actors.")

	// Removing the original vaginal action falls back to the late partner's
	// vaginal action plus the remaining anal action.
	vaginal_session.stop_scene_action()
	dp_matches = focus.get_active_sex_scene_patterns(SEX_SCENE_PATTERN_DOUBLE_PENETRATION)
	if(length(dp_matches) != 1)
		return Fail("Removing one penetration should leave one double-penetration match (got [length(dp_matches)]).")
	if(!(late_action in dp_matches[1].actions) || !(anal_action in dp_matches[1].actions))
		return Fail("The late partner did not take over the removed vaginal role.")

	// End the remaining actions and verify full cleanup.
	anal_session.stop_scene_action()
	if(focus.has_active_sex_scene_pattern(SEX_SCENE_PATTERN_DOUBLE_PENETRATION))
		return Fail("Removing the anal action should end double penetration.")
	late_session.stop_scene_action()
	if(focus.sex_scene)
		return Fail("The scene was not cleaned up after the last action ended.")
	if(oral_session.scene || vaginal_session.scene || anal_session.scene || late_session.scene)
		return Fail("A controller retained its scene after the scene ended.")

/datum/unit_test/ntf_scene_participant_removal_preserves_survivors
	focus = FALSE

/datum/unit_test/ntf_scene_participant_removal_preserves_survivors/Run()
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/departing = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/third = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/sex_controller/first_controller = first.sexcon
	var/datum/sex_controller/third_controller = third.sexcon
	if(!first_controller || !third_controller)
		return Fail("Allocated humans did not receive sex controllers.")

	first_controller.set_target(departing)
	third_controller.set_target(departing)
	var/datum/sex_scene_action/first_action = first_controller.start_scene_action(SEX_ACTION(/datum/sex_action/blowjob))
	if(!first_action || !first.sex_scene)
		return Fail("Could not form the initial scene.")
	if(!third_controller.ensure_scene_membership())
		return Fail("The third participant could not join the departing participant's scene.")
	var/datum/sex_scene/shared_scene = departing.sex_scene
	if(!shared_scene)
		return Fail("The departing participant did not share the scene.")

	if(!shared_scene.remove_participant(departing))
		return Fail("The scene refused to remove a departing participant.")
	if(departing.sex_scene)
		return Fail("The departing participant kept its scene binding.")
	if(first_controller.scene_action)
		return Fail("Removing a participant did not unregister its runtime action.")
	if(QDELETED(first_controller) || QDELETED(third_controller))
		return Fail("Surviving NTF controllers were qdelled by participant removal.")
	if(first_controller.target != first || third_controller.target != third)
		return Fail("Controllers whose target left did not fall back to their own actor.")
	if(first.sex_scene == third.sex_scene)
		return Fail("Disconnected survivors should split into independent scenes.")
	if(!first.sex_scene || !third.sex_scene)
		return Fail("A survivor lost its split scene.")
	if(length(first.sex_scene.participants) != 1 || length(third.sex_scene.participants) != 1)
		return Fail("Split scenes did not retain exactly their surviving participant.")

	// Explicit cleanup removes the empty split scenes without qdelling controllers.
	var/datum/sex_scene/first_scene = first.sex_scene
	var/datum/sex_scene/third_scene = third.sex_scene
	first_controller.leave_sex_scene(FALSE)
	third_controller.leave_sex_scene(FALSE)
	if(first.sex_scene || third.sex_scene)
		return Fail("Explicit cleanup left a scene binding on a survivor.")
	if(!QDELETED(first_scene) || !QDELETED(third_scene))
		return Fail("Empty split scenes were not cleaned up.")
	if(QDELETED(first_controller) || QDELETED(third_controller))
		return Fail("Explicit cleanup qdelled a persistent NTF controller.")
