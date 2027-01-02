// /datum/nsfw_organ - lightweight adapter datum mirroring one NTF human
// genital/orifice onto the reference organ semantics.
//
// This is deliberately NOT an /obj/item/organ: NTF surgery, bodyparts and the
// reference body_storage/organs stack are out of scope for the Stage 2 adapter.
// Presence, size and penis state mirror the human vars; fluids are a simple
// reagent-type -> volume map because NTF has no per-organ reagent containers.
//
// Reference fields/semantics:
//   tmp/ref-rivermist/code/datums/sex/organs/*.dm
//   tmp/ref-rivermist/modular_rmh/code/modules/surgery/organs/filling_organ.dm

/datum/nsfw_organ
	/// Owning body adapter.
	var/datum/nsfw_body/body = null
	/// Canonical NSFW_SLOT_* token.
	var/slot = null
	var/organ_name = "organ"

	// --- Mirror metadata (setup per slot) ---
	var/size_var = null
	var/style_var = null
	var/state_var = null
	var/storage_var = null
	var/min_size = 0
	var/max_size = 0
	var/default_size = NSFW_DEFAULT_ORGAN_SIZE

	// --- Mirrored NTF state ---
	var/present = FALSE
	var/exposed = FALSE
	var/size = NSFW_DEFAULT_ORGAN_SIZE
	var/style = null
	var/state = null
	var/storage = null
	var/visual_signature = "0"

	// --- Fluids and wetness ---
	var/capacity = 0
	/// Normalised surface wetness 0..NSFW_WETNESS_MAX (reference vagina max_wetness).
	var/wetness = 0
	/// Reagent type path -> volume. Reagent datums are not instantiated here.
	var/list/fluids = list()
	var/produces_fluid = FALSE
	var/production_reagent = null
	/// Units per second at full production.
	var/production_rate = 0
	/// Vagina-style wetness production only runs while the owner is aroused.
	var/production_requires_arousal = FALSE
	/// Seed capacity units on first sync while present (reference startsfilled).
	var/starts_filled = FALSE
	var/seeded = FALSE

	// --- Pregnancy / egg fields (adapter-side; NTF has no organ pregnancy) ---
	/// Womb only: paired with a present vagina.
	var/fertile = FALSE
	var/pregnant = FALSE
	/// Conventional pregnancy stage 0..NSFW_PREGNANCY_MAX_STAGE.
	var/pregnancy_stage = 0
	var/egg_count = 0
	var/egg_capacity = 0
	var/egg_type = null

	// --- Penis metadata (reference fields where NTF has an equivalent) ---
	var/penis_type = NSFW_PENIS_TYPE_PLAIN
	var/penis_style = null
	var/functional = TRUE
	/// Reserved: NTF has no strapon organ; stage 3 toy items may set this.
	var/strapon = FALSE
	var/always_hard = FALSE
	var/erect_state = NSFW_ERECT_NONE
	var/sheath_type = NSFW_SHEATH_NONE

	// --- Belly metadata ---
	var/resting_size = NSFW_BELLY_SIZE_DEFAULT
	var/fullness_growth_steps = 0

/datum/nsfw_organ/New(datum/nsfw_body/owner_body, organ_slot)
	. = ..()
	body = owner_body
	slot = organ_slot
	setup_defaults()

/datum/nsfw_organ/Destroy()
	body = null
	fluids = null
	return ..()

