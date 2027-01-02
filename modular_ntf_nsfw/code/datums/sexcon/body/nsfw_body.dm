// /datum/nsfw_body - Stage 2 module-only body adapter over NTF's existing human
// genital vars and sexcon exposure helpers.
//
// It lazily mirrors the human's genitals into /datum/nsfw_organ datums and adds
// fluids/wetness, size/state write-back, and cleanup. It does not touch NTF
// surgery, bodyparts, organs, or the reference body_storage stack.
//
// Reference: tmp/ref-rivermist/code/datums/sex/organs/*.dm
// NTF sources: modular_ntf_nsfw/code/_DEFINES/nsfw_types.dm,
//   code/datums/genital_menu.dm, code/datums/sexcon/sex_action.dm,
//   code/modules/mob/living/carbon/human/update_icons.dm

/mob/living/carbon/human
	/// Lazily-created Stage 2 body adapter. Use get_nsfw_body().
	var/datum/nsfw_body/nsfw_body = null

/// Returns (creating on first use) this human's body adapter. Non-human mobs do
/// not have the NTF human genital vars, so the adapter is human-only.
/mob/living/carbon/human/proc/get_nsfw_body()
	if(QDELETED(src))
		return null
	if(QDELETED(nsfw_body))
		nsfw_body = null
	if(!nsfw_body)
		nsfw_body = new /datum/nsfw_body(src)
	return nsfw_body

/datum/nsfw_body
	/// Owning human.
	var/mob/living/carbon/human/owner = null
	/// Canonical NSFW_SLOT_* -> /datum/nsfw_organ.
	var/list/organs = list()
	/// TRUE after the first sync establishes a visual baseline.
	var/initialized = FALSE
	/// Visual signature at the last adapter-triggered/baselined update_genitals().
	var/last_visual_signature = ""
	/// Diagnostic counter: how many times this adapter called update_genitals().
	var/visual_update_count = 0

/datum/nsfw_body/New(mob/living/carbon/human/new_owner)
	. = ..()
	owner = new_owner
	organs = list()
	build_organs()
	if(owner)
		RegisterSignal(owner, COMSIG_QDELETING, PROC_REF(on_owner_qdel))
		sync(FALSE)

/datum/nsfw_body/Destroy()
	if(owner)
		// If the owner is being qdeleted we are inside its COMSIG_QDELETING
		// dispatch; do not mutate the signal list mid-dispatch.
		if(!QDELETED(owner))
			UnregisterSignal(owner, COMSIG_QDELETING)
		if(owner.nsfw_body == src)
			owner.nsfw_body = null
	owner = null
	for(var/slot in organs)
		var/datum/nsfw_organ/organ = organs[slot]
		if(organ)
			organ.body = null
			qdel(organ)
	organs = list()
	return ..()

/// Owner deletion: drop the adapter (and its organ datums) with the human.
/datum/nsfw_body/proc/on_owner_qdel(datum/source, force)
	SIGNAL_HANDLER
	if(!QDELETED(src))
		qdel(src)

/datum/nsfw_body/proc/get_owner()
	if(!owner || QDELETED(owner))
		return null
	return owner

/// Builds the full slot set in a stable order (used for signatures and totals).
/datum/nsfw_body/proc/build_organs()
	var/static/list/slot_order = list(
		NSFW_SLOT_PENIS,
		NSFW_SLOT_TESTICLES,
		NSFW_SLOT_VAGINA,
		NSFW_SLOT_WOMB,
		NSFW_SLOT_ANUS,
		NSFW_SLOT_BUTT,
		NSFW_SLOT_BREASTS,
		NSFW_SLOT_NIPPLES,
		NSFW_SLOT_BELLY,
	)
	for(var/slot in slot_order)
		if(!organs[slot])
			organs[slot] = new /datum/nsfw_organ(src, slot)

