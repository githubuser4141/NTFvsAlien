// Unit tests for the horny AI expansion (subtype profiles, hunt flags, consent
// gates, claims and pack support).
//
// Like rivermist_port_tests.dm these use manual Fail() checks and are compiled
// only in CI/test builds through the module include list's UNIT_TESTS guard.
// Set focus = TRUE temporarily to run only these checks.

/datum/unit_test/ntf_horny_ai_expansion_profiles
	focus = FALSE

/datum/unit_test/ntf_horny_ai_expansion_profiles/proc/cleanup(list/mobs)
	for(var/mob/living/simple_animal/hostile/mob as anything in mobs)
		if(!QDELETED(mob))
			qdel(mob)

/datum/unit_test/ntf_horny_ai_expansion_profiles/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/list/expected = list(
		/mob/living/simple_animal/hostile/bear = /datum/horny_family_profile/beasts/bear,
		/mob/living/simple_animal/hostile/bear/Hudson = /datum/horny_family_profile/beasts/bear/hudson,
		/mob/living/simple_animal/hostile/bear/snow = /datum/horny_family_profile/beasts/bear/snow,
		/mob/living/simple_animal/hostile/bear/russian = /datum/horny_family_profile/beasts/bear/russian,
		/mob/living/simple_animal/hostile/carp = /datum/horny_family_profile/aquatic/carp,
		/mob/living/simple_animal/hostile/carp/megacarp = /datum/horny_family_profile/aquatic/carp/megacarp,
		/mob/living/simple_animal/hostile/carp/cayenne = /datum/horny_family_profile/aquatic/carp/cayenne,
		/mob/living/simple_animal/hostile/retaliate/goat = /datum/horny_family_profile/beasts/goat,
	)
	var/list/spawned = list()
	var/list/by_type = list()
	for(var/mob_type in expected)
		var/mob/living/simple_animal/hostile/mob = allocate(mob_type, test_turf)
		mob.toggle_ai(AI_OFF)
		spawned += mob
		by_type[mob_type] = mob

		if(!mob.horny_ai_enabled)
			cleanup(spawned)
			return Fail("[mob_type] did not inherit horny_ai_enabled.")
		var/wanted_family = istype(mob, /mob/living/simple_animal/hostile/carp) ? HORNY_MOB_TYPE_AQUATIC : HORNY_MOB_TYPE_BEASTS
		if(mob.horny_family_flag != wanted_family)
			cleanup(spawned)
			return Fail("[mob_type] had family flag [mob.horny_family_flag], expected [wanted_family].")
		var/datum/horny_family_profile/profile = get_horny_profile_for_hunter(mob)
		if(!profile)
			cleanup(spawned)
			return Fail("[mob_type] did not resolve a horny profile.")
		if(profile.type != expected[mob_type])
			cleanup(spawned)
			return Fail("[mob_type] resolved [profile.type], expected [expected[mob_type]].")
		if(profile.family_flag != wanted_family)
			cleanup(spawned)
			return Fail("[mob_type]'s profile served family [profile.family_flag], expected [wanted_family].")

	// Family roots and the fallback are still indexed correctly after variants were added.
	if(get_horny_family_profile(HORNY_MOB_TYPE_BEASTS).type != /datum/horny_family_profile/beasts)
		cleanup(spawned)
		return Fail("The BEASTS family root was replaced by a variant profile.")
	if(get_horny_family_profile(HORNY_MOB_TYPE_AQUATIC).type != /datum/horny_family_profile/aquatic)
		cleanup(spawned)
		return Fail("The AQUATIC family root was replaced by a variant profile.")
	if(get_horny_family_profile(NONE).type != /datum/horny_family_profile)
		cleanup(spawned)
		return Fail("The fallback profile was replaced by a family or variant profile.")

	var/datum/horny_family_profile/bear_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/beasts/bear)
	var/datum/horny_family_profile/hudson_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/beasts/bear/hudson)
	var/datum/horny_family_profile/snow_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/beasts/bear/snow)
	var/datum/horny_family_profile/russian_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/beasts/bear/russian)
	var/datum/horny_family_profile/goat_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/beasts/goat)
	var/datum/horny_family_profile/carp_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/aquatic/carp)
	var/datum/horny_family_profile/megacarp_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/aquatic/carp/megacarp)
	var/datum/horny_family_profile/cayenne_profile = get_horny_family_profile_by_type(/datum/horny_family_profile/aquatic/carp/cayenne)

	// Bear: heavy toppler, no pack, enrages rather than fleeing.
	if(!bear_profile || bear_profile.pounces || bear_profile.knockdown_chance <= 0 || bear_profile.pack_call)
		cleanup(spawned)
		return Fail("The space bear profile lost its toppling/no-pack identity.")
	if(bear_profile.break_off_mode != HORNY_AI_BREAK_OFF_ENRAGE || !bear_profile.disarms || !bear_profile.strips_clothes)
		cleanup(spawned)
		return Fail("The space bear profile did not keep its enrage/disarm/strip tactics.")
	if(!hudson_profile || hudson_profile.break_off_mode != HORNY_AI_BREAK_OFF_ENRAGE || hudson_profile.pack_call)
		cleanup(spawned)
		return Fail("The Hudson profile is not an enraging solo bear.")
	if(!snow_profile || !snow_profile.circles_behind || !snow_profile.pounces)
		cleanup(spawned)
		return Fail("The snow bear profile lost its circling pounce.")
	if(!russian_profile || !russian_profile.pounces || russian_profile.knockdown_chance < 70 || russian_profile.immobilize_time <= 0)
		cleanup(spawned)
		return Fail("The combat bear profile lost its heavy pounce/knockdown.")

	// Goat: headbutting herd animal that flees.
	if(!goat_profile || !goat_profile.pack_call || !goat_profile.pounces || goat_profile.break_off_mode != HORNY_AI_BREAK_OFF_FLEE)
		cleanup(spawned)
		return Fail("The goat profile lost its pack/headbutt/flee tactics.")
	if(goat_profile.can_pack_with(by_type[/mob/living/simple_animal/hostile/bear]) || !goat_profile.can_pack_with(by_type[/mob/living/simple_animal/hostile/retaliate/goat]))
		cleanup(spawned)
		return Fail("Goat pack gating did not stay within goats.")

	// Carp: circling shoal hunter that flees; megacarp is a lone enrager; Cayenne is gentle.
	if(!carp_profile || !carp_profile.pack_call || !carp_profile.circles_behind || !carp_profile.pounces || carp_profile.break_off_mode != HORNY_AI_BREAK_OFF_FLEE)
		cleanup(spawned)
		return Fail("The space carp profile lost its circling shoal tactics.")
	if(!megacarp_profile || megacarp_profile.pack_call || megacarp_profile.break_off_mode != HORNY_AI_BREAK_OFF_ENRAGE)
		cleanup(spawned)
		return Fail("The megacarp profile is not a lone enrager.")
	if(!cayenne_profile || cayenne_profile.force_setting != SEX_FORCE_LOW || cayenne_profile.disarms || cayenne_profile.strips_clothes || cayenne_profile.pounces || cayenne_profile.pack_call)
		cleanup(spawned)
		return Fail("The Cayenne profile is not the gentle mascot profile.")

	// Pack gating: bears with bears, carp with carp, never across kinds.
	if(!bear_profile.can_pack_with(by_type[/mob/living/simple_animal/hostile/bear]) || bear_profile.can_pack_with(by_type[/mob/living/simple_animal/hostile/retaliate/goat]))
		cleanup(spawned)
		return Fail("Bear pack gating did not stay within bears.")
	if(!carp_profile.can_pack_with(by_type[/mob/living/simple_animal/hostile/carp]) || carp_profile.can_pack_with(by_type[/mob/living/simple_animal/hostile/bear]))
		cleanup(spawned)
		return Fail("Carp pack gating did not stay within carp.")

	// Every profile should still produce usable, non-empty wording.
	for(var/profile_type in expected)
		var/datum/horny_family_profile/profile = get_horny_family_profile_by_type(expected[profile_type])
		var/mob/living/simple_animal/hostile/mob = by_type[profile_type]
		var/list/words = profile.get_act_words(mob, mob)
		if(!length(profile.get_notice_message(mob, mob)) || !length(words["part"]))
			cleanup(spawned)
			return Fail("[profile_type]'s profile produced empty wording.")

	cleanup(spawned)

