#if defined(UNIT_TESTS)
// Unit tests for the Stage 2 NSFW body/organ adapter.
//
// Compiled only under UNIT_TESTS through the bridge include list. Like
// rivermist_port_tests.dm these use manual Fail() checks because the bridge
// include list is processed after _unit_tests.dm undefines TEST_ASSERT macros.
// Set focus = TRUE on one datum temporarily when debugging.

// ---------------------------------------------------------------------------
// Presence, size and alias mirroring against NTF human vars
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_body_mirror
	focus = FALSE

/datum/unit_test/ntf_nsfw_body_mirror/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	human.gender = MALE
	human.cock = "human"
	human.cock_size = 3
	human.cock_state = COCK_STATE_FLACCID
	human.cock_storage = null
	human.testicles = "pair"
	human.testicles_size = 2
	human.boobs = "pair"
	human.boobs_size = 3
	human.ass = "pair"
	human.ass_size = 2
	human.belly = null
	human.belly_size = 0
	human.vagina = null

	var/datum/nsfw_body/body = human.get_nsfw_body()
	if(!body)
		return Fail("get_nsfw_body() returned null for a human.")
	if(human.nsfw_body != body)
		return Fail("get_nsfw_body() did not cache the adapter on the human.")
	if(human.get_nsfw_body() != body)
		return Fail("get_nsfw_body() created a second adapter for the same human.")
	if(length(body.get_nsfw_slot_list()) != 9)
		return Fail("Expected 9 NSFW organ slots, got [length(body.get_nsfw_slot_list())].")

	var/list/expected_present = list(
		NSFW_SLOT_PENIS = TRUE,
		NSFW_SLOT_TESTICLES = TRUE,
		NSFW_SLOT_VAGINA = FALSE,
		NSFW_SLOT_WOMB = FALSE,
		NSFW_SLOT_ANUS = TRUE,
		NSFW_SLOT_BUTT = TRUE,
		NSFW_SLOT_BREASTS = TRUE,
		NSFW_SLOT_NIPPLES = TRUE,
		NSFW_SLOT_BELLY = FALSE,
	)
	for(var/slot in expected_present)
		var/datum/nsfw_organ/organ = body.get_nsfw_organ(slot)
		if(!organ)
			return Fail("Missing organ datum for [slot].")
		if(organ.present != expected_present[slot])
			return Fail("Presence mismatch for [slot]: got [organ.present], expected [expected_present[slot]].")
		if(body.has_nsfw_slot(slot) != expected_present[slot])
			return Fail("has_nsfw_slot([slot]) did not mirror presence.")

	var/datum/nsfw_organ/penis = body.get_nsfw_organ(NSFW_SLOT_PENIS)
	var/datum/nsfw_organ/testicles = body.get_nsfw_organ(NSFW_SLOT_TESTICLES)
	var/datum/nsfw_organ/breasts = body.get_nsfw_organ(NSFW_SLOT_BREASTS)
	var/datum/nsfw_organ/butt = body.get_nsfw_organ(NSFW_SLOT_BUTT)

	// Presence must agree with the NTF sexcon helpers for shared slots.
	if(penis.present != human.sexcon_has_penis(FALSE))
		return Fail("Penis presence did not mirror sexcon_has_penis().")
	if(testicles.present != human.sexcon_has_testicles(FALSE))
		return Fail("Testicles presence did not mirror sexcon_has_testicles().")
	if(breasts.present != human.sexcon_has_breasts(FALSE))
		return Fail("Breasts presence did not mirror sexcon_has_breasts().")
	if(butt.present != human.sexcon_has_ass(FALSE))
		return Fail("Butt presence did not mirror sexcon_has_ass().")
	if(body.get_nsfw_organ(NSFW_SLOT_ANUS).present != human.sexcon_has_ass(FALSE))
		return Fail("Anus presence did not follow the NTF butt check.")

	// Sizes mirror the NTF size vars; non-sizeable slots use the default size.
	if(penis.size != 3 || testicles.size != 2 || breasts.size != 3 || butt.size != 2)
		return Fail("Mirrored sizes were wrong (penis [penis.size], testicles [testicles.size], breasts [breasts.size], butt [butt.size]).")
	if(body.get_nsfw_organ(NSFW_SLOT_VAGINA).size != NSFW_DEFAULT_ORGAN_SIZE)
		return Fail("Non-sizeable vagina did not report the default organ size.")
	if(body.get_nsfw_organ(NSFW_SLOT_ANUS).size != NSFW_DEFAULT_ORGAN_SIZE)
		return Fail("Non-sizeable anus did not report the default organ size.")

	// Aliases and unknown tokens.
	if(body.get_nsfw_organ("cock") != penis)
		return Fail("Alias 'cock' did not resolve to the penis organ.")
	if(body.get_nsfw_organ(NSFW_SLOT_NIPPLE_LEFT) != body.get_nsfw_organ(NSFW_SLOT_NIPPLES))
		return Fail("Left nipple alias did not resolve to the paired nipples organ.")
	if(body.get_nsfw_organ(NSFW_SLOT_NIPPLE_RIGHT) != body.get_nsfw_organ(NSFW_SLOT_NIPPLES))
		return Fail("Right nipple alias did not resolve to the paired nipples organ.")
	if(body.get_nsfw_organ("not_a_slot"))
		return Fail("An unknown slot token returned an organ.")
	if(body.has_nsfw_slot("not_a_slot"))
		return Fail("An unknown slot token reported presence.")

	// Switch to a female body with a selected vagina and no breasts/penis.
	human.gender = FEMALE
	human.cock = null
	human.testicles = null
	human.vagina = "human"
	human.boobs = null
	human.ass = "pair"
	human.ass_size = 2
	human.belly = null
	human.belly_size = 0

	if(body.has_nsfw_slot(NSFW_SLOT_PENIS))
		return Fail("Penis stayed present after switching to a female body with no cock.")
	if(body.has_nsfw_slot(NSFW_SLOT_TESTICLES))
		return Fail("Testicles stayed present after clearing the var.")
	if(!body.has_nsfw_slot(NSFW_SLOT_VAGINA))
		return Fail("Vagina was not present after selecting it.")
	if(!body.has_nsfw_slot(NSFW_SLOT_WOMB))
		return Fail("Womb was not paired with the present vagina.")
	if(body.has_nsfw_slot(NSFW_SLOT_BREASTS) || body.has_nsfw_slot(NSFW_SLOT_NIPPLES))
		return Fail("Breasts/nipples stayed present after clearing boobs.")

	// Presence+exposure vs clothing-level exposure for an absent organ.
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA) != TRUE)
		return Fail("An unclothed selected vagina was not exposed.")
	if(body.get_nsfw_exposure(NSFW_SLOT_PENIS) != FALSE)
		return Fail("An absent penis reported presence+exposure.")
	if(body.is_slot_exposed(NSFW_SLOT_PENIS) != TRUE)
		return Fail("Clothing-level exposure for an absent penis did not mirror sexcon_part_exposed().")

	// Belly presence follows the NTF belly style/bump vars.
	human.belly = "pair"
	human.belly_size = 2
	var/datum/nsfw_organ/belly = body.get_nsfw_organ(NSFW_SLOT_BELLY)
	if(!belly.present || belly.size != 2)
		return Fail("Belly did not mirror belly = pair, belly_size = 2 (present [belly.present], size [belly.size]).")
	if(belly.capacity != 0)
		return Fail("Belly unexpectedly reported a fluid capacity.")
	human.belly = null
	human.belly_size = 0
	if(body.has_nsfw_slot(NSFW_SLOT_BELLY))
		return Fail("Belly stayed present after clearing the var.")

	// Removing the vagina removes the paired womb; male gender fallback still
	// provides a penis per NTF's sexcon_has_penis().
	human.gender = MALE
	human.vagina = null
	if(body.has_nsfw_slot(NSFW_SLOT_VAGINA) || body.has_nsfw_slot(NSFW_SLOT_WOMB))
		return Fail("Vagina/womb stayed present after removing the vagina.")
	if(!body.has_nsfw_slot(NSFW_SLOT_PENIS))
		return Fail("Penis presence did not honor NTF's male gender fallback.")

	// With no selected butt and a zero butt size, butt and anus disappear.
	human.ass = null
	human.ass_size = 0
	if(body.has_nsfw_slot(NSFW_SLOT_BUTT) || body.has_nsfw_slot(NSFW_SLOT_ANUS))
		return Fail("Butt/anus stayed present with ass = null and ass_size = 0.")

