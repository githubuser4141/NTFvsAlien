// Zone/slot token resolution and actor/target access checks for the Stage 2
// body adapter.
//
// Exposure delegates to NTF's existing sexcon_part_exposed() so all existing
// rules stay in one place:
//   - clothing shows_* flags (uniform/suit),
//   - underwear/bra/undershirt blocking,
//   - sexcon_genital_always_accessible(style) overrides,
//   - stored cock visibility (COCK_STATE_STORED),
//   - the allow_reach_under_armor ERP preference, which ignores only the outer
//     suit while uniform and underwear still have to allow access
//     (update_icons.dm:283-302).
//
// This adapter only answers anatomy/exposure/actor-validity questions. Range,
// grabs, consent, incapacitation and action-specific requirements stay with the
// action/controller layer.

/// Maps NSFW_SLOT_* values and NTF style aliases onto a canonical slot.
/// Note: "ass" maps to the mirrored NTF butt var (NSFW_SLOT_BUTT). Use
/// resolve_nsfw_hole(HOLE_ASS) when translating an NTF HOLE_* token to the anus.
/proc/resolve_nsfw_slot(token)
	if(!istext(token))
		return null
	switch(token)
		if(NSFW_SLOT_PENIS, "cock", "dick", "prick")
			return NSFW_SLOT_PENIS
		if(NSFW_SLOT_VAGINA, "pussy", "cunt", "slit")
			return NSFW_SLOT_VAGINA
		if(NSFW_SLOT_ANUS, "asshole", "butthole")
			return NSFW_SLOT_ANUS
		if(NSFW_SLOT_BREASTS, "boobs", "boob", "tits")
			return NSFW_SLOT_BREASTS
		if(NSFW_SLOT_NIPPLES, NSFW_SLOT_NIPPLE_LEFT, NSFW_SLOT_NIPPLE_RIGHT, "nipple")
			return NSFW_SLOT_NIPPLES
		if(NSFW_SLOT_TESTICLES, "balls", "ballsack")
			return NSFW_SLOT_TESTICLES
		if(NSFW_SLOT_WOMB)
			return NSFW_SLOT_WOMB
		if(NSFW_SLOT_BELLY)
			return NSFW_SLOT_BELLY
		if(NSFW_SLOT_BUTT, "ass")
			return NSFW_SLOT_BUTT
	return null

/// Maps an NTF HOLE_* token (sexcon.dm) onto an adapter slot. Returns null for
/// holes the adapter does not model (mouth, ear, eye).
/proc/resolve_nsfw_hole(token)
	if(!istext(token))
		return null
	switch(token)
		if(HOLE_ASS)
			return NSFW_SLOT_ANUS
		if(HOLE_VAGINA)
			return NSFW_SLOT_VAGINA
		if(HOLE_NIPPLE)
			return NSFW_SLOT_NIPPLES
		if(HOLE_BELLY)
			return NSFW_SLOT_BELLY
		if(HOLE_MOUTH, HOLE_EAR, HOLE_EYE)
			return null
	return resolve_nsfw_slot(token)

/// NTF sexcon exposure style for an adapter slot (the style tokens used by
/// genital_visuals(): cock, vagina, boobs, testicles, ass, belly).
/proc/get_nsfw_exposure_style(slot)
	var/canonical = resolve_nsfw_slot(slot)
	switch(canonical)
		if(NSFW_SLOT_PENIS)
			return "cock"
		if(NSFW_SLOT_TESTICLES)
			return "testicles"
		if(NSFW_SLOT_VAGINA, NSFW_SLOT_WOMB)
			return "vagina"
		if(NSFW_SLOT_ANUS, NSFW_SLOT_BUTT)
			return "ass"
		if(NSFW_SLOT_BREASTS, NSFW_SLOT_NIPPLES)
			return "boobs"
		if(NSFW_SLOT_BELLY)
			return "belly"
	return null

/// TRUE when the actor is a living, non-dead mob. Incapacitation, grabs, range
/// and consent are deliberately left to the action/controller layer.
/proc/is_valid_nsfw_actor(datum/actor)
	if(!actor || QDELETED(actor))
		return FALSE
	if(!isliving(actor))
		return FALSE
	var/mob/living/living_actor = actor
	return living_actor.stat != DEAD

