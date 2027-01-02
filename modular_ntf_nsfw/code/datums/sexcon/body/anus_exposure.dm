// Module-only anus presence/exposure model, added so anus checks no longer
// collapse into "the character has a butt". NTF has no anus visual/anatomy
// variable; this layer keeps the previous auto behaviour (follow the butt) while
// letting a character expose or hide the anus independently via an IC verb.
//
// Existing body adapter/anal action semantics are preserved by default:
//   * auto presence + auto exposure = butt present + butt clothing exposure;
//   * explicit override = independent anus state (works even with no butt).
// Reference: code/datums/sex/actions/_base_action.dm and bodypart anus organ
// exposure; adapted to NTF's butt-based genital overlay.

/mob/living/carbon/human
	/// NULL = follow butt presence, TRUE/FALSE = explicit anus presence.
	var/nsfw_anus_present_override = null
	/// NULL = follow butt exposure, TRUE/FALSE = explicit anus visibility.
	var/nsfw_anus_exposed_override = null

/// TRUE when this human has an anus (auto follows butt unless overridden).
/mob/living/proc/sexcon_has_anus(require_exposed = FALSE)
	if(!ishuman(src))
		return FALSE
	var/mob/living/carbon/human/human = src
	var/present
	if(isnull(human.nsfw_anus_present_override))
		present = human.sexcon_has_ass(FALSE)
	else
		present = human.nsfw_anus_present_override
	if(!present)
		return FALSE
	if(!require_exposed)
		return TRUE
	return human.nsfw_anus_exposed()

/// TRUE when the anus is currently visible/accessible under its own exposure
/// rule. Auto follows butt clothing exposure; explicit override can unhide it
/// without a butt or hide it while the butt is exposed.
/mob/living/carbon/human/proc/nsfw_anus_exposed()
	if(isnull(nsfw_anus_present_override))
		if(!sexcon_has_ass(FALSE) && isnull(nsfw_anus_exposed_override))
			return FALSE
	else if(!nsfw_anus_present_override)
		return FALSE
	if(!isnull(nsfw_anus_exposed_override))
		return nsfw_anus_exposed_override
	return sexcon_has_ass(FALSE) && sexcon_part_exposed("ass")

/// Cycles anus state: auto -> exposed -> hidden -> auto. Exposing also makes the
/// anus present, so a character without a selected butt can still use it.
/mob/living/carbon/human/proc/nsfw_cycle_anus_exposure()
	if(!isnull(nsfw_anus_present_override) || !isnull(nsfw_anus_exposed_override))
		if(nsfw_anus_exposed_override == TRUE)
			// exposed -> hidden
			nsfw_anus_exposed_override = FALSE
			return "hidden"
		if(nsfw_anus_exposed_override == FALSE)
			// hidden -> auto
			nsfw_anus_present_override = null
			nsfw_anus_exposed_override = null
			return "auto"
	// auto (or present-only override) -> exposed
	nsfw_anus_present_override = TRUE
	nsfw_anus_exposed_override = TRUE
	return "exposed"

/mob/living/carbon/human/verb/nsfw_toggle_anus_exposure()
	set category = "IC"
	set name = "Cycle Anus Exposure"
	set desc = "Cycle your anus between automatic (butt clothing), exposed, and hidden."
	var/state = nsfw_cycle_anus_exposure()
	switch(state)
		if("exposed")
			to_chat(src, span_notice("I let my anus show, independent of my butt clothing."))
		if("hidden")
			to_chat(src, span_notice("I keep my anus hidden for now."))
		else
			to_chat(src, span_notice("My anus exposure follows my butt and clothing again."))
