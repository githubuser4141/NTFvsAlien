// Checks for the adapted knot status effects and knot-tie tracker.

/datum/unit_test/ntf_knot_status
	focus = FALSE

/datum/unit_test/ntf_knot_status/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/top = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/btm = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	top.stat = CONSCIOUS
	btm.stat = CONSCIOUS
	top.gender = MALE
	top.cock = "human"
	top.sexcon.force = SEX_FORCE_MID
	btm.gender = FEMALE
	btm.vagina = "human"

	if(nsfw_tie_knot(top, btm, "vagina"))
		return Fail("A non-knotted cock was allowed to tie a knot.")

	top.cock = "knotted"
	var/datum/nsfw_knot/knot = nsfw_tie_knot(top, btm, "vagina")
	if(!knot)
		return Fail("A knotted cock failed to tie.")
	if(nsfw_get_knot_for(top) != knot || nsfw_get_knot_for(btm) != knot)
		return Fail("The knot is not discoverable from both participants.")
	if(!top.has_status_effect(/datum/status_effect/nsfw_knotted))
		return Fail("Owner did not receive the knotted status.")
	if(!btm.has_status_effect(/datum/status_effect/nsfw_knot_tied))
		return Fail("Recipient did not receive the knot-tied status.")
	var/datum/status_effect/nsfw_knot_tied/tied_effect = btm.has_status_effect(/datum/status_effect/nsfw_knot_tied)
	if(tied_effect.alert_type != /atom/movable/screen/alert/status_effect/nsfw_knot_tied)
		return Fail("Knot-tied status has the wrong alert type.")

	// Ordinary force/extreme force without rough kink does not make the recipient stupid.
	if(btm.has_status_effect(/datum/status_effect/nsfw_knot_fucked_stupid))
		return Fail("Knot-fucked-stupid applied without a source.")

	// Re-tying replaces the old knot rather than duplicating it.
	top.sexcon.force = SEX_FORCE_EXTREME
	var/datum/nsfw_knot/replaced = nsfw_tie_knot(top, btm, "anus")
	if(!replaced || replaced == knot)
		return Fail("Re-tying did not replace the old knot.")
	if(replaced.hole != "anus")
		return Fail("Re-tied knot did not record the new hole.")
	if(!btm.has_status_effect(/datum/status_effect/nsfw_knot_fucked_stupid))
		return Fail("Extreme-force knotting did not apply knot-fucked-stupid.")
	if(length(GLOB.nsfw_knots) != 1)
		return Fail("Expected one live knot, found [length(GLOB.nsfw_knots)].")

	replaced.knot_remove(quiet = TRUE)
	if(nsfw_get_knot_for(top) || nsfw_get_knot_for(btm))
		return Fail("Knot remained reachable after removal.")
	if(top.has_status_effect(/datum/status_effect/nsfw_knotted) || btm.has_status_effect(/datum/status_effect/nsfw_knot_tied) || btm.has_status_effect(/datum/status_effect/nsfw_knot_fucked_stupid))
		return Fail("Knot status effects remained after removal.")
	if(length(GLOB.nsfw_knots))
		return Fail("Knot global list was not cleaned up.")

	// A knot-vagina climax hooks after_ejaculation and ties the pair.
	top.sexcon.current_action = /datum/sex_action/simple_interaction/knot_vagina
	top.sexcon.set_target(btm)
	top.sexcon.force = SEX_FORCE_MID
	top.sexcon.after_ejaculation()
	var/datum/nsfw_knot/climax_knot = nsfw_get_knot_for(top)
	if(!climax_knot || climax_knot.recipient != btm)
		return Fail("Knot-vagina climax did not tie the actor's knot into the target.")
	if(climax_knot.hole != "vagina")
		return Fail("Knot-vagina climax tied the wrong hole ([climax_knot.hole]).")
	if(!btm.has_status_effect(/datum/status_effect/nsfw_knot_tied) || !top.has_status_effect(/datum/status_effect/nsfw_knotted))
		return Fail("Climax-created knot did not apply both knot statuses.")
	climax_knot.knot_remove(quiet = TRUE)
	if(nsfw_get_knot_for(top) || nsfw_get_knot_for(btm))
		return Fail("Climax-created knot was not removable.")