/// Re-reads every organ from the human. A visual refresh is only triggered when
/// an NTF-rendered property (presence/style/size/penis state) changed since the
/// last rendered signature, never for fluid, wetness, exposure or pregnancy
/// fields. Returns TRUE when update_genitals() was called (or deferred to an
/// in-progress bulk body update).
/datum/nsfw_body/proc/sync(update_visual = TRUE)
	var/mob/living/carbon/human/human = get_owner()
	if(!human)
		return FALSE
	if(!length(organs))
		build_organs()

	var/was_initialized = initialized

	for(var/slot in organs)
		var/datum/nsfw_organ/organ = organs[slot]
		if(organ)
			organ.sync_from_owner()

	// The belly bump mirrors the paired womb's pregnancy stage (reference
	// belly_fullness component); NTF renders no bump sprites, so this is not a
	// visual change.
	var/datum/nsfw_organ/womb = organs[NSFW_SLOT_WOMB]
	var/datum/nsfw_organ/belly = organs[NSFW_SLOT_BELLY]
	if(belly)
		belly.pregnancy_stage = (womb && womb.present) ? womb.pregnancy_stage : 0

	for(var/slot in organs)
		var/datum/nsfw_organ/organ = organs[slot]
		if(organ)
			organ.ensure_initial_fluids()

	var/new_signature = get_visual_signature()
	if(!was_initialized)
		initialized = TRUE
		last_visual_signature = new_signature
		return FALSE

	if(new_signature == last_visual_signature)
		return FALSE
	if(!update_visual)
		// Keep the old rendered signature so a later sync(TRUE) still renders.
		return FALSE

	var/rendered = trigger_visual_update()
	if(rendered)
		last_visual_signature = new_signature
	return rendered

/// Calls update_genitals() only when the mirror says the NTF overlay is stale.
/// During NTF's own bulk clothing/body update the refresh is deferred to that
/// update (update_body() calls update_genitals() afterwards).
/datum/nsfw_body/proc/trigger_visual_update()
	var/mob/living/carbon/human/human = get_owner()
	if(!human)
		return FALSE
	if(human.ntf_suppress_genital_refresh)
		return TRUE
	human.update_genitals(FALSE)
	visual_update_count++
	return TRUE

/// Stable signature of every organ's NTF-rendered properties.
/datum/nsfw_body/proc/get_visual_signature()
	var/list/parts = list()
	for(var/slot in organs)
		var/datum/nsfw_organ/organ = organs[slot]
		parts += organ ? organ.visual_signature : "0"
	return parts.Join("|")

// ---------------------------------------------------------------------------
// Organ / mirror accessors
// ---------------------------------------------------------------------------

/// Returns (and syncs) the organ datum for a slot token. Unknown tokens return
/// null. Use NSFW_SLOT_* or resolve_nsfw_slot() aliases.
/datum/nsfw_body/proc/get_nsfw_organ(slot)
	var/canonical = resolve_nsfw_slot(slot)
	if(!canonical)
		return null
	if(!length(organs))
		build_organs()
	sync(TRUE)
	return organs[canonical]

/// TRUE when the organ is present per NTF's anatomy rules.
/datum/nsfw_body/proc/has_nsfw_slot(slot)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	return organ ? organ.present : FALSE

/// TRUE when this organ both exists and its location is reachable through NTF's
/// exposure rules (clothing/underwear/armor/allow_reach_under_armor/stored cock).
/datum/nsfw_body/proc/get_nsfw_exposure(slot)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return FALSE
	return organ.exposed

/// Mirrored organ size (clamped NTF var, or NSFW_DEFAULT_ORGAN_SIZE).
/datum/nsfw_body/proc/get_nsfw_size(slot)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	return organ ? organ.size : 0

/// Mirrored NTF state string (penis cock_state); null for other slots.
/datum/nsfw_body/proc/get_nsfw_state(slot)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	return organ ? organ.state : null

/// Returns a copy of all canonical slots tracked by the adapter.
/datum/nsfw_body/proc/get_nsfw_slot_list()
	if(!length(organs))
		build_organs()
	return organs.Copy()

// ---------------------------------------------------------------------------
// Write-back setters (human var + selective visual refresh)
// ---------------------------------------------------------------------------

