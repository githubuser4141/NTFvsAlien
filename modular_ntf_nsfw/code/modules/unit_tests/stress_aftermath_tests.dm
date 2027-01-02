// Focused checks for the adapted stress, Public Risk and aftermath systems.
// Kept deterministic: no real time passing is required; timers/decay are moved
// by hand and all paths are exercised through the module's public helpers.

/datum/unit_test/ntf_stress_events
	focus = FALSE

/datum/unit_test/ntf_stress_events/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	actor.stat = CONSCIOUS
	actor.nsfw_clear_stress()
	if(actor.nsfw_get_stress_amount() != 0)
		return Fail("Fresh mob did not start at zero stress.")
	if(actor.nsfw_get_stress_tier() != NSFW_STRESS_TIER_GOOD)
		return Fail("Zero stress did not map to the good tier.")
	if(actor.has_status_effect(/datum/status_effect/nsfw_stress/good))
		return Fail("Zero stress carried a good-tier alert.")

	if(!actor.nsfw_add_stress(/datum/nsfw_stress_event/cummid))
		return Fail("Could not add a climax quality stress event.")
	if(actor.nsfw_get_stress_amount() != -2)
		return Fail("Cummid did not reduce stress by 2 (got [actor.nsfw_get_stress_amount()]).")
	if(actor.nsfw_get_stress_tier() != NSFW_STRESS_TIER_GOOD)
		return Fail("Mild good stress did not map to the good tier.")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_stress/good))
		return Fail("Good stress did not apply its tier status.")
	if(!actor.nsfw_has_stress_type(/datum/nsfw_stress_event/cummid))
		return Fail("Active event was not trackable by type.")

	// Public Risk's event is timed; expiring it removes its stress contribution.
	if(!actor.nsfw_add_stress(/datum/nsfw_stress_event/public_thrill))
		return Fail("Could not add public thrill.")
	if(actor.nsfw_get_stress_amount() != -4 || actor.nsfw_get_stress_tier() != NSFW_STRESS_TIER_VGOOD)
		return Fail("Public thrill did not move stress into the very-good tier.")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_stress/vgood))
		return Fail("Very-good stress did not apply its tier status.")
	var/datum/nsfw_stress_event/public_event = actor.nsfw_has_stress_type(/datum/nsfw_stress_event/public_thrill)
	public_event.timer = world.time - 1
	actor.nsfw_update_stress(FALSE)
	if(actor.nsfw_has_stress_type(/datum/nsfw_stress_event/public_thrill))
		return Fail("Expired timed event was not removed.")
	if(actor.nsfw_get_stress_amount() != -2)
		return Fail("Expiring public thrill did not remove its stress (got [actor.nsfw_get_stress_amount()]).")
	if(actor.has_status_effect(/datum/status_effect/nsfw_stress/vgood) || !actor.has_status_effect(/datum/status_effect/nsfw_stress/good))
		return Fail("Tier statuses did not update after a timed event expired.")

	// Adding worn_out (+2) brings stress to zero and must clear the good alert.
	if(!actor.nsfw_add_stress(/datum/nsfw_stress_event/worn_out))
		return Fail("Could not add worn_out.")
	if(actor.nsfw_get_stress_amount() != 0)
		return Fail("worn_out did not offset the good events (got [actor.nsfw_get_stress_amount()]).")
	for(var/effect_type in list(/datum/status_effect/nsfw_stress/good, /datum/status_effect/nsfw_stress/bad, /datum/status_effect/nsfw_stress/vgood, /datum/status_effect/nsfw_stress/vbad))
		if(actor.has_status_effect(effect_type))
			return Fail("Neutral stress left a tier status: [effect_type].")

	// A max-stacks-1 event does not stack, but refreshes its timer.
	if(!actor.nsfw_add_stress(/datum/nsfw_stress_event/loinache))
		return Fail("Could not add loinache.")
	var/datum/nsfw_stress_event/ache = actor.nsfw_has_stress_type(/datum/nsfw_stress_event/loinache)
	if(!ache)
		return Fail("loinache was not recorded.")
	var/first_timer = ache.timer
	actor.nsfw_add_stress(/datum/nsfw_stress_event/loinache)
	if(ache.stacks != 1)
		return Fail("Single-stack event stacked to [ache.stacks].")
	if(ache.timer < first_timer)
		return Fail("Re-applying a timed event did not refresh its timer.")
	if(actor.nsfw_get_stress_amount() != 2)
		return Fail("Re-applying a max-1 event changed stress (got [actor.nsfw_get_stress_amount()]).")
	var/count = 0
	for(var/datum/nsfw_stress_event/event as anything in actor.nsfw_stressors)
		if(istype(event, /datum/nsfw_stress_event/loinache))
			count++
	if(count != 1)
		return Fail("Re-applying an event created duplicates ([count]).")

	// 2 + 1 = 3 enters the Bad tier.
	actor.nsfw_add_stress(/datum/nsfw_stress_event/edging_overstimulation)
	if(actor.nsfw_get_stress_amount() != 3 || actor.nsfw_get_stress_tier() != NSFW_STRESS_TIER_BAD)
		return Fail("Stress 3 did not enter the Bad tier.")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_stress/bad))
		return Fail("Bad tier did not apply its status.")

	actor.nsfw_clear_stress()
	if(actor.nsfw_get_stress_amount() != 0 || length(actor.nsfw_stressors))
		return Fail("Clearing stress did not reset the value/events.")
	if(actor.has_status_effect(/datum/status_effect/nsfw_stress/bad))
		return Fail("Clearing stress did not clear the Bad status.")

	// Pain-driven loin ache API.
	if(actor.nsfw_maybe_handle_loinache(10))
		return Fail("Minor pain triggered a loin ache.")
	if(!actor.nsfw_maybe_handle_loinache(30))
		return Fail("High pain did not trigger a loin ache.")
	if(!actor.nsfw_has_stress_type(/datum/nsfw_stress_event/loinache))
		return Fail("High pain did not add the loinache event.")
	actor.nsfw_clear_stress()