/// Sets slot-specific defaults. Kept in one place so adding a slot is a single
/// edit here plus the slot order in nsfw_body.dm.
/datum/nsfw_organ/proc/setup_defaults()
	switch(slot)
		if(NSFW_SLOT_PENIS)
			organ_name = "penis"
			size_var = "cock_size"
			style_var = "cock"
			state_var = "cock_state"
			storage_var = "cock_storage"
			min_size = NSFW_PENIS_SIZE_MIN
			max_size = NSFW_PENIS_SIZE_MAX
			default_size = NSFW_PENIS_SIZE_DEFAULT
		if(NSFW_SLOT_TESTICLES)
			organ_name = "testicles"
			size_var = "testicles_size"
			style_var = "testicles"
			min_size = NSFW_TESTICLES_SIZE_MIN
			max_size = NSFW_TESTICLES_SIZE_MAX
			default_size = NSFW_TESTICLES_SIZE_DEFAULT
			produces_fluid = TRUE
			production_reagent = /datum/reagent/consumable/nutriment/cum
			production_rate = NSFW_TESTICLES_PRODUCTION_RATE
			starts_filled = TRUE
		if(NSFW_SLOT_VAGINA)
			organ_name = "vagina"
			style_var = "vagina"
			produces_fluid = TRUE
			production_reagent = /datum/reagent/consumable/nutriment/cum/girl
			production_rate = NSFW_VAGINA_PRODUCTION_RATE
			production_requires_arousal = TRUE
		if(NSFW_SLOT_WOMB)
			organ_name = "womb"
			egg_capacity = NSFW_WOMB_EGG_CAPACITY
		if(NSFW_SLOT_ANUS)
			organ_name = "anus"
			// No NTF style var; exposure is mapped through the butt/rear rule.
			style_var = null
		if(NSFW_SLOT_BUTT)
			organ_name = "butt"
			size_var = "ass_size"
			style_var = "ass"
			min_size = NSFW_ASS_SIZE_MIN
			max_size = NSFW_ASS_SIZE_MAX
			default_size = NSFW_ASS_SIZE_DEFAULT
		if(NSFW_SLOT_BREASTS)
			organ_name = "breasts"
			size_var = "boobs_size"
			style_var = "boobs"
			min_size = NSFW_BREASTS_SIZE_MIN
			max_size = NSFW_BREASTS_SIZE_MAX
			default_size = NSFW_BREASTS_SIZE_DEFAULT
			produces_fluid = TRUE
			production_reagent = /datum/reagent/consumable/milk/human
			production_rate = NSFW_BREASTS_PRODUCTION_RATE
			starts_filled = TRUE
		if(NSFW_SLOT_NIPPLES)
			organ_name = "nipples"
			// NTF has no per-nipple selection; the pair follows the breasts.
			style_var = null
		if(NSFW_SLOT_BELLY)
			organ_name = "belly"
			size_var = "belly_size"
			style_var = "belly"
			min_size = NSFW_BELLY_SIZE_MIN
			max_size = NSFW_BELLY_SIZE_MAX
			default_size = NSFW_BELLY_SIZE_DEFAULT
			resting_size = NSFW_BELLY_SIZE_DEFAULT

/// Human owner, or null once either side is gone.
/datum/nsfw_organ/proc/get_owner()
	if(!body)
		return null
	var/mob/living/carbon/human/human = body.owner
	if(!human || QDELETED(human))
		return null
	return human

// ---------------------------------------------------------------------------
// Mirroring from NTF human vars
// ---------------------------------------------------------------------------

/// Re-reads presence, style, size, state and exposure from the owning human.
/// Fluid/wetness/pregnancy fields are persistent and are not touched here.
/datum/nsfw_organ/proc/sync_from_owner()
	var/mob/living/carbon/human/human = get_owner()
	if(!human)
		present = FALSE
		exposed = FALSE
		if(slot == NSFW_SLOT_PENIS)
			functional = FALSE
		visual_signature = "0"
		return

	present = read_presence(human)
	style = read_style(human)
	size = read_size(human)
	state = read_state(human)
	storage = read_storage(human)

	if(slot == NSFW_SLOT_PENIS)
		read_penis_metadata(human)
	else if(slot == NSFW_SLOT_BELLY)
		// NTF renders the belly from belly_size; resting_size mirrors it.
		resting_size = size

	if(slot == NSFW_SLOT_WOMB)
		fertile = present

	capacity = read_capacity(human)
	exposed = present && body && body.is_slot_exposed(slot)

	if(!islist(fluids))
		fluids = list()

	visual_signature = get_visual_signature()

/// Presence semantics mirror the NTF sexcon anatomy helpers:
/// - penis/vagina/testicles/butt accept NTF's gender fallback.
/// - breasts/nipples/testicles require a selected organ.
/// - womb is paired with a present vagina (reference should_have_vagina_organ).
/// - anus uses the module anus presence model (auto follows the butt unless
///   independently toggled; see body/anus_exposure.dm).
/// - belly is present when NTF would render it or a bump size was set.
/datum/nsfw_organ/proc/read_presence(mob/living/carbon/human/human)
	if(!human)
		return FALSE
	switch(slot)
		if(NSFW_SLOT_PENIS)
			return human.sexcon_has_penis(FALSE)
		if(NSFW_SLOT_TESTICLES)
			return human.sexcon_has_testicles(FALSE)
		if(NSFW_SLOT_VAGINA)
			return human.sexcon_has_vagina(FALSE)
		if(NSFW_SLOT_WOMB)
			return human.sexcon_has_vagina(FALSE)
		if(NSFW_SLOT_BREASTS, NSFW_SLOT_NIPPLES)
			return human.sexcon_has_breasts(FALSE)
		if(NSFW_SLOT_ANUS)
			return human.sexcon_has_anus(FALSE)
		if(NSFW_SLOT_BUTT)
			return human.sexcon_has_ass(FALSE)
		if(NSFW_SLOT_BELLY)
			return !!human.belly || (isnum(human.belly_size) && human.belly_size > 0)
	return FALSE