/datum/unit_test/ntf_horny_ai_expansion_consent_gates
	focus = FALSE

/datum/unit_test/ntf_horny_ai_expansion_consent_gates/proc/cleanup(list/mobs, list/controllers)
	for(var/datum/horny_ai/ai as anything in controllers)
		if(!QDELETED(ai))
			ai.release_target()
			qdel(ai)
	for(var/mob/living/simple_animal/hostile/mob as anything in mobs)
		if(!QDELETED(mob))
			qdel(mob)

/datum/unit_test/ntf_horny_ai_expansion_consent_gates/proc/set_prefs(mob/living/carbon/human/human, datum/preferences/prefs, mobs_tag, family_flags)
	prefs.set_erp_pref(/datum/erp_preference/bitflag/horny_mobs, mobs_tag)
	prefs.set_erp_pref(/datum/erp_preference/bitflag/horny_mob_types, family_flags)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)

/datum/unit_test/ntf_horny_ai_expansion_consent_gates/proc/check_matrix(list/ais, mob/living/carbon/human/human, list/expected)
	for(var/key in expected)
		var/datum/horny_ai/ai = ais[key]
		if(!ai)
			return "Missing horny controller for [key]."
		var/actual = ai.is_selected_horny_target(human)
		if(actual != expected[key])
			return "Expected [key] to be [expected[key] ? "selected" : "rejected"], got [actual ? "selected" : "rejected"]."
	return null