/datum/unit_test/ntf_aftermath_ladder
	focus = FALSE

/datum/unit_test/ntf_aftermath_ladder/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/partner = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	partner.stat = CONSCIOUS
	partner.a_intent = INTENT_HELP
	actor.nsfw_clear_stress()
	actor.sexcon.force = SEX_FORCE_MID
	actor.sexcon.speed = SEX_SPEED_MID
	actor.sexcon.set_target(partner)

	// An ordinary partnered climax: weariness builds, afterglow appears, no Undoing.
	if(!actor.sexcon.handle_climax_aftermath())
		return Fail("Ordinary climax aftermath hook did not run.")
	var/datum/nsfw_aftermath/after = actor.sexcon.aftermath
	if(!after)
		return Fail("Aftermath state was not created.")
	if(!after.weariness)
		return Fail("Weariness track was not created.")
	if(after.weariness.strain != NSFW_WEARINESS_PER_CLIMAX)
		return Fail("First climax weariness was [after.weariness.strain], expected [NSFW_WEARINESS_PER_CLIMAX].")
	if(after.weariness.tier != 0)
		return Fail("First climax unexpectedly climbed the weariness ladder.")
	if(after.last_climax_harsh)
		return Fail("Ordinary partnered climax was marked harsh.")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_afterglow))
		return Fail("Ordinary climax did not apply afterglow.")
	if(!actor.nsfw_has_stress_type(/datum/nsfw_stress_event/afterglow))
		return Fail("Afterglow did not add its stress event.")
	if(!actor.nsfw_has_stress_type(/datum/nsfw_stress_event/cummid) && !actor.nsfw_has_stress_type(/datum/nsfw_stress_event/cumlove))
		return Fail("Partnered climax did not apply a partner-quality stress event.")
	if(after.undoing)
		return Fail("Ordinary climax created an undoing track.")

	// Harsh: extreme force with the actor setting the pace on a self action.
	actor.sexcon.current_action = /datum/sex_action/masturbate_penis
	actor.sexcon.set_target(actor)
	actor.sexcon.force = SEX_FORCE_EXTREME
	actor.sexcon.speed = SEX_SPEED_MID
	if(!actor.sexcon.handle_climax_aftermath())
		return Fail("Harsh climax aftermath hook did not run.")
	if(!after.last_climax_harsh)
		return Fail("Extreme-force climax was not marked harsh.")
	if(!after.undoing)
		return Fail("Harsh climax did not create an undoing track.")
	// The preceding tender climax was moments ago, so the quick-repeat bonus applies.
	var/expected_first_harsh = NSFW_UNDOING_PER_CLIMAX + NSFW_UNDOING_QUICK_GAIN
	if(after.undoing.strain != expected_first_harsh)
		return Fail("First harsh climax undoing was [after.undoing.strain], expected [expected_first_harsh].")
	if(after.undoing.tier != NSFW_UNDOING_TIER_REELING)
		return Fail("First harsh climax did not enter the Reeling tier.")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_aftermath/reeling))
		return Fail("Reeling status was not applied.")
	if(actor.has_status_effect(/datum/status_effect/nsfw_afterglow))
		return Fail("Harsh climax left afterglow active.")
	if(actor.has_status_effect(/datum/status_effect/nsfw_undoing_mark))
		return Fail("First harsh climax left an undoing mark immediately.")

	// A second harsh climax within the quick window climbs to Cum Brained and marks.
	var/undoing_before = after.undoing.strain
	actor.sexcon.handle_climax_aftermath()
	if(after.undoing.strain <= undoing_before)
		return Fail("Second harsh climax did not add undoing strain.")
	if(after.undoing.tier != NSFW_UNDOING_TIER_CUM_BRAINED)
		return Fail("Second harsh climax did not reach Cum Brained (tier [after.undoing.tier], strain [after.undoing.strain]).")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_aftermath/cumbrained))
		return Fail("Cum Brained status was not applied.")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_undoing_mark/weak_kneed))
		return Fail("Second force-driven harsh climax did not apply the weak-kneed mark.")
	var/aftermath_mult = actor.sexcon.get_aftermath_multiplier(FALSE)
	if(aftermath_mult <= 1)
		return Fail("Undoing status/mark did not raise the aftermath pleasure multiplier (got [aftermath_mult]).")

	// Aftercare eases the undoing ladder.
	var/undoing_before_aftercare = after.undoing.strain
	if(!actor.receive_aftercare(partner))
		return Fail("Aftercare did not apply.")
	if(after.undoing.strain >= undoing_before_aftercare)
		return Fail("Aftercare did not ease undoing strain.")
	if(actor.receive_aftercare(partner))
		return Fail("Aftercare ignored its cooldown.")

	// Decay can be advanced by hand; settling reduces strain.
	var/weariness_before_decay = after.weariness.strain
	after.weariness.last_decay = world.time - 1 MINUTES
	after.weariness.settle()
	if(after.weariness.strain >= weariness_before_decay)
		return Fail("Settling did not decay weariness.")

	// Clearing state removes the statuses and the ladders.
	after.clear_aftermath_state()
	if(after.weariness || after.undoing)
		return Fail("Clear aftermath did not remove its ladders.")
	for(var/effect_type in list(
		/datum/status_effect/nsfw_aftermath/tender,
		/datum/status_effect/nsfw_aftermath/loinspent,
		/datum/status_effect/nsfw_aftermath/worn_out,
		/datum/status_effect/nsfw_aftermath/reeling,
		/datum/status_effect/nsfw_aftermath/cumbrained,
		/datum/status_effect/nsfw_aftermath/cumbrained/orgasmbroken,
		/datum/status_effect/nsfw_afterglow,
		/datum/status_effect/nsfw_undoing_mark,
		/datum/status_effect/nsfw_edging_overstimulation,
	))
		if(actor.has_status_effect(effect_type))
			return Fail("Clear aftermath left status [effect_type] active.")
	actor.nsfw_clear_stress()

	// Come Undone pref turns an otherwise ordinary partnered climax harsh.
	var/mob/living/carbon/human/pref_actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/pref_partner = allocate(/mob/living/carbon/human, get_step(test_turf, WEST))
	pref_actor.stat = CONSCIOUS
	pref_partner.stat = CONSCIOUS
	var/datum/preferences/prefs = new
	if(!prefs.set_erp_pref(/datum/erp_preference/boolean/come_undone, TRUE))
		return Fail("Could not enable come_undone on test preferences.")
	pref_actor.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(!pref_actor.get_cached_come_undone())
		return Fail("Cached come_undone pref did not read back true.")
	pref_actor.sexcon.set_target(pref_partner)
	pref_actor.sexcon.force = SEX_FORCE_MID
	pref_actor.sexcon.speed = SEX_SPEED_MID
	pref_actor.sexcon.handle_climax_aftermath()
	var/datum/nsfw_aftermath/pref_after = pref_actor.sexcon.aftermath
	if(!pref_after || !pref_after.undoing)
		return Fail("Come Undone did not create an undoing ladder on a tender climax.")
	if(pref_after.undoing.strain != NSFW_UNDOING_PER_CLIMAX)
		return Fail("Come Undone undoing strain was [pref_after.undoing.strain], expected [NSFW_UNDOING_PER_CLIMAX].")
	if(!pref_actor.has_status_effect(/datum/status_effect/nsfw_aftermath/reeling))
		return Fail("Come Undone did not apply the Reeling status.")
	if(pref_actor.has_status_effect(/datum/status_effect/nsfw_afterglow))
		return Fail("Come Undone climax still received afterglow.")