/// Clothing-level exposure for a slot, mirroring NTF sexcon_part_exposed().
/// Does NOT require the organ to be present; use get_nsfw_exposure(slot) to
/// combine presence and exposure. Armor reach-under behavior is inherited from
/// sexcon_part_exposed() (target's allow_reach_under_armor preference).
/datum/nsfw_body/proc/is_slot_exposed(slot)
	var/mob/living/carbon/human/human = get_owner()
	if(!human)
		return FALSE
	// The anus has its own presence/exposure model rather than inheriting the
	// butt clothing rule implicitly.
	if(resolve_nsfw_slot(slot) == NSFW_SLOT_ANUS)
		return human.sexcon_has_anus(TRUE)
	var/style = get_nsfw_exposure_style(slot)
	if(!style)
		return FALSE
	return human.sexcon_part_exposed(style)

/// Bitflag access report: NSFW_ACCESS_PRESENT | EXPOSED | ACTOR_OK.
/// actor may be null to inspect anatomy/exposure only.
/datum/nsfw_body/proc/get_slot_access(slot, actor = null)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ)
		return NSFW_ACCESS_NONE
	var/access = NSFW_ACCESS_NONE
	if(organ.present)
		access |= NSFW_ACCESS_PRESENT
	if(organ.exposed)
		access |= NSFW_ACCESS_EXPOSED
	if(actor && is_valid_nsfw_actor(actor))
		access |= NSFW_ACCESS_ACTOR_OK
	return access

/// TRUE when this slot exists, is exposed under NTF's rules, and the actor is
/// valid. Does not check range/grab/consent.
/datum/nsfw_body/proc/can_access_slot(actor, slot)
	return (get_slot_access(slot, actor) & NSFW_ACCESS_ALL) == NSFW_ACCESS_ALL

/// Slots covered by a zone token (or a slot token, which maps to itself).
/// Zones intentionally use any-exposed/any-accessible semantics; actions that
/// need a specific hole must check that slot (or use resolve_nsfw_hole()).
/// NTF's BODY_ZONE_PRECISE_GROIN / BODY_ZONE_CHEST share the "groin"/"chest"
/// strings with NSFW_ZONE_GROIN / NSFW_ZONE_CHEST.
/datum/nsfw_body/proc/get_zone_slots(zone)
	var/list/slots = list()
	if(!zone)
		return slots
	var/canonical = resolve_nsfw_slot(zone)
	if(canonical)
		slots += canonical
		return slots
	switch(zone)
		if(NSFW_ZONE_GROIN)
			slots += list(NSFW_SLOT_PENIS, NSFW_SLOT_TESTICLES, NSFW_SLOT_VAGINA, NSFW_SLOT_WOMB, NSFW_SLOT_ANUS)
		if(NSFW_ZONE_CHEST)
			slots += list(NSFW_SLOT_BREASTS, NSFW_SLOT_NIPPLES)
		if(NSFW_ZONE_REAR)
			slots += list(NSFW_SLOT_BUTT, NSFW_SLOT_ANUS)
		if(NSFW_ZONE_BELLY)
			slots += NSFW_SLOT_BELLY
	return slots

/// TRUE when at least one present organ in the zone is exposed (clothing-level).
/datum/nsfw_body/proc/is_zone_exposed(zone)
	var/list/slots = get_zone_slots(zone)
	if(!length(slots))
		return FALSE
	for(var/slot in slots)
		var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
		if(organ && organ.present && organ.exposed)
			return TRUE
	return FALSE

/// TRUE when the actor can access at least one present+exposed organ in the zone.
/datum/nsfw_body/proc/is_zone_accessible(actor, zone)
	for(var/slot in get_zone_slots(zone))
		if(can_access_slot(actor, slot))
			return TRUE
	return FALSE

/datum/nsfw_body/proc/can_access_zone(actor, zone)
	return is_zone_accessible(actor, zone)

// ---------------------------------------------------------------------------
// Action-author convenience wrappers
// ---------------------------------------------------------------------------

/// Convenience actor/target slot check for actions holding a human target.
/proc/nsfw_can_access_slot(actor, target, slot)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_target = target
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	return body ? body.can_access_slot(actor, slot) : FALSE

/// Convenience actor/target zone check for actions holding a human target.
/proc/nsfw_can_access_zone(actor, target, zone)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_target = target
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	return body ? body.is_zone_accessible(actor, zone) : FALSE