/// Reads the slot's NTF style var, if it has one.
/datum/nsfw_organ/proc/read_style(mob/living/carbon/human/human)
	if(!human || !style_var)
		return null
	var/value = human.vars[style_var]
	return value

/// Reads the slot's NTF size var, clamped to mirror limits. Non-sizeable
/// organs have no NTF var and keep NSFW_DEFAULT_ORGAN_SIZE.
/datum/nsfw_organ/proc/read_size(mob/living/carbon/human/human)
	if(!human || !size_var)
		return default_size
	var/value = human.vars[size_var]
	if(!isnum(value))
		return default_size
	return clamp(round(value), min_size, max_size)

/// Reads the NTF state string (only the penis has one today).
/datum/nsfw_organ/proc/read_state(mob/living/carbon/human/human)
	if(!human || !state_var)
		return null
	if(slot != NSFW_SLOT_PENIS)
		return null
	return human.vars[state_var]

/// Reads the NTF storage string (only the penis has one today).
/datum/nsfw_organ/proc/read_storage(mob/living/carbon/human/human)
	if(!human || !storage_var)
		return null
	if(slot != NSFW_SLOT_PENIS)
		return null
	return human.vars[storage_var]

/// Copies reference penis type/sheath/erect semantics from the NTF style and
/// state strings. NTF style strings are mapped onto NSFW_PENIS_TYPE_* values.
/datum/nsfw_organ/proc/read_penis_metadata(mob/living/carbon/human/human)
	penis_style = style
	switch(style)
		if("knotted")
			penis_type = NSFW_PENIS_TYPE_KNOTTED
		if("flared")
			penis_type = NSFW_PENIS_TYPE_EQUINE
		if("tapered")
			penis_type = NSFW_PENIS_TYPE_TAPERED
		if("hemi")
			penis_type = NSFW_PENIS_TYPE_TAPERED_DOUBLE
		if("hemiknot")
			penis_type = NSFW_PENIS_TYPE_TAPERED_DOUBLE_KNOTTED
		if("barbknot")
			penis_type = NSFW_PENIS_TYPE_BARBED_KNOTTED
		if("tentacle")
			penis_type = NSFW_PENIS_TYPE_TENTACLE
		else
			penis_type = NSFW_PENIS_TYPE_PLAIN

	always_hard = !!(human && human.sexcon && human.sexcon.manual_arousal == SEX_MANUAL_AROUSAL_FULL)
	if(always_hard)
		erect_state = NSFW_ERECT_HARD
	else
		switch(state)
			if(COCK_STATE_ERECT)
				erect_state = NSFW_ERECT_HARD
			if(COCK_STATE_PARTIAL)
				erect_state = NSFW_ERECT_PARTIAL
			else
				erect_state = NSFW_ERECT_NONE

	switch(storage)
		if(COCK_STORAGE_SHEATH)
			sheath_type = NSFW_SHEATH_NORMAL
		if(COCK_STORAGE_SLIT)
			sheath_type = NSFW_SHEATH_SLIT
		else
			sheath_type = NSFW_SHEATH_NONE

	functional = present