/datum/unit_test/ntf_public_risk_and_pattern_stress
	focus = FALSE

/datum/unit_test/ntf_public_risk_and_pattern_stress/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/viewer = allocate(/mob/living/carbon/human, get_step(test_turf, WEST))
	target.stat = CONSCIOUS
	viewer.stat = CONSCIOUS
	target.nsfw_clear_stress()
	target.sexcon.current_action = /datum/sex_action/masturbate_penis

	var/datum/preferences/prefs = new
	if(!prefs.set_kink_preference(KINK_PUBLIC_RISK, TRUE, 4, null))
		return Fail("Could not enable Public Risk on test preferences.")
	target.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(!target.has_kink(KINK_PUBLIC_RISK))
		return Fail("Cached Public Risk kink did not read back enabled.")

	// Seeded by a nearby nonparticipant.
	if(!nsfw_process_public_risk_kink(target))
		return Fail("Public Risk did not trigger with a viewer present.")
	if(!target.nsfw_has_stress_type(/datum/nsfw_stress_event/public_thrill))
		return Fail("Public Risk did not add public_thrill.")
	if(target.nsfw_get_stress_amount() != -2)
		return Fail("Public Risk stress was [target.nsfw_get_stress_amount()], expected -2.")
	if(target.sexcon.arousal <= 0)
		return Fail("Public Risk did not nudge arousal.")

	// The controller tick actually drives enabled KINK_PROCESS kinks.
	target.nsfw_clear_stress()
	target.sexcon.last_kink_stress_time = 0
	target.sexcon.process_kink_stress_hooks()
	if(!target.nsfw_has_stress_type(/datum/nsfw_stress_event/public_thrill))
		return Fail("process_kink_stress_hooks() did not run Public Risk.")

	// Disabled Public Risk stays silent even in public.
	var/mob/living/carbon/human/private_target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	private_target.stat = CONSCIOUS
	private_target.nsfw_clear_stress()
	private_target.sexcon.current_action = /datum/sex_action/masturbate_penis
	var/datum/preferences/off_prefs = new
	off_prefs.set_kink_preference(KINK_PUBLIC_RISK, FALSE, 4, null)
	private_target.set_cached_erp_preferences(off_prefs.ensure_erp_preferences(), off_prefs.erp_preferences_revision)
	if(nsfw_process_public_risk_kink(private_target))
		return Fail("Disabled Public Risk still triggered.")
	if(private_target.nsfw_has_stress_type(/datum/nsfw_stress_event/public_thrill))
		return Fail("Disabled Public Risk added public_thrill.")

	// Scene pattern climax stress: focus vs other participant.
	var/mob/living/carbon/human/focus = allocate(/mob/living/carbon/human, get_step(test_turf, NORTH))
	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human, get_step(test_turf, SOUTH))
	focus.stat = CONSCIOUS
	other.stat = CONSCIOUS
	focus.nsfw_clear_stress()
	other.nsfw_clear_stress()
	var/datum/sex_scene_pattern/airtight = new /datum/sex_scene_pattern/airtight()
	var/datum/sex_scene_pattern_match/match = new /datum/sex_scene_pattern_match(airtight, focus, list())
	match.participants += other
	airtight.apply_climax_stress(match, focus)
	if(!focus.nsfw_has_stress_type(/datum/nsfw_stress_event/sex_scene_airtight/focus))
		return Fail("Airtight focus did not receive the focus stress event.")
	airtight.apply_climax_stress(match, other)
	if(!other.nsfw_has_stress_type(/datum/nsfw_stress_event/sex_scene_airtight/participant))
		return Fail("Airtight participant did not receive the participant stress event.")
	if(airtight.apply_climax_stress(match, viewer) || viewer.nsfw_has_stress_type(/datum/nsfw_stress_event/sex_scene_airtight/participant))
		return Fail("A nonparticipant received a pattern stress event.")
	qdel(match)
	qdel(airtight)