/// Writes a clamped size back to the NTF var (cock_size, boobs_size, ass_size,
/// belly_size, testicles_size) and syncs. Non-sizeable slots are unchanged.
/// Returns the mirrored size, or null for an invalid slot/value.
/datum/nsfw_body/proc/set_nsfw_size(slot, new_size, update_visual = TRUE)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !isnum(new_size))
		return null
	if(!organ.size_var)
		return organ.size
	var/mob/living/carbon/human/human = get_owner()
	if(!human)
		return null

	var/clamped = clamp(round(new_size), organ.min_size, organ.max_size)
	if(human.vars[organ.size_var] == clamped)
		return organ.size
	human.vars[organ.size_var] = clamped
	sync(update_visual)
	return organ.size

/// Validates and writes human.cock_state (stored / flaccid / partial / erect).
/// Stored or partial states require a cock_storage style that supports storage.
/datum/nsfw_body/proc/set_nsfw_state(slot, new_state, update_visual = TRUE)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || organ.slot != NSFW_SLOT_PENIS)
		return FALSE
	var/mob/living/carbon/human/human = get_owner()
	if(!human)
		return FALSE
	if(!(new_state in list(COCK_STATE_STORED, COCK_STATE_FLACCID, COCK_STATE_PARTIAL, COCK_STATE_ERECT)))
		return FALSE
	if((new_state in list(COCK_STATE_STORED, COCK_STATE_PARTIAL)) && !human.cock_storage)
		return FALSE
	if(human.cock_state == new_state)
		return TRUE
	human.cock_state = new_state
	sync(update_visual)
	return TRUE

/// Validates and writes human.cock_storage (null / sheath / slit). Clearing
/// storage also returns a stored/partial cock to flaccid, as the genital menu does.
/datum/nsfw_body/proc/set_nsfw_storage(slot, new_storage, update_visual = TRUE)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || organ.slot != NSFW_SLOT_PENIS)
		return FALSE
	var/mob/living/carbon/human/human = get_owner()
	if(!human)
		return FALSE
	if(new_storage && !(new_storage in list(COCK_STORAGE_SHEATH, COCK_STORAGE_SLIT)))
		return FALSE
	if(new_storage && !cock_style_supports_storage(human.cock))
		return FALSE
	if(human.cock_storage == new_storage)
		return TRUE
	human.cock_storage = new_storage
	if(!new_storage && (human.cock_state in list(COCK_STATE_STORED, COCK_STATE_PARTIAL)))
		human.cock_state = COCK_STATE_FLACCID
	sync(update_visual)
	return TRUE

// ---------------------------------------------------------------------------
// Fluids (reagent type -> volume map; NTF reagent paths are used as keys)
// ---------------------------------------------------------------------------

/// Total fluid volume, or volume of one reagent type. A null slot sums every
/// present organ. Returns 0 for absent/unknown organs.
/datum/nsfw_body/proc/get_nsfw_fluid(slot, reagent_type = null)
	if(!slot)
		sync(FALSE)
		var/total = 0
		for(var/key in organs)
			var/datum/nsfw_organ/organ = organs[key]
			if(organ && organ.present)
				total += organ.get_fluid_amount(reagent_type)
		return total
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return 0
	return organ.get_fluid_amount(reagent_type)

/// This organ's own produced fluid (cum for testicles, girlcum for vagina,
/// human milk for breasts), mirroring reference get_own_fluid_amount().
/datum/nsfw_body/proc/get_nsfw_own_fluid(slot)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return 0
	return organ.get_own_fluid_amount()

/// Reagent paths currently held by a slot (or all present organs if null).
/datum/nsfw_body/proc/get_nsfw_fluid_types(slot)
	var/list/types = list()
	if(!slot)
		sync(FALSE)
		for(var/key in organs)
			var/datum/nsfw_organ/organ = organs[key]
			if(organ && organ.present)
				for(var/reagent_type in organ.get_fluid_types())
					if(!(reagent_type in types))
						types += reagent_type
		return types
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return types
	return organ.get_fluid_types()

/// Adds fluid up to capacity (unless clamp_to_capacity is FALSE). Returns units
/// actually added. Requires a present organ and a /datum/reagent type path.
/datum/nsfw_body/proc/add_nsfw_fluid(slot, reagent_type, amount, clamp_to_capacity = TRUE)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return 0
	return organ.add_fluid(reagent_type, amount, clamp_to_capacity)