// ---------------------------------------------------------------------------
// Size/state write-back and visual refresh discipline
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_body_size_state
	focus = FALSE

/datum/unit_test/ntf_nsfw_body_size_state/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	human.gender = MALE
	human.cock = "knotted"
	human.cock_size = 3
	human.cock_state = COCK_STATE_FLACCID
	human.cock_storage = COCK_STORAGE_SHEATH
	human.testicles = "pair"
	human.testicles_size = 2
	human.boobs = "pair"
	human.boobs_size = 3
	human.ass = "pair"
	human.ass_size = 2
	human.belly = null
	human.belly_size = 0
	human.vagina = null

	var/datum/nsfw_body/body = human.get_nsfw_body()
	var/datum/nsfw_organ/penis = body.get_nsfw_organ(NSFW_SLOT_PENIS)
	var/datum/nsfw_organ/testicles = body.get_nsfw_organ(NSFW_SLOT_TESTICLES)
	var/datum/nsfw_organ/breasts = body.get_nsfw_organ(NSFW_SLOT_BREASTS)

	if(penis.size != 3)
		return Fail("Initial penis size did not mirror cock_size (got [penis.size]).")
	if(penis.state != COCK_STATE_FLACCID)
		return Fail("Initial penis state did not mirror cock_state (got [penis.state]).")
	if(penis.penis_style != "knotted")
		return Fail("Penis style did not mirror cock (got [penis.penis_style]).")
	if(penis.penis_type != NSFW_PENIS_TYPE_KNOTTED)
		return Fail("Knotted cock style did not map to NSFW_PENIS_TYPE_KNOTTED (got [penis.penis_type]).")
	if(penis.storage != COCK_STORAGE_SHEATH || penis.sheath_type != NSFW_SHEATH_NORMAL)
		return Fail("Sheath storage/type did not mirror cock_storage.")
	if(penis.erect_state != NSFW_ERECT_NONE)
		return Fail("Flaccid penis did not report NSFW_ERECT_NONE.")
	if(!penis.functional)
		return Fail("Present penis was not functional.")
	if(!body.get_nsfw_exposure(NSFW_SLOT_PENIS))
		return Fail("A flaccid, sheath-stored but not stored-state penis should be exposed when bare.")

	// Body creation establishes a baseline without calling update_genitals().
	if(body.visual_update_count != 0)
		return Fail("Body creation unexpectedly rendered genitals ([body.visual_update_count] calls).")

	// Fluid/wetness plumbing must never trigger visual refreshes.
	var/count = body.visual_update_count
	body.clear_nsfw_fluids(NSFW_SLOT_TESTICLES)
	if(body.add_nsfw_fluid(NSFW_SLOT_TESTICLES, /datum/reagent/consumable/nutriment/cum, 5) != 5)
		return Fail("Test setup: could not add testicle fluid.")
	if(body.set_nsfw_wetness(NSFW_SLOT_VAGINA, 3) != null)
		return Fail("Setting wetness on the absent vagina should have returned null.")
	if(body.visual_update_count != count)
		return Fail("Fluid/wetness operations triggered update_genitals().")

	// Size write-back + one visual refresh only when the mirrored value changes.
	count = body.visual_update_count
	if(body.set_nsfw_size(NSFW_SLOT_PENIS, 5) != 5)
		return Fail("set_nsfw_size(penis, 5) did not return the new size.")
	if(human.cock_size != 5 || penis.size != 5)
		return Fail("Penis size was not mirrored back to human.cock_size.")
	if(body.visual_update_count != count + 1)
		return Fail("A visual size change did not trigger exactly one update_genitals() (got [body.visual_update_count - count]).")
	if(body.set_nsfw_size(NSFW_SLOT_PENIS, 5) != 5)
		return Fail("Re-setting the same size failed.")
	if(body.visual_update_count != count + 1)
		return Fail("Setting the same size triggered an unnecessary update_genitals().")
	if(body.set_nsfw_size(NSFW_SLOT_PENIS, 99) != NSFW_PENIS_SIZE_MAX)
		return Fail("Penis size did not clamp to [NSFW_PENIS_SIZE_MAX].")
	if(human.cock_size != NSFW_PENIS_SIZE_MAX)
		return Fail("Clamped penis size was not written to human.cock_size.")
	if(body.set_nsfw_size(NSFW_SLOT_PENIS, -4) != NSFW_PENIS_SIZE_MIN)
		return Fail("Penis size did not clamp to [NSFW_PENIS_SIZE_MIN].")
	if(human.cock_size != NSFW_PENIS_SIZE_MIN)
		return Fail("Clamped minimum penis size was not written to human.cock_size.")

	// Sizes drive reference capacities for filling organs.
	body.set_nsfw_size(NSFW_SLOT_TESTICLES, 4)
	if(testicles.size != 4 || testicles.capacity != 50)
		return Fail("Testicles size/capacity did not follow the reference formula (size [testicles.size], capacity [testicles.capacity]).")
	body.set_nsfw_size(NSFW_SLOT_BREASTS, 5)
	if(breasts.size != 5 || breasts.capacity != 90)
		return Fail("Breasts size/capacity did not follow the reference formula (size [breasts.size], capacity [breasts.capacity]).")

	// Non-sizeable slots ignore size changes without touching human vars.
	count = body.visual_update_count
	if(body.set_nsfw_size(NSFW_SLOT_VAGINA, 4) != NSFW_DEFAULT_ORGAN_SIZE)
		return Fail("Non-sizeable vagina did not keep the default organ size.")
	if(body.visual_update_count != count)
		return Fail("Non-sizeable slot size change triggered update_genitals().")

	// State write-back.
	count = body.visual_update_count
	if(!body.set_nsfw_state(NSFW_SLOT_PENIS, COCK_STATE_ERECT))
		return Fail("set_nsfw_state(erect) was refused.")
	if(human.cock_state != COCK_STATE_ERECT || penis.state != COCK_STATE_ERECT)
		return Fail("Erect state was not mirrored to human.cock_state / the organ.")
	if(penis.erect_state != NSFW_ERECT_HARD)
		return Fail("Erect state did not map to NSFW_ERECT_HARD.")
	if(body.visual_update_count != count + 1)
		return Fail("Setting a new penis state did not trigger exactly one update_genitals().")
	if(!body.set_nsfw_state(NSFW_SLOT_PENIS, COCK_STATE_ERECT))
		return Fail("Re-setting the same state failed.")
	if(body.visual_update_count != count + 1)
		return Fail("Setting the same state triggered an unnecessary update_genitals().")
	if(body.set_nsfw_state(NSFW_SLOT_PENIS, "not_a_state"))
		return Fail("An invalid cock state was accepted.")
	if(body.set_nsfw_state(NSFW_SLOT_VAGINA, COCK_STATE_ERECT))
		return Fail("A non-penis slot accepted a cock state.")

	// Storage write-back.
	count = body.visual_update_count
	if(!body.set_nsfw_storage(NSFW_SLOT_PENIS, COCK_STORAGE_SLIT))
		return Fail("set_nsfw_storage(slit) was refused on a storage-capable style.")
	if(human.cock_storage != COCK_STORAGE_SLIT || penis.storage != COCK_STORAGE_SLIT)
		return Fail("Storage was not mirrored to human.cock_storage / the organ.")
	if(penis.sheath_type != NSFW_SHEATH_SLIT)
		return Fail("Slit storage did not map to NSFW_SHEATH_SLIT.")
	if(body.visual_update_count != count + 1)
		return Fail("Changing storage did not trigger exactly one update_genitals().")

	// A stored cock is hidden from NTF exposure even while bare.
	count = body.visual_update_count
	if(!body.set_nsfw_state(NSFW_SLOT_PENIS, COCK_STATE_STORED))
		return Fail("set_nsfw_state(stored) was refused with slit storage.")
	if(human.cock_state != COCK_STATE_STORED || penis.state != COCK_STATE_STORED)
		return Fail("Stored state was not mirrored.")
	if(penis.erect_state != NSFW_ERECT_NONE)
		return Fail("Stored penis did not report NSFW_ERECT_NONE.")
	if(body.get_nsfw_exposure(NSFW_SLOT_PENIS))
		return Fail("A stored cock should not be exposed.")
	if(!penis.present)
		return Fail("A stored cock lost presence.")
	var/access = body.get_slot_access(NSFW_SLOT_PENIS)
	if(!(access & NSFW_ACCESS_PRESENT) || (access & NSFW_ACCESS_EXPOSED))
		return Fail("Stored cock access flags were wrong (got [access]).")
	if(body.visual_update_count != count + 1)
		return Fail("Setting stored state did not trigger exactly one update_genitals().")

	// Clearing storage returns stored/partial to flaccid and restores exposure.
	count = body.visual_update_count
	if(!body.set_nsfw_storage(NSFW_SLOT_PENIS, null))
		return Fail("Clearing cock storage failed.")
	if(human.cock_storage != null || human.cock_state != COCK_STATE_FLACCID)
		return Fail("Clearing storage did not clear storage or return the cock to flaccid.")
	if(penis.state != COCK_STATE_FLACCID || penis.erect_state != NSFW_ERECT_NONE)
		return Fail("Organ state did not follow the flaccid fallback.")
	if(!body.get_nsfw_exposure(NSFW_SLOT_PENIS))
		return Fail("Exposure did not return after clearing storage/state.")
	if(body.visual_update_count != count + 1)
		return Fail("Clearing storage did not trigger exactly one update_genitals().")
	if(body.set_nsfw_state(NSFW_SLOT_PENIS, COCK_STATE_STORED))
		return Fail("A stored state was accepted without any storage.")
	if(human.cock_state != COCK_STATE_FLACCID)
		return Fail("A refused stored state changed human.cock_state.")

	// Direct human var edits are picked up by sync(), once.
	count = body.visual_update_count
	human.cock_size = 6
	human.cock_state = COCK_STATE_PARTIAL
	body.sync()
	if(penis.size != 6 || penis.state != COCK_STATE_PARTIAL)
		return Fail("sync() did not pick up direct human var edits (size [penis.size], state [penis.state]).")
	if(penis.erect_state != NSFW_ERECT_PARTIAL)
		return Fail("Partial state did not map to NSFW_ERECT_PARTIAL.")
	if(body.visual_update_count != count + 1)
		return Fail("Direct visual edits did not trigger exactly one update_genitals().")
	body.sync()
	if(body.visual_update_count != count + 1)
		return Fail("A no-op sync() triggered update_genitals().")

	// Style change maps to the matching reference type and refreshes once.
	count = body.visual_update_count
	human.cock = "flared"
	body.sync()
	if(penis.penis_style != "flared" || penis.penis_type != NSFW_PENIS_TYPE_EQUINE)
		return Fail("Flared cock style did not map to NSFW_PENIS_TYPE_EQUINE.")
	if(body.visual_update_count != count + 1)
		return Fail("Style change did not trigger exactly one update_genitals().")

	// Non-penis slots reject storage writes.
	if(body.set_nsfw_storage(NSFW_SLOT_VAGINA, COCK_STORAGE_SHEATH))
		return Fail("A non-penis slot accepted storage.")