/// Capacity mirrors reference filling organs using NTF's selected sizes.
/datum/nsfw_organ/proc/read_capacity(mob/living/carbon/human/human)
	switch(slot)
		if(NSFW_SLOT_VAGINA)
			return NSFW_VAGINA_CAPACITY
		if(NSFW_SLOT_ANUS)
			return NSFW_ANUS_CAPACITY
		if(NSFW_SLOT_WOMB)
			var/stage = clamp(pregnancy_stage, 0, NSFW_PREGNANCY_MAX_STAGE)
			var/factor = 1
			if(NSFW_PREGNANCY_MAX_STAGE > 0)
				factor = 1 - 0.5 * (stage / NSFW_PREGNANCY_MAX_STAGE)
			return round(NSFW_WOMB_CAPACITY * factor)
		if(NSFW_SLOT_BREASTS)
			return NSFW_BREASTS_STORAGE_PER_SIZE * (1 + clamp(size, NSFW_BREASTS_SIZE_MIN, NSFW_BREASTS_SIZE_MAX))
		if(NSFW_SLOT_TESTICLES)
			return NSFW_TESTICLES_STORAGE_PER_SIZE * (1 + clamp(size, NSFW_TESTICLES_SIZE_MIN, NSFW_TESTICLES_SIZE_MAX))
	return 0

/// Visual signature used by /datum/nsfw_body to avoid redundant update_genitals()
/// calls. Only NTF-rendered properties count: presence, style, size and (for the
/// penis) state/storage.
/datum/nsfw_organ/proc/get_visual_signature()
	if(!present)
		return "0"
	var/list/parts = list(slot, style || "", "[size]", state || "", storage || "")
	return parts.Join("|")

/// Seeds reference "starts filled" organs once when they become present. Called
/// during body sync, after capacity is refreshed.
/datum/nsfw_organ/proc/ensure_initial_fluids()
	if(!present || !starts_filled || !produces_fluid || !production_reagent || seeded)
		return FALSE
	seeded = TRUE
	if(length(fluids))
		return FALSE
	if(capacity <= 0)
		return FALSE
	return add_fluid(production_reagent, capacity) > 0

// ---------------------------------------------------------------------------
// Setters that write back to the human vars
// ---------------------------------------------------------------------------

/// Clamped NTF mirror setter; delegates so size/state writes share one sync path.
/datum/nsfw_organ/proc/set_size(new_size, update_visual = TRUE)
	if(!body)
		return null
	return body.set_nsfw_size(slot, new_size, update_visual)

/datum/nsfw_organ/proc/set_state(new_state, update_visual = TRUE)
	if(!body)
		return FALSE
	return body.set_nsfw_state(slot, new_state, update_visual)

/datum/nsfw_organ/proc/set_storage(new_storage, update_visual = TRUE)
	if(!body)
		return FALSE
	return body.set_nsfw_storage(slot, new_storage, update_visual)

/datum/nsfw_organ/proc/set_wetness(value)
	if(!isnum(value) || !present)
		return null
	wetness = clamp(value, 0, NSFW_WETNESS_MAX)
	return wetness

// ---------------------------------------------------------------------------
// Fluids (reagent type -> volume)
// ---------------------------------------------------------------------------

/// Total volume, or the volume of one reagent type.
/datum/nsfw_organ/proc/get_fluid_amount(reagent_type = null)
	if(!islist(fluids))
		return 0
	if(reagent_type)
		return fluids[reagent_type] || 0
	var/total = 0
	for(var/key in fluids)
		var/volume = fluids[key]
		if(isnum(volume))
			total += volume
	return total

/// Volume of this organ's own produced fluid (reference get_own_fluid_amount).
/datum/nsfw_organ/proc/get_own_fluid_amount()
	if(!production_reagent)
		return 0
	return get_fluid_amount(production_reagent)

/// Reagent types currently stored in this organ, in insertion order.
/datum/nsfw_organ/proc/get_fluid_types()
	var/list/types = list()
	if(!islist(fluids))
		return types
	for(var/key in fluids)
		if((fluids[key] || 0) > 0)
			types += key
	return types

/// Adds fluid, clamped to capacity by default. Returns the units added.
/datum/nsfw_organ/proc/add_fluid(reagent_type, amount, clamp_to_capacity = TRUE)
	if(!present || !reagent_type || !ispath(reagent_type, /datum/reagent))
		return 0
	if(!isnum(amount) || amount <= 0)
		return 0
	if(!islist(fluids))
		fluids = list()

	var/added = amount
	if(clamp_to_capacity)
		if(capacity <= 0)
			return 0
		var/space = capacity - get_fluid_amount()
		if(space <= 0)
			return 0
		added = min(amount, space)
	if(added <= 0)
		return 0

	fluids[reagent_type] = (fluids[reagent_type] || 0) + added
	return added