/// Removes up to amount of one reagent type. Returns units removed.
/datum/nsfw_body/proc/remove_nsfw_fluid(slot, reagent_type, amount)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return 0
	return organ.remove_fluid(reagent_type, amount)

/// Clears one reagent type (or all fluid when null). Returns units removed.
/datum/nsfw_body/proc/clear_nsfw_fluids(slot, reagent_type = null)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return 0
	return organ.clear_fluids(reagent_type)

/// Moves fluid from this body's from_slot into target_body's target_slot.
/// target_body defaults to this body. target_slot defaults to from_slot for
/// cross-body transfers; same-body transfers must name a different target_slot
/// (use transfer_nsfw_fluid_to_slot() for the convenient same-body form).
/// Returns the units actually moved; never loses fluid if the destination fills.
/datum/nsfw_body/proc/transfer_nsfw_fluid(from_slot, reagent_type, amount, target_body = null, target_slot = null)
	if(!reagent_type || !ispath(reagent_type, /datum/reagent))
		return 0
	if(!isnum(amount) || amount <= 0)
		return 0

	var/datum/nsfw_body/to_body
	if(target_body)
		if(!istype(target_body, /datum/nsfw_body))
			return 0
		to_body = target_body
	else
		to_body = src
	if(QDELETED(to_body))
		return 0

	var/from_canonical = resolve_nsfw_slot(from_slot)
	if(!from_canonical)
		return 0
	var/to_canonical = target_slot ? resolve_nsfw_slot(target_slot) : (to_body == src ? null : from_canonical)
	if(!to_canonical)
		return 0
	if(to_body == src && from_canonical == to_canonical)
		return 0

	var/datum/nsfw_organ/from_organ = get_nsfw_organ(from_canonical)
	var/datum/nsfw_organ/to_organ = to_body.get_nsfw_organ(to_canonical)
	if(!from_organ || !from_organ.present || !to_organ || !to_organ.present)
		return 0

	var/held = from_organ.get_fluid_amount(reagent_type)
	if(held <= 0)
		return 0
	if(to_organ.capacity <= 0)
		return 0
	var/space = to_organ.capacity - to_organ.get_fluid_amount()
	if(space <= 0)
		return 0

	var/moved = min(amount, min(held, space))
	if(moved <= 0)
		return 0
	var/added = to_organ.add_fluid(reagent_type, moved)
	if(added <= 0)
		return 0
	var/removed = from_organ.remove_fluid(reagent_type, added)
	if(removed < added)
		to_organ.remove_fluid(reagent_type, added - removed)
	return removed

/// Same-body convenience wrapper: moves fluid from one slot to another.
/datum/nsfw_body/proc/transfer_nsfw_fluid_to_slot(from_slot, to_slot, reagent_type, amount)
	return transfer_nsfw_fluid(from_slot, reagent_type, amount, null, to_slot)

/// Runs fluid production for all present organs for `seconds`. The adapter does
/// not register an automatic ticker; Stage 3/leech/object code can call this.
/datum/nsfw_body/proc/process_nsfw_fluids(seconds)
	if(!isnum(seconds) || seconds <= 0)
		return 0
	sync(FALSE)
	var/total = 0
	for(var/slot in organs)
		var/datum/nsfw_organ/organ = organs[slot]
		if(organ)
			total += organ.produce_fluid(seconds)
	return total

// ---------------------------------------------------------------------------
// Wetness (normalised 0..NSFW_WETNESS_MAX)
// ---------------------------------------------------------------------------

/datum/nsfw_body/proc/get_nsfw_wetness(slot)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return 0
	return organ.wetness

/// Clamps and stores wetness on a present organ. Returns the new value, or null
/// when the slot is invalid/absent or value is not a number.
/datum/nsfw_body/proc/set_nsfw_wetness(slot, value)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	if(!organ)
		return null
	return organ.set_wetness(value)

/// Reference arousal-driven wetness target for the vagina (0..6).
/datum/nsfw_body/proc/get_nsfw_wetness_target(slot = NSFW_SLOT_VAGINA)
	var/datum/nsfw_organ/organ = get_nsfw_organ(slot)
	return organ ? organ.get_wetness_target() : 0