/datum/unit_test/ntf_horny_ai_expansion_consent_gates/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, test_turf)
	human.a_intent = INTENT_HELP
	var/datum/preferences/prefs = new

	var/mob/living/simple_animal/hostile/bear/male_bear = allocate(/mob/living/simple_animal/hostile/bear, test_turf)
	var/mob/living/simple_animal/hostile/bear/female_bear = allocate(/mob/living/simple_animal/hostile/bear, test_turf)
	var/mob/living/simple_animal/hostile/retaliate/goat/male_goat = allocate(/mob/living/simple_animal/hostile/retaliate/goat, test_turf)
	var/mob/living/simple_animal/hostile/retaliate/goat/female_goat = allocate(/mob/living/simple_animal/hostile/retaliate/goat, test_turf)
	var/mob/living/simple_animal/hostile/carp/male_carp = allocate(/mob/living/simple_animal/hostile/carp, test_turf)
	var/mob/living/simple_animal/hostile/carp/female_carp = allocate(/mob/living/simple_animal/hostile/carp, test_turf)
	var/list/mobs = list(male_bear, female_bear, male_goat, female_goat, male_carp, female_carp)
	for(var/mob/living/simple_animal/hostile/mob as anything in mobs)
		mob.toggle_ai(AI_OFF)
	male_bear.gender = MALE
	female_bear.gender = FEMALE
	male_goat.gender = MALE
	female_goat.gender = FEMALE
	male_carp.gender = MALE
	female_carp.gender = FEMALE

	var/list/ais = list()
	ais["male_bear"] = male_bear.get_or_create_horny_ai()
	ais["female_bear"] = female_bear.get_or_create_horny_ai()
	ais["male_goat"] = male_goat.get_or_create_horny_ai()
	ais["female_goat"] = female_goat.get_or_create_horny_ai()
	ais["male_carp"] = male_carp.get_or_create_horny_ai()
	ais["female_carp"] = female_carp.get_or_create_horny_ai()
	var/list/controllers = list()
	for(var/key in ais)
		controllers += ais[key]

	// Male-only players with both families enabled.
	set_prefs(human, prefs, HORNY_MOBS_TAG_MALES, HORNY_MOB_TYPE_BEASTS | HORNY_MOB_TYPE_AQUATIC)
	var/err = check_matrix(ais, human, list(
		"male_bear" = TRUE,
		"female_bear" = FALSE,
		"male_goat" = TRUE,
		"female_goat" = FALSE,
		"male_carp" = TRUE,
		"female_carp" = FALSE,
	))
	if(err)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail(err)

	// Female-only players.
	set_prefs(human, prefs, HORNY_MOBS_TAG_FEMALES, HORNY_MOB_TYPE_BEASTS | HORNY_MOB_TYPE_AQUATIC)
	err = check_matrix(ais, human, list(
		"male_bear" = FALSE,
		"female_bear" = TRUE,
		"male_goat" = FALSE,
		"female_goat" = TRUE,
		"male_carp" = FALSE,
		"female_carp" = TRUE,
	))
	if(err)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail(err)

	// Family gates: beasts only, then aquatic only.
	set_prefs(human, prefs, HORNY_MOBS_TAG_MALES, HORNY_MOB_TYPE_BEASTS)
	err = check_matrix(ais, human, list(
		"male_bear" = TRUE,
		"female_bear" = FALSE,
		"male_goat" = TRUE,
		"female_goat" = FALSE,
		"male_carp" = FALSE,
		"female_carp" = FALSE,
	))
	if(err)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail(err)
	set_prefs(human, prefs, HORNY_MOBS_TAG_MALES, HORNY_MOB_TYPE_AQUATIC)
	err = check_matrix(ais, human, list(
		"male_bear" = FALSE,
		"female_bear" = FALSE,
		"male_goat" = FALSE,
		"female_goat" = FALSE,
		"male_carp" = TRUE,
		"female_carp" = FALSE,
	))
	if(err)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail(err)

	// Other reference family flags must not select NTF's beasts or carp.
	set_prefs(human, prefs, HORNY_MOBS_TAG_MALES, HORNY_MOB_TYPE_SPIDERS)
	err = check_matrix(ais, human, list(
		"male_bear" = FALSE,
		"male_goat" = FALSE,
		"male_carp" = FALSE,
	))
	if(err)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail(err)

	// Combat intent always revokes selection, for every family and gender.
	set_prefs(human, prefs, HORNY_MOBS_TAG_MALES | HORNY_MOBS_TAG_FEMALES, HORNY_MOB_TYPE_ALL)
	human.a_intent = INTENT_HARM
	err = check_matrix(ais, human, list(
		"male_bear" = FALSE,
		"female_bear" = FALSE,
		"male_goat" = FALSE,
		"female_goat" = FALSE,
		"male_carp" = FALSE,
		"female_carp" = FALSE,
	))
	if(err)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail(err)
	human.a_intent = INTENT_HELP

	cleanup(mobs, controllers)
	qdel(human)