/// Removes up to amount of one reagent type. Returns units removed.
/datum/nsfw_organ/proc/remove_fluid(reagent_type, amount)
	if(!reagent_type || !ispath(reagent_type, /datum/reagent) || !islist(fluids))
		return 0
	if(!isnum(amount) || amount <= 0)
		return 0
	var/held = fluids[reagent_type] || 0
	if(held <= 0)
		return 0
	var/removed = min(amount, held)
	if(removed >= held)
		fluids -= reagent_type
	else
		fluids[reagent_type] = held - removed
	return removed

/// Clears one reagent type or all stored fluid. Returns units removed.
/datum/nsfw_organ/proc/clear_fluids(reagent_type = null)
	if(!islist(fluids))
		return 0
	if(reagent_type)
		return remove_fluid(reagent_type, fluids[reagent_type] || 0)
	var/removed = get_fluid_amount()
	fluids = list()
	return removed

// ---------------------------------------------------------------------------
// Production and arousal-driven wetness target
// ---------------------------------------------------------------------------

/// 0..1 fraction between the visible-arousal floor and the NTF climax threshold.
/datum/nsfw_organ/proc/get_arousal_fraction()
	var/mob/living/carbon/human/human = get_owner()
	if(!human || !human.sexcon)
		return 0
	var/span = ACTIVE_EJAC_THRESHOLD - NSFW_WETNESS_AROUSAL_MIN
	if(span <= 0)
		return 0
	return clamp((human.sexcon.arousal - NSFW_WETNESS_AROUSAL_MIN) / span, 0, 1)

/// Reference get_wetness_target: 0 at visible arousal, NSFW_WETNESS_MAX at the
/// climax threshold. Only the vagina maps arousal to wetness today.
/datum/nsfw_organ/proc/get_wetness_target()
	if(slot != NSFW_SLOT_VAGINA)
		return 0
	return NSFW_WETNESS_MAX * get_arousal_fraction()

/// Produces fluid for the given elapsed seconds. No automatic ticker is
/// registered module-only; Stage 3 storage/object code can call this from its
/// own loop. Returns units added.
/datum/nsfw_organ/proc/produce_fluid(seconds)
	if(!present || !produces_fluid || !production_reagent)
		return 0
	if(!isnum(seconds) || seconds <= 0)
		return 0
	var/multiplier = 1
	if(production_requires_arousal)
		multiplier = get_arousal_fraction()
		if(multiplier <= 0)
			return 0
	var/amount = production_rate * multiplier * seconds
	if(amount <= 0)
		return 0
	return add_fluid(production_reagent, amount)

// ---------------------------------------------------------------------------
// Pregnancy / egg / belly-bump fields
// ---------------------------------------------------------------------------

/datum/nsfw_organ/proc/is_fertile()
	return present && fertile

/datum/nsfw_organ/proc/is_pregnant()
	return present && pregnant

/// Sets the conventional pregnancy stage (womb). Mirrored to the belly bump; the
/// NTF belly overlay has no pregnancy sprites, so no human var is written.
/datum/nsfw_organ/proc/set_pregnancy_stage(stage)
	if(!isnum(stage))
		return pregnancy_stage
	pregnancy_stage = clamp(round(stage), 0, NSFW_PREGNANCY_MAX_STAGE)
	pregnant = pregnancy_stage > 0
	return pregnancy_stage

/datum/nsfw_organ/proc/clear_pregnancy()
	pregnant = FALSE
	pregnancy_stage = 0
	return TRUE

/// Adds eggs up to egg_capacity (womb defaults to NSFW_WOMB_EGG_CAPACITY).
/datum/nsfw_organ/proc/add_egg(amount = 1)
	if(!isnum(amount) || amount <= 0)
		return egg_count
	if(egg_capacity <= 0)
		return egg_count
	egg_count = clamp(egg_count + round(amount), 0, egg_capacity)
	return egg_count

/datum/nsfw_organ/proc/remove_egg(amount = 1)
	if(!isnum(amount) || amount <= 0)
		return 0
	var/removed = min(egg_count, round(amount))
	egg_count -= removed
	return removed

/// Reference belly bump: larger of stuffing and pregnancy, on the preg_N scale.
/datum/nsfw_organ/proc/get_bump_level()
	return max(fullness_growth_steps, pregnancy_stage)

/datum/nsfw_organ/proc/set_fullness_growth_steps(steps)
	if(!isnum(steps))
		return fullness_growth_steps
	fullness_growth_steps = clamp(round(steps), 0, NSFW_BELLY_BUMP_MAX)
	return fullness_growth_steps