// ---------------------------------------------------------------------------
// Fluids, production, wetness and cross-body transfer
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_body_fluids
	focus = FALSE

/datum/unit_test/ntf_nsfw_body_fluids/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, test_turf)
	human.gender = FEMALE
	human.vagina = "human"
	human.boobs = "pair"
	human.boobs_size = 3
	human.ass = "pair"
	human.ass_size = 2
	human.cock = "human"
	human.cock_size = 3
	human.testicles = "pair"
	human.testicles_size = 2
	human.belly = "pair"
	human.belly_size = 2

	var/reagent_cum = /datum/reagent/consumable/nutriment/cum
	var/reagent_girl = /datum/reagent/consumable/nutriment/cum/girl
	var/reagent_milk = /datum/reagent/consumable/milk/human

	var/datum/nsfw_body/body = human.get_nsfw_body()

	// Reference startsfilled organs: testicles hold cum, breasts hold milk.
	if(body.get_nsfw_fluid(NSFW_SLOT_TESTICLES) != 30)
		return Fail("Testicles did not start filled to capacity (got [body.get_nsfw_fluid(NSFW_SLOT_TESTICLES)]).")
	if(body.get_nsfw_fluid(NSFW_SLOT_TESTICLES, reagent_cum) != 30)
		return Fail("Testicles did not start filled with NTF sperm reagent.")
	if(body.get_nsfw_own_fluid(NSFW_SLOT_TESTICLES) != 30)
		return Fail("Testicular own-fluid amount did not match the seeded cum.")
	if(body.get_nsfw_fluid(NSFW_SLOT_BREASTS) != 60)
		return Fail("Breasts did not start filled to capacity (got [body.get_nsfw_fluid(NSFW_SLOT_BREASTS)]).")
	if(body.get_nsfw_fluid(NSFW_SLOT_BREASTS, reagent_milk) != 60)
		return Fail("Breasts did not start filled with NTF human milk reagent.")
	if(body.get_nsfw_fluid(null) != 90)
		return Fail("Whole-body fluid total was not 90 after seeding (got [body.get_nsfw_fluid(null)]).")

	if(body.clear_nsfw_fluids(NSFW_SLOT_TESTICLES) != 30)
		return Fail("Could not clear the seeded testicle fluid.")
	if(body.get_nsfw_fluid(NSFW_SLOT_TESTICLES) != 0)
		return Fail("Testicle fluid was not cleared.")
	if(body.clear_nsfw_fluids(NSFW_SLOT_BREASTS) != 60)
		return Fail("Could not clear the seeded breast fluid.")

	// Production: testicles/breasts always produce; vagina is arousal-gated.
	human.sexcon.set_arousal(0)
	var/produced = body.process_nsfw_fluids(10)
	if(abs(produced - 1.8) > 0.01)
		return Fail("Fluid production at zero arousal was [produced], expected 1.8 (testicles + breasts).")
	if(abs(body.get_nsfw_fluid(NSFW_SLOT_TESTICLES) - 1.5) > 0.01)
		return Fail("Testicles did not produce 1.5 units over 10 seconds (got [body.get_nsfw_fluid(NSFW_SLOT_TESTICLES)]).")
	if(abs(body.get_nsfw_fluid(NSFW_SLOT_BREASTS) - 0.3) > 0.01)
		return Fail("Breasts did not produce 0.3 units over 10 seconds (got [body.get_nsfw_fluid(NSFW_SLOT_BREASTS)]).")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 0)
		return Fail("Vagina produced fluid at zero arousal.")

	human.sexcon.set_arousal(ACTIVE_EJAC_THRESHOLD)
	body.process_nsfw_fluids(10)
	if(abs(body.get_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_girl) - 5) > 0.01)
		return Fail("Aroused vagina did not produce 5 units over 10 seconds (got [body.get_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_girl)]).")
	if(abs(body.get_nsfw_own_fluid(NSFW_SLOT_VAGINA) - 5) > 0.01)
		return Fail("Vaginal own-fluid amount did not match the produced girlcum.")
	body.clear_nsfw_fluids(NSFW_SLOT_TESTICLES)
	body.clear_nsfw_fluids(NSFW_SLOT_BREASTS)
	body.clear_nsfw_fluids(NSFW_SLOT_VAGINA)

	// Add/capacity/remove. Vagina capacity mirrors reference max_reagents = 40.
	if(body.add_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 10) != 10)
		return Fail("Adding 10 units to the vagina failed.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 10)
		return Fail("Vaginal fluid total was not 10 after adding.")
	if(body.add_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 100) != 30)
		return Fail("Vagina did not clamp the overfill to its remaining capacity.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 40)
		return Fail("Vagina did not reach its 40-unit capacity.")
	if(body.add_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 1) != 0)
		return Fail("A full vagina accepted more fluid.")
	if(body.remove_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 5) != 5)
		return Fail("Removing 5 units from the vagina failed.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 35)
		return Fail("Vaginal fluid total was not 35 after removal.")

	// Invalid reagent/slot inputs and capacity-less organs.
	if(body.add_nsfw_fluid(NSFW_SLOT_VAGINA, null, 5) != 0)
		return Fail("A null reagent type was accepted.")
	if(body.add_nsfw_fluid(NSFW_SLOT_VAGINA, "cum", 5) != 0)
		return Fail("A text reagent type was accepted.")
	if(body.add_nsfw_fluid("not_a_slot", reagent_cum, 5) != 0)
		return Fail("An invalid slot accepted fluid.")
	if(body.get_nsfw_fluid("not_a_slot") != 0)
		return Fail("An invalid slot reported fluid.")
	if(body.add_nsfw_fluid(NSFW_SLOT_BELLY, reagent_cum, 5) != 0)
		return Fail("The capacity-less belly accepted fluid.")

	// Own vs foreign fluid tracking.
	body.clear_nsfw_fluids(NSFW_SLOT_VAGINA)
	body.add_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_girl, 4)
	body.add_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 6)
	if(body.get_nsfw_own_fluid(NSFW_SLOT_VAGINA) != 4)
		return Fail("Own-fluid tracking counted foreign cum (got [body.get_nsfw_own_fluid(NSFW_SLOT_VAGINA)]).")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 10)
		return Fail("Mixed vaginal fluid total was not 10.")
	var/list/types = body.get_nsfw_fluid_types(NSFW_SLOT_VAGINA)
	if(!(reagent_girl in types) || !(reagent_cum in types))
		return Fail("Fluid type list did not include both mixed reagents.")

	// Same-body transfer: vagina -> anus.
	body.clear_nsfw_fluids(NSFW_SLOT_VAGINA)
	body.clear_nsfw_fluids(NSFW_SLOT_ANUS)
	body.add_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 20)
	if(body.transfer_nsfw_fluid_to_slot(NSFW_SLOT_VAGINA, NSFW_SLOT_ANUS, reagent_cum, 8) != 8)
		return Fail("Same-body transfer of 8 units failed.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 12 || body.get_nsfw_fluid(NSFW_SLOT_ANUS) != 8)
		return Fail("Same-body transfer left wrong volumes (vagina [body.get_nsfw_fluid(NSFW_SLOT_VAGINA)], anus [body.get_nsfw_fluid(NSFW_SLOT_ANUS)]).")

	// A full destination refuses transfer and the source keeps its fluid.
	body.add_nsfw_fluid(NSFW_SLOT_ANUS, reagent_cum, 30)
	if(body.get_nsfw_fluid(NSFW_SLOT_ANUS) != 30)
		return Fail("Test setup: could not fill the anus.")
	if(body.transfer_nsfw_fluid_to_slot(NSFW_SLOT_VAGINA, NSFW_SLOT_ANUS, reagent_cum, 10) != 0)
		return Fail("Transfer into a full anus moved fluid.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 12)
		return Fail("A failed transfer removed fluid from the source.")

	// Partial move when the destination has less room than requested.
	body.clear_nsfw_fluids(NSFW_SLOT_ANUS)
	if(body.transfer_nsfw_fluid_to_slot(NSFW_SLOT_VAGINA, NSFW_SLOT_ANUS, reagent_cum, 100) != 12)
		return Fail("Transfer of more than held did not move exactly the source volume.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 0 || body.get_nsfw_fluid(NSFW_SLOT_ANUS) != 12)
		return Fail("Full-source transfer left wrong volumes.")

	// Cross-body transfer into a second human adapter.
	var/mob/living/carbon/human/receiver = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	receiver.gender = FEMALE
	receiver.vagina = "human"
	receiver.boobs = null
	receiver.ass = "pair"
	receiver.ass_size = 2
	receiver.cock = null
	receiver.testicles = null
	receiver.belly = null
	receiver.belly_size = 0
	var/datum/nsfw_body/receiver_body = receiver.get_nsfw_body()

	body.add_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 10)
	if(body.transfer_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 6, receiver_body, NSFW_SLOT_VAGINA) != 6)
		return Fail("Cross-body transfer of 6 units failed.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 4 || receiver_body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 6)
		return Fail("Cross-body transfer left wrong volumes.")
	if(body.transfer_nsfw_fluid(NSFW_SLOT_VAGINA, reagent_cum, 100, receiver_body, NSFW_SLOT_VAGINA) != 4)
		return Fail("Cross-body transfer did not move the remaining source volume.")
	if(body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 0 || receiver_body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 10)
		return Fail("Cross-body over-transfer left wrong volumes.")

	// Source anus still holds 12; move 5 into the receiver's anus.
	if(body.transfer_nsfw_fluid(NSFW_SLOT_ANUS, reagent_cum, 5, receiver_body, NSFW_SLOT_ANUS) != 5)
		return Fail("Cross-body anus transfer failed.")
	if(body.get_nsfw_fluid(NSFW_SLOT_ANUS) != 7 || receiver_body.get_nsfw_fluid(NSFW_SLOT_ANUS) != 5)
		return Fail("Cross-body anus transfer left wrong volumes.")

	// Invalid transfer targets.
	if(body.transfer_nsfw_fluid(NSFW_SLOT_ANUS, reagent_cum, 2) != 0)
		return Fail("Same-body transfer without a target slot moved fluid.")
	if(body.transfer_nsfw_fluid(NSFW_SLOT_ANUS, reagent_cum, 2, body, NSFW_SLOT_ANUS) != 0)
		return Fail("Same-slot transfer moved fluid.")
	if(body.transfer_nsfw_fluid(NSFW_SLOT_ANUS, reagent_cum, 2, receiver_body, "not_a_slot") != 0)
		return Fail("Transfer to an invalid target slot moved fluid.")
	if(body.transfer_nsfw_fluid(NSFW_SLOT_ANUS, reagent_cum, 2, human) != 0)
		return Fail("Transfer to a non-body target moved fluid.")
	if(body.transfer_nsfw_fluid(NSFW_SLOT_ANUS, "not_a_reagent", 2, receiver_body, NSFW_SLOT_VAGINA) != 0)
		return Fail("Transfer of an invalid reagent moved fluid.")
	if(body.get_nsfw_fluid(NSFW_SLOT_ANUS) != 7 || receiver_body.get_nsfw_fluid(NSFW_SLOT_VAGINA) != 10)
		return Fail("Refused transfers still changed fluid volumes.")

	// Wetness clamping and absent-organ behavior.
	if(body.set_nsfw_wetness(NSFW_SLOT_VAGINA, 4) != 4)
		return Fail("Setting vaginal wetness to 4 failed.")
	if(body.get_nsfw_wetness(NSFW_SLOT_VAGINA) != 4)
		return Fail("Vaginal wetness did not read back 4.")
	if(body.set_nsfw_wetness(NSFW_SLOT_VAGINA, 99) != NSFW_WETNESS_MAX)
		return Fail("Wetness did not clamp to [NSFW_WETNESS_MAX].")
	if(body.get_nsfw_wetness(NSFW_SLOT_VAGINA) != NSFW_WETNESS_MAX)
		return Fail("Clamped wetness did not read back at the cap.")
	if(body.set_nsfw_wetness(NSFW_SLOT_VAGINA, -10) != 0)
		return Fail("Wetness did not clamp to 0.")
	if(body.get_nsfw_wetness(NSFW_SLOT_VAGINA) != 0)
		return Fail("Clamped zero wetness did not read back.")

	human.belly = null
	human.belly_size = 0
	if(body.get_nsfw_wetness(NSFW_SLOT_BELLY) != 0)
		return Fail("An absent organ reported wetness.")
	if(body.set_nsfw_wetness(NSFW_SLOT_BELLY, 3) != null)
		return Fail("Setting wetness on an absent organ should return null.")

	// Arousal-driven wetness target (reference get_wetness_target).
	human.sexcon.set_arousal(0)
	if(abs(body.get_nsfw_wetness_target(NSFW_SLOT_VAGINA)) > 0.001)
		return Fail("Vaginal wetness target was not zero at zero arousal.")
	if(abs(body.get_nsfw_wetness_target(NSFW_SLOT_ANUS)) > 0.001)
		return Fail("Non-vaginal slot reported an arousal wetness target.")
	human.sexcon.set_arousal(ACTIVE_EJAC_THRESHOLD)
	if(abs(body.get_nsfw_wetness_target(NSFW_SLOT_VAGINA) - NSFW_WETNESS_MAX) > 0.001)
		return Fail("Vaginal wetness target was not [NSFW_WETNESS_MAX] at the climax threshold.")
	human.sexcon.set_arousal(0)

// ---------------------------------------------------------------------------
// Zone/slot access: exposure, underwear, armor reach, actor checks
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_body_zone_access
	focus = FALSE

/datum/unit_test/ntf_nsfw_body_zone_access/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	target.gender = FEMALE
	target.vagina = "human"
	target.boobs = "pair"
	target.boobs_size = 3
	target.ass = "pair"
	target.ass_size = 2
	target.cock = null
	target.testicles = null
	target.belly = "pair"
	target.belly_size = 2

	var/datum/nsfw_body/body = target.get_nsfw_body()

	// Token resolution and aliases.
	if(resolve_nsfw_slot("cock") != NSFW_SLOT_PENIS)
		return Fail("'cock' did not resolve to the penis slot.")
	if(resolve_nsfw_slot("ass") != NSFW_SLOT_BUTT)
		return Fail("'ass' did not resolve to the mirrored NTF butt slot.")
	if(resolve_nsfw_slot("pussy") != NSFW_SLOT_VAGINA)
		return Fail("'pussy' did not resolve to the vagina slot.")
	if(resolve_nsfw_hole(HOLE_ASS) != NSFW_SLOT_ANUS)
		return Fail("resolve_nsfw_hole(HOLE_ASS) did not map to the anus.")
	if(resolve_nsfw_hole(HOLE_VAGINA) != NSFW_SLOT_VAGINA)
		return Fail("resolve_nsfw_hole(HOLE_VAGINA) did not map to the vagina.")
	if(resolve_nsfw_hole(HOLE_MOUTH) != null)
		return Fail("The adapter should not model a mouth hole.")
	if(get_nsfw_exposure_style(NSFW_SLOT_PENIS) != "cock")
		return Fail("Penis exposure style was not 'cock'.")
	if(get_nsfw_exposure_style(NSFW_SLOT_ANUS) != "ass")
		return Fail("Anus exposure style was not the NTF rear/butt style.")
	if(get_nsfw_exposure_style(NSFW_SLOT_NIPPLES) != "boobs")
		return Fail("Nipples exposure style was not 'boobs'.")

	var/list/groin_slots = body.get_zone_slots(NSFW_ZONE_GROIN)
	if(!(NSFW_SLOT_PENIS in groin_slots) || !(NSFW_SLOT_VAGINA in groin_slots) || !(NSFW_SLOT_ANUS in groin_slots))
		return Fail("Groin zone did not include penis/vagina/anus.")
	if(length(body.get_zone_slots(NSFW_SLOT_VAGINA)) != 1)
		return Fail("A slot token did not map to a single-slot zone.")

	// Bare body: present + exposed + valid actor.
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA) != TRUE)
		return Fail("Bare selected vagina was not exposed.")
	if(body.get_nsfw_exposure(NSFW_SLOT_BREASTS) != TRUE)
		return Fail("Bare breasts were not exposed.")
	if(body.get_nsfw_exposure(NSFW_SLOT_ANUS) != TRUE)
		return Fail("Bare anus was not exposed.")
	if(body.get_nsfw_exposure(NSFW_SLOT_BELLY) != TRUE)
		return Fail("Bare belly was not exposed.")
	if(body.get_nsfw_exposure(NSFW_SLOT_PENIS) != FALSE)
		return Fail("Absent penis reported exposure.")
	if(body.is_slot_exposed(NSFW_SLOT_PENIS) != TRUE)
		return Fail("Clothing-level penis exposure should ignore organ presence.")

	if(body.get_slot_access(NSFW_SLOT_VAGINA, actor) != NSFW_ACCESS_ALL)
		return Fail("Bare vagina access flags were not NSFW_ACCESS_ALL (got [body.get_slot_access(NSFW_SLOT_VAGINA, actor)]).")
	if(!body.can_access_slot(actor, NSFW_SLOT_VAGINA))
		return Fail("Bare vagina was not actor-accessible.")
	if(!body.can_access_slot(actor, "pussy"))
		return Fail("Alias slot was not actor-accessible.")
	if(!body.is_zone_accessible(actor, NSFW_ZONE_GROIN))
		return Fail("Bare groin zone was not accessible.")
	if(!body.is_zone_accessible(actor, NSFW_ZONE_CHEST))
		return Fail("Bare chest zone was not accessible.")
	if(!body.is_zone_accessible(actor, NSFW_ZONE_REAR))
		return Fail("Bare rear zone was not accessible.")
	if(!body.is_zone_accessible(actor, NSFW_ZONE_BELLY))
		return Fail("Bare belly zone was not accessible.")
	if(!nsfw_can_access_slot(actor, target, NSFW_SLOT_VAGINA))
		return Fail("nsfw_can_access_slot() failed for a bare target.")
	if(!nsfw_can_access_zone(actor, target, NSFW_ZONE_CHEST))
		return Fail("nsfw_can_access_zone() failed for a bare target.")

	// Dead or missing actor fails the actor bit; anatomy/exposure still report.
	actor.stat = DEAD
	var/dead_access = body.get_slot_access(NSFW_SLOT_VAGINA, actor)
	if(!(dead_access & NSFW_ACCESS_PRESENT) || !(dead_access & NSFW_ACCESS_EXPOSED))
		return Fail("Dead actor hid presence/exposure bits.")
	if(dead_access & NSFW_ACCESS_ACTOR_OK)
		return Fail("Dead actor received NSFW_ACCESS_ACTOR_OK.")
	if(body.can_access_slot(actor, NSFW_SLOT_VAGINA))
		return Fail("Dead actor could access the vagina.")
	if(nsfw_can_access_slot(actor, target, NSFW_SLOT_VAGINA))
		return Fail("nsfw_can_access_slot() allowed a dead actor.")
	actor.stat = CONSCIOUS

	var/null_access = body.get_slot_access(NSFW_SLOT_VAGINA)
	if(!(null_access & NSFW_ACCESS_PRESENT) || !(null_access & NSFW_ACCESS_EXPOSED))
		return Fail("Null actor should still report presence/exposure bits.")
	if(null_access & NSFW_ACCESS_ACTOR_OK)
		return Fail("Null actor received NSFW_ACCESS_ACTOR_OK.")
	if(body.can_access_slot(null, NSFW_SLOT_VAGINA))
		return Fail("Null actor could access the vagina.")

	// Blocking uniform covers top, bottom and rear.
	var/obj/item/clothing/under/black_under = allocate(/obj/item/clothing/under/color/black)
	target.w_uniform = black_under
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("Blocking uniform did not cover the vagina.")
	if(body.get_nsfw_exposure(NSFW_SLOT_BREASTS))
		return Fail("Blocking uniform did not cover the breasts.")
	if(body.get_nsfw_exposure(NSFW_SLOT_ANUS))
		return Fail("Blocking uniform did not cover the anus.")
	if(body.get_nsfw_exposure(NSFW_SLOT_BELLY))
		return Fail("Blocking uniform did not cover the belly.")
	if(!body.has_nsfw_slot(NSFW_SLOT_VAGINA))
		return Fail("Clothing removed organ presence.")
	var/uniform_access = body.get_slot_access(NSFW_SLOT_VAGINA, actor)
	if(!(uniform_access & NSFW_ACCESS_PRESENT) || !(uniform_access & NSFW_ACCESS_ACTOR_OK))
		return Fail("Uniform access report lost present/actor bits.")
	if(uniform_access & NSFW_ACCESS_EXPOSED)
		return Fail("Uniform-covered vagina reported exposed.")
	if(body.can_access_slot(actor, NSFW_SLOT_VAGINA))
		return Fail("Blocking uniform still allowed access.")
	if(body.is_zone_accessible(actor, NSFW_ZONE_GROIN) || body.is_zone_accessible(actor, NSFW_ZONE_CHEST) || body.is_zone_accessible(actor, NSFW_ZONE_REAR) || body.is_zone_accessible(actor, NSFW_ZONE_BELLY))
		return Fail("A blocking uniform still let a zone be accessible.")
	target.w_uniform = null

	// Armor reach-under-allow preference: ignores only the outer suit.
	var/obj/item/clothing/suit/armor/vest/vest = allocate(/obj/item/clothing/suit/armor/vest)
	target.wear_suit = vest
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("Blocking armor was ignored without allow_reach_under_armor.")
	if(body.can_access_slot(actor, NSFW_SLOT_VAGINA))
		return Fail("Blocking armor still allowed access without the preference.")

	var/datum/preferences/prefs = new
	if(!prefs.set_erp_pref(/datum/erp_preference/boolean/allow_reach_under_armor, TRUE))
		return Fail("Could not enable allow_reach_under_armor for the test.")
	target.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(!body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("allow_reach_under_armor did not allow access under the blocking suit.")
	if(!body.get_nsfw_exposure(NSFW_SLOT_BREASTS) || !body.get_nsfw_exposure(NSFW_SLOT_ANUS) || !body.get_nsfw_exposure(NSFW_SLOT_BELLY))
		return Fail("allow_reach_under_armor did not allow chest/rear/belly under the suit.")
	if(!body.can_access_slot(actor, NSFW_SLOT_VAGINA))
		return Fail("allow_reach_under_armor did not make the vagina actor-accessible.")
	if(!body.is_zone_accessible(actor, NSFW_ZONE_GROIN))
		return Fail("allow_reach_under_armor did not make the groin zone accessible.")

	// Uniform still blocks even while the suit is reachable.
	target.w_uniform = black_under
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA) || body.get_nsfw_exposure(NSFW_SLOT_BREASTS) || body.get_nsfw_exposure(NSFW_SLOT_ANUS))
		return Fail("allow_reach_under_armor incorrectly ignored the uniform layer.")
	if(body.can_access_slot(actor, NSFW_SLOT_VAGINA))
		return Fail("Uniform still allowed access while reaching under armor.")
	target.w_uniform = null

	// Turn the preference back off.
	prefs.set_erp_pref(/datum/erp_preference/boolean/allow_reach_under_armor, FALSE)
	target.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("Disabling allow_reach_under_armor did not re-block the suit.")
	target.wear_suit = null

	// Underwear, bra and undershirt coverage.
	var/obj/item/clothing/underwear/briefs/briefs = allocate(/obj/item/clothing/underwear/briefs)
	target.w_underwear = briefs
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("Underwear did not cover the vagina.")
	if(body.get_nsfw_exposure(NSFW_SLOT_ANUS))
		return Fail("Underwear did not cover the rear/anus.")
	if(!body.get_nsfw_exposure(NSFW_SLOT_BREASTS))
		return Fail("Underwear incorrectly covered the breasts without a bra.")
	target.w_underwear = null

	var/obj/item/clothing/underwear/bra/bra/bra_item = allocate(/obj/item/clothing/underwear/bra/bra)
	target.bra = bra_item
	if(body.get_nsfw_exposure(NSFW_SLOT_BREASTS))
		return Fail("A bra did not cover the breasts.")
	if(!body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("A bra incorrectly covered the vagina.")
	target.bra = null

	var/obj/item/clothing/underwear/shirt/shirt = allocate(/obj/item/clothing/underwear/shirt)
	target.w_undershirt = shirt
	if(body.get_nsfw_exposure(NSFW_SLOT_BREASTS))
		return Fail("A top-blocking undershirt did not cover the breasts.")
	if(!body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("A top-blocking undershirt incorrectly covered the vagina.")
	target.w_undershirt = null

	// sexcon_genital_always_accessible still overrides clothing.
	target.w_uniform = black_under
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("Test setup: uniform did not cover the vagina.")
	target.sexcon_toggle_genital_accessibility("vagina")
	if(!body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("sexcon_genital_always_accessible did not override the blocking uniform.")
	target.sexcon_toggle_genital_accessibility("vagina")
	if(body.get_nsfw_exposure(NSFW_SLOT_VAGINA))
		return Fail("Turning off always-accessible did not restore clothing coverage.")
	target.w_uniform = null

// ---------------------------------------------------------------------------
// Womb pairing, pregnancy/egg fields and belly bump mirroring
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_body_womb_belly
	focus = FALSE

/datum/unit_test/ntf_nsfw_body_womb_belly/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	human.gender = FEMALE
	human.vagina = "human"
	human.boobs = null
	human.cock = null
	human.testicles = null
	human.ass = "pair"
	human.ass_size = 2
	human.belly = "pair"
	human.belly_size = 1

	var/datum/nsfw_body/body = human.get_nsfw_body()
	var/datum/nsfw_organ/womb = body.get_nsfw_organ(NSFW_SLOT_WOMB)
	var/datum/nsfw_organ/belly = body.get_nsfw_organ(NSFW_SLOT_BELLY)

	if(!womb.present || !womb.fertile)
		return Fail("Womb was not present/fertile alongside the vagina.")
	if(womb.egg_capacity != NSFW_WOMB_EGG_CAPACITY || womb.egg_count != 0)
		return Fail("Womb egg defaults were wrong (capacity [womb.egg_capacity], count [womb.egg_count]).")
	if(womb.pregnant || womb.pregnancy_stage != 0)
		return Fail("A fresh womb was already pregnant.")
	if(womb.capacity != NSFW_WOMB_CAPACITY)
		return Fail("Fresh womb capacity was not [NSFW_WOMB_CAPACITY] (got [womb.capacity]).")
	if(!belly.present || belly.size != 1 || belly.resting_size != 1)
		return Fail("Belly did not mirror belly_size = 1.")
	if(belly.capacity != 0)
		return Fail("Belly unexpectedly reported a fluid capacity.")
	if(belly.get_bump_level() != 0)
		return Fail("A flat belly reported a bump.")

	// Pregnancy stage reduces womb capacity and mirrors onto the belly bump.
	if(womb.set_pregnancy_stage(1) != 1 || !womb.pregnant)
		return Fail("set_pregnancy_stage(1) failed.")
	body.sync()
	if(womb.capacity != 15)
		return Fail("Womb capacity at stage 1 was not 15 (got [womb.capacity]).")
	if(belly.pregnancy_stage != 1 || belly.get_bump_level() != 1)
		return Fail("Belly did not mirror pregnancy stage 1 (got [belly.pregnancy_stage]).")

	womb.set_pregnancy_stage(2)
	body.sync()
	if(womb.capacity != 10)
		return Fail("Womb capacity at full stage was not 10 (got [womb.capacity]).")
	if(belly.pregnancy_stage != 2 || belly.get_bump_level() != 2)
		return Fail("Belly did not mirror pregnancy stage 2.")

	// Egg counting clamps to capacity.
	if(womb.add_egg(3) != 3)
		return Fail("Adding 3 eggs failed.")
	if(womb.add_egg(10) != NSFW_WOMB_EGG_CAPACITY)
		return Fail("Egg count did not clamp to capacity.")
	if(womb.remove_egg(2) != 2 || womb.egg_count != 4)
		return Fail("Removing 2 eggs failed.")
	if(womb.remove_egg(10) != 4 || womb.egg_count != 0)
		return Fail("Removing more eggs than held was wrong.")
	if(womb.remove_egg(-1) != 0)
		return Fail("Negative egg removal was accepted.")

	// Stuffing bump is the larger of fullness and pregnancy.
	if(belly.set_fullness_growth_steps(99) != NSFW_BELLY_BUMP_MAX)
		return Fail("Fullness bump did not clamp to [NSFW_BELLY_BUMP_MAX].")
	if(belly.get_bump_level() != NSFW_BELLY_BUMP_MAX)
		return Fail("Fullness bump did not raise the visible bump.")
	belly.set_fullness_growth_steps(1)
	if(belly.get_bump_level() != 2)
		return Fail("Bump level was not max(fullness, pregnancy).")

	// Clearing the pregnancy restores capacity and the bump derives from fullness.
	if(!womb.clear_pregnancy())
		return Fail("clear_pregnancy() failed.")
	body.sync()
	if(womb.pregnant || womb.pregnancy_stage != 0 || womb.capacity != NSFW_WOMB_CAPACITY)
		return Fail("Clearing pregnancy did not restore the womb.")
	if(belly.pregnancy_stage != 0 || belly.get_bump_level() != 1)
		return Fail("Belly did not drop back to the resting/fullness bump.")

	// Invalid stage input is ignored.
	if(womb.set_pregnancy_stage("not_a_stage") != 0)
		return Fail("A non-numeric pregnancy stage changed the organ.")
	if(belly.set_fullness_growth_steps("not_a_step") != 1)
		return Fail("A non-numeric fullness bump changed the organ.")

	// Removing the vagina removes the paired womb and clears fertility.
	human.gender = MALE
	human.vagina = null
	if(body.has_nsfw_slot(NSFW_SLOT_WOMB) || womb.present || womb.is_fertile())
		return Fail("Womb stayed present/fertile after removing the vagina.")
	human.belly = null
	human.belly_size = 0
	if(body.has_nsfw_slot(NSFW_SLOT_BELLY) || belly.present)
		return Fail("Belly stayed present after clearing the var.")

// ---------------------------------------------------------------------------
// Cleanup on qdel
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_body_cleanup
	focus = FALSE

/datum/unit_test/ntf_nsfw_body_cleanup/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	human.gender = MALE
	human.cock = "human"
	human.testicles = "pair"
	human.testicles_size = 2

	var/datum/nsfw_body/body = human.get_nsfw_body()
	if(!body)
		return Fail("get_nsfw_body() returned null during the cleanup test.")
	if(human.nsfw_body != body)
		return Fail("Cleanup test setup: adapter was not cached on the human.")

	// Direct qdel of the adapter clears the human reference so a new one is made.
	qdel(body)
	if(!QDELETED(body))
		return Fail("qdel(body) did not delete the adapter.")
	if(human.nsfw_body != null)
		return Fail("Deleting the adapter did not clear human.nsfw_body.")
	var/datum/nsfw_body/body_again = human.get_nsfw_body()
	if(!body_again || QDELETED(body_again) || body_again == body)
		return Fail("get_nsfw_body() did not create a fresh adapter after the old one was deleted.")
	if(body_again.owner != human)
		return Fail("Fresh adapter did not point back at the human.")

	// Deleting the human must delete its adapter and drop owner/organ references.
	qdel(human)
	if(!QDELETED(body_again))
		return Fail("Deleting the human did not delete its body adapter.")
	if(body_again.owner != null)
		return Fail("Deleted adapter kept an owner reference.")
	if(length(body_again.organs))
		return Fail("Deleted adapter kept its organ datums.")

#endif