/datum/unit_test/ntf_horny_ai_expansion_pack_and_claims
	focus = FALSE

/datum/unit_test/ntf_horny_ai_expansion_pack_and_claims/proc/cleanup(list/mobs, list/controllers)
	for(var/datum/horny_ai/ai as anything in controllers)
		if(!QDELETED(ai))
			ai.clear_support(FALSE)
			if(ai.target)
				ai.release_target()
			qdel(ai)
	for(var/mob/living/simple_animal/hostile/mob as anything in mobs)
		if(!QDELETED(mob))
			qdel(mob)

/datum/unit_test/ntf_horny_ai_expansion_pack_and_claims/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, test_turf)
	human.a_intent = INTENT_HELP
	var/datum/preferences/prefs = new
	prefs.set_erp_pref(/datum/erp_preference/bitflag/horny_mobs, HORNY_MOBS_TAG_MALES)
	prefs.set_erp_pref(/datum/erp_preference/bitflag/horny_mob_types, HORNY_MOB_TYPE_BEASTS | HORNY_MOB_TYPE_AQUATIC)
	human.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)

	var/mob/living/simple_animal/hostile/bear/bear_one = allocate(/mob/living/simple_animal/hostile/bear, test_turf)
	var/mob/living/simple_animal/hostile/bear/bear_two = allocate(/mob/living/simple_animal/hostile/bear, test_turf)
	var/mob/living/simple_animal/hostile/carp/carp_one = allocate(/mob/living/simple_animal/hostile/carp, test_turf)
	var/mob/living/simple_animal/hostile/carp/carp_two = allocate(/mob/living/simple_animal/hostile/carp, test_turf)
	var/list/mobs = list(bear_one, bear_two, carp_one, carp_two)
	for(var/mob/living/simple_animal/hostile/mob as anything in mobs)
		mob.toggle_ai(AI_OFF)
		mob.gender = MALE

	var/datum/horny_ai/bear_ai_one = bear_one.get_or_create_horny_ai()
	var/datum/horny_ai/bear_ai_two = bear_two.get_or_create_horny_ai()
	var/datum/horny_ai/carp_ai_one = carp_one.get_or_create_horny_ai()
	var/datum/horny_ai/carp_ai_two = carp_two.get_or_create_horny_ai()
	var/list/controllers = list(bear_ai_one, bear_ai_two, carp_ai_one, carp_ai_two)

	// Claims: two active controllers cannot hold the same human at once.
	// A held claim only counts as active while the controller is hunting, so
	// put the first controller into the notice state as begin_hunt() would.
	bear_one.toggle_ai(AI_ON)
	bear_two.toggle_ai(AI_ON)
	bear_ai_one.state = HORNY_AI_STATE_NOTICING
	if(!bear_ai_one.claim_target(human))
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("The first bear could not claim a consenting human.")
	if(bear_ai_two.claim_available(human))
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("A second bear saw a claimed human as claimable.")
	if(!bear_ai_one.is_selected_horny_target(human))
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("Claiming a human broke the first bear's consent check.")
	if(bear_ai_two.claim_target(human))
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("A second bear took a claim that was already held.")
	bear_ai_one.release_target()
	bear_ai_one.state = HORNY_AI_STATE_IDLE
	if(!bear_ai_two.claim_available(human))
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("Releasing a claim did not free the human.")
	if(!bear_ai_two.claim_target(human))
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("The second bear could not claim the freed human.")
	bear_ai_two.release_target()
	bear_one.toggle_ai(AI_OFF)
	bear_two.toggle_ai(AI_OFF)

	// Pack call: a carp calls a nearby idle carp into support, and only once.
	carp_two.toggle_ai(AI_ON)
	var/answered = carp_ai_one.call_pack(human)
	if(answered != 1)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("A carp pack call answered [answered] mates, expected 1.")
	if(carp_ai_two.state != HORNY_AI_STATE_SUPPORTING)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("The answering carp did not enter the supporting state.")
	if(carp_ai_two.support_target != human)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("The answering carp did not shadow the called human.")
	if(carp_ai_one.call_pack(human) != 0)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("A pack call was answered more than once.")
	if(carp_ai_two.claim_available(human) != TRUE)
		cleanup(mobs, controllers)
		qdel(human)
		return Fail("A pack supporter wrongly held the human's claim.")
	carp_ai_two.clear_support()
	carp_two.toggle_ai(AI_OFF)

	cleanup(mobs, controllers)
	qdel(human)
