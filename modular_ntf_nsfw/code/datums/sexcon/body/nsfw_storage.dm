// Simplified module-only body/hole item storage for the Stage 3 port.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\components\hole_storage\hole_storage.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\components\hole_storage\subtypes\*.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\{object,hole_storage}\*.dm
//
// NTF has no reference /obj/item/organ genitals, body_storage signal stack or
// per-organ reagent holders. This file provides a deliberately simplified
// adapter:
//   - one /datum/nsfw_hole_storage per human + NSFW_SLOT_* (vagina, anus,
//     breasts), lazily created through /datum/nsfw_body;
//   - outer/inner/deep layers with simple count/bulk caps that scale with the
//     mirrored organ size;
//   - item fit checks based on NTF w_class plus reagent volume, with an
//     optional force override (the old "push it in anyway" behaviour);
//   - items are held in nullspace while stored (like reference organ contents),
//     dropped to the owner's turf on death/deletion, and removed when qdeleted;
//   - fluid expelling/draining and wetness use the Stage 2 organ fluid map.
//
// No base inventory, surgery, bodypart or reference body_storage internals are
// touched. Extension type blocks live here so the committed body adapter files
// stay unchanged.

// --- Storage layers ---------------------------------------------------------
#define NSFW_STORAGE_LAYER_OUTER "outer"
#define NSFW_STORAGE_LAYER_INNER "inner"
#define NSFW_STORAGE_LAYER_DEEP "deep"

// --- Fit / insertion feedback codes ----------------------------------------
#define NSFW_STORAGE_FIT_OK 1
#define NSFW_STORAGE_FIT_ALMOST_FULL 2
#define NSFW_STORAGE_FIT_OK_FORCE 3
#define NSFW_STORAGE_FIT_TRY_FORCE 4
#define NSFW_STORAGE_FIT_STUFFED 5
#define NSFW_STORAGE_FIT_BLOCKED 6
#define NSFW_STORAGE_FIT_TOO_BIG 7
#define NSFW_STORAGE_FIT_NO_ORGAN 8

// --- Action operation tokens (used by sex_actions/ported/storage) ----------
#define NSFW_STORAGE_OP_STUFF "stuff"
#define NSFW_STORAGE_OP_EMPTY "empty"
#define NSFW_STORAGE_OP_DEEP_EMPTY "deep_empty"
#define NSFW_STORAGE_OP_EXPEL "expel"
#define NSFW_STORAGE_OP_TOY_SELF "toy_self"
#define NSFW_STORAGE_OP_TOY_OTHER "toy_other"
#define NSFW_STORAGE_OP_COLLECT "collect"

// --- Simplified limits ------------------------------------------------------
#define NSFW_STORAGE_MAX_INSERT_BULK 10
#define NSFW_STORAGE_OUTER_COUNT 1
#define NSFW_STORAGE_INNER_COUNT 6
#define NSFW_STORAGE_DEEP_COUNT 12
#define NSFW_STORAGE_MIN_FLUID 0.01
#define NSFW_STORAGE_EXPEL_PORTION_SHARE 0.4
#define NSFW_STORAGE_EXPEL_MIN_PORTION 5
#define NSFW_STORAGE_EXPEL_STAMINA_COST 3

// ---------------------------------------------------------------------------
// Item extension hooks (new type block; no base item edits)
// ---------------------------------------------------------------------------

/// Items that must never be pushed into a body hole. Mirrors the reference
/// action checks plus NTF's obvious hazards. Future toy/reagent items can
/// override this or can_enter_nsfw_storage_layer().
/obj/item/proc/is_nsfw_storage_forbidden()
	if(QDELETED(src))
		return TRUE
	if(anchored)
		return TRUE
	if(item_flags & ITEM_ABSTRACT)
		return TRUE
	if(istype(src, /obj/item/weapon) || istype(src, /obj/item/ammo_casing) || istype(src, /obj/item/explosive))
		return TRUE
	return FALSE

/// Whether this item may enter a given storage layer. Default follows the
/// reference action rule: nothing bigger than WEIGHT_CLASS_NORMAL, and nothing
/// forbidden. Layer-specific toy overrides can narrow this later.
/obj/item/proc/can_enter_nsfw_storage_layer(layer)
	if(QDELETED(src))
		return FALSE
	if(is_nsfw_storage_forbidden())
		return FALSE
	if(w_class > WEIGHT_CLASS_NORMAL)
		return FALSE
	return TRUE

/// Simplified bulk: NTF weight class plus reagent volume (1 bulk per 20u).
/// A normal-weight 60u beaker is bulk 5; a normal toy is bulk 3.
/obj/item/proc/get_nsfw_storage_bulk()
	var/bulk = clamp(w_class || WEIGHT_CLASS_NORMAL, 1, WEIGHT_CLASS_GIGANTIC)
	if(reagents && reagents.total_volume > 0)
		bulk += ceil(reagents.total_volume / 20)
	return bulk

// ---------------------------------------------------------------------------
// Shared helpers
// ---------------------------------------------------------------------------

/// TRUE when [candidate] is an open/refillable reagent container with room.
/// Reference equivalent: can_collect_into() in expel_foreign_fluids.dm.
/proc/nsfw_can_collect_into(obj/item/candidate)
	if(!istype(candidate, /obj/item/reagent_containers))
		return FALSE
	if(!candidate.reagents)
		return FALSE
	if(!candidate.is_refillable())
		return FALSE
	return candidate.reagents.total_volume < candidate.reagents.maximum_volume

/// First usable bucket on the turf (reference get_bucket_beneath_target).
/proc/nsfw_get_ground_bucket(turf/spill_turf, obj/item/reagent_containers/excluded = null)
	if(!isturf(spill_turf))
		return null
	for(var/obj/item/reagent_containers/glass/bucket/ground_bucket as anything in spill_turf)
		if(ground_bucket == excluded)
			continue
		if(nsfw_can_collect_into(ground_bucket))
			return ground_bucket
	return null

/// TRUE when [candidate] is a sensible "toy" for the object actions: same
/// WEIGHT_CLASS_NORMAL rule as the reference get_sextoy_in_hand(), plus the
/// module's forbidden-item safety filter.
/proc/nsfw_is_stuffable_item(obj/item/candidate)
	if(QDELETED(candidate))
		return FALSE
	if(!candidate.can_enter_nsfw_storage_layer(NSFW_STORAGE_LAYER_INNER))
		return FALSE
	return TRUE

// ---------------------------------------------------------------------------
// Body extension: lazy per-slot storage
// ---------------------------------------------------------------------------

/datum/nsfw_body
	/// Canonical NSFW_SLOT_* -> /datum/nsfw_hole_storage.
	var/list/nsfw_hole_storages = list()

/// Returns an already-created storage for [slot], or null. Never creates.
/datum/nsfw_body/proc/peek_nsfw_storage(slot)
	var/canonical = resolve_nsfw_slot(slot)
	if(!canonical || !islist(nsfw_hole_storages))
		return null
	var/datum/nsfw_hole_storage/storage = nsfw_hole_storages[canonical]
	if(QDELETED(storage))
		nsfw_hole_storages -= canonical
		return null
	return storage

/// Returns (creating on first use) the storage for [slot]. Unsupported slots
/// (anything other than vagina, anus or breasts) return null.
/datum/nsfw_body/proc/get_nsfw_storage(slot)
	var/canonical = resolve_nsfw_slot(slot)
	if(!canonical)
		return null
	var/datum/nsfw_hole_storage/existing = peek_nsfw_storage(canonical)
	if(existing)
		return existing
	if(!islist(nsfw_hole_storages))
		nsfw_hole_storages = list()
	var/datum/nsfw_hole_storage/new_storage = new /datum/nsfw_hole_storage(src, canonical)
	if(!new_storage.supported)
		qdel(new_storage)
		return null
	nsfw_hole_storages[canonical] = new_storage
	return new_storage

/datum/nsfw_body/proc/has_nsfw_storage(slot)
	return peek_nsfw_storage(slot) != null

/// Drops every stored item from every slot to [target_turf] (or the owner's
/// current turf). Returns the number of items dropped. Does not delete the
/// storage datums, so they can still be used after a revive.
/datum/nsfw_body/proc/drop_all_nsfw_storages(turf/target_turf = null)
	var/dropped = 0
	if(!islist(nsfw_hole_storages))
		return 0
	var/turf/fallback_turf = target_turf || get_turf(owner)
	for(var/canonical in nsfw_hole_storages.Copy())
		var/datum/nsfw_hole_storage/storage = nsfw_hole_storages[canonical]
		if(QDELETED(storage))
			nsfw_hole_storages -= canonical
			continue
		dropped += storage.drop_all_to_turf(fallback_turf)
	return dropped

// ---------------------------------------------------------------------------
// Per-slot storage datum
// ---------------------------------------------------------------------------

/datum/nsfw_hole_storage
	/// Owning body adapter.
	var/datum/nsfw_body/body = null
	/// Canonical NSFW_SLOT_* token.
	var/slot = null
	/// Player-facing short name ("pussy", "ass", "cleavage").
	var/storage_name = "hole"
	/// FALSE when this slot is not supported.
	var/supported = FALSE
	/// Last turf the owner was on when we stored/dropped something. Used as a
	/// fallback while the owner is being deleted.
	var/turf/last_turf = null

	/// layer -> list of /obj/item (in insertion order).
	var/list/layers = list()
	/// layer -> TRUE/FALSE.
	var/list/available_layers = list()
	/// layer -> max item count.
	var/list/layer_max_count = list()
	/// layer -> base bulk cap before organ-size scaling.
	var/list/layer_base_bulk = list()
	/// layer -> effective max bulk (after organ-size scaling).
	var/list/layer_max_bulk = list()
	/// layer -> cached current bulk (diagnostics; get_layer_bulk recomputes).
	var/list/layer_cur_bulk = list()
	/// Flat maximum bulk allowed for a single inserted item.
	var/max_insert_bulk = NSFW_STORAGE_MAX_INSERT_BULK

/datum/nsfw_hole_storage/New(datum/nsfw_body/new_body, storage_slot)
	. = ..()
	body = new_body
	slot = resolve_nsfw_slot(storage_slot) || storage_slot
	layers = list()
	available_layers = list()
	layer_max_count = list()
	layer_base_bulk = list()
	layer_max_bulk = list()
	layer_cur_bulk = list()
	supported = setup_config()
	if(!supported)
		return
	var/mob/living/carbon/human/owner = body?.get_owner()
	if(owner)
		last_turf = get_turf(owner)
		RegisterSignal(owner, COMSIG_MOB_DEATH, PROC_REF(on_owner_death))
		RegisterSignal(owner, COMSIG_QDELETING, PROC_REF(on_owner_qdel))
	if(body)
		RegisterSignal(body, COMSIG_QDELETING, PROC_REF(on_body_qdel))

/datum/nsfw_hole_storage/Destroy()
	if(body)
		if(!QDELETED(body))
			UnregisterSignal(body, COMSIG_QDELETING)
			if(islist(body.nsfw_hole_storages) && body.nsfw_hole_storages[slot] == src)
				body.nsfw_hole_storages -= slot
		var/mob/living/carbon/human/owner = body.get_owner()
		if(owner)
			UnregisterSignal(owner, list(COMSIG_MOB_DEATH, COMSIG_QDELETING))
	body = null
	layers = null
	available_layers = null
	layer_max_count = null
	layer_base_bulk = null
	layer_max_bulk = null
	layer_cur_bulk = null
	return ..()

/// Returns the owning body adapter, or null once either side is gone.
/datum/nsfw_hole_storage/proc/get_body()
	if(!body || QDELETED(body))
		return null
	return body

/// Returns the owning human, or null.
/datum/nsfw_hole_storage/proc/get_owner()
	var/datum/nsfw_body/owner_body = get_body()
	return owner_body ? owner_body.get_owner() : null

// ---------------------------------------------------------------------------
// Layer configuration
// ---------------------------------------------------------------------------

/// Creates the layer maps and slot-specific limits. Returns FALSE for slots
/// that do not support item storage.
/datum/nsfw_hole_storage/proc/setup_config()
	layers = list(
		NSFW_STORAGE_LAYER_OUTER = list(),
		NSFW_STORAGE_LAYER_INNER = list(),
		NSFW_STORAGE_LAYER_DEEP = list(),
	)
	available_layers = list(
		NSFW_STORAGE_LAYER_OUTER = FALSE,
		NSFW_STORAGE_LAYER_INNER = FALSE,
		NSFW_STORAGE_LAYER_DEEP = FALSE,
	)
	layer_max_count = list(
		NSFW_STORAGE_LAYER_OUTER = NSFW_STORAGE_OUTER_COUNT,
		NSFW_STORAGE_LAYER_INNER = NSFW_STORAGE_INNER_COUNT,
		NSFW_STORAGE_LAYER_DEEP = NSFW_STORAGE_DEEP_COUNT,
	)
	layer_base_bulk = list(
		NSFW_STORAGE_LAYER_OUTER = 12,
		NSFW_STORAGE_LAYER_INNER = 8,
		NSFW_STORAGE_LAYER_DEEP = 15,
	)
	layer_max_bulk = list(
		NSFW_STORAGE_LAYER_OUTER = 12,
		NSFW_STORAGE_LAYER_INNER = 8,
		NSFW_STORAGE_LAYER_DEEP = 15,
	)
	layer_cur_bulk = list(
		NSFW_STORAGE_LAYER_OUTER = 0,
		NSFW_STORAGE_LAYER_INNER = 0,
		NSFW_STORAGE_LAYER_DEEP = 0,
	)
	switch(slot)
		if(NSFW_SLOT_VAGINA)
			storage_name = "pussy"
			available_layers[NSFW_STORAGE_LAYER_OUTER] = TRUE
			available_layers[NSFW_STORAGE_LAYER_INNER] = TRUE
			available_layers[NSFW_STORAGE_LAYER_DEEP] = TRUE
			layer_base_bulk[NSFW_STORAGE_LAYER_OUTER] = 12
			layer_base_bulk[NSFW_STORAGE_LAYER_INNER] = 8
			layer_base_bulk[NSFW_STORAGE_LAYER_DEEP] = 15
		if(NSFW_SLOT_ANUS)
			storage_name = "ass"
			available_layers[NSFW_STORAGE_LAYER_OUTER] = TRUE
			available_layers[NSFW_STORAGE_LAYER_INNER] = TRUE
			available_layers[NSFW_STORAGE_LAYER_DEEP] = TRUE
			layer_base_bulk[NSFW_STORAGE_LAYER_OUTER] = 12
			layer_base_bulk[NSFW_STORAGE_LAYER_INNER] = 8
			layer_base_bulk[NSFW_STORAGE_LAYER_DEEP] = 12
		if(NSFW_SLOT_BREASTS)
			storage_name = "cleavage"
			available_layers[NSFW_STORAGE_LAYER_OUTER] = TRUE
			available_layers[NSFW_STORAGE_LAYER_INNER] = TRUE
			layer_base_bulk[NSFW_STORAGE_LAYER_OUTER] = 12
			layer_base_bulk[NSFW_STORAGE_LAYER_INNER] = 10
		else
			return FALSE
	update_capacity()
	return TRUE

/// Recomputes effective bulk caps from the mirrored organ size. Non-outer
/// layers grow with a larger organ; count caps stay simple fixed limits.
/datum/nsfw_hole_storage/proc/update_capacity()
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return
	var/size_bonus = 0
	switch(slot)
		if(NSFW_SLOT_VAGINA, NSFW_SLOT_BREASTS)
			size_bonus = max(0, owner_body.get_nsfw_size(slot) - 1)
		if(NSFW_SLOT_ANUS)
			size_bonus = max(0, owner_body.get_nsfw_size(NSFW_SLOT_BUTT) - 1)
	for(var/layer in available_layers)
		if(!available_layers[layer])
			layer_max_bulk[layer] = 0
			continue
		layer_max_bulk[layer] = layer_base_bulk[layer] + (layer == NSFW_STORAGE_LAYER_OUTER ? 0 : size_bonus)

/datum/nsfw_hole_storage/proc/is_layer_available(layer)
	return !isnull(layer) && islist(available_layers) && available_layers[layer]

// ---------------------------------------------------------------------------
// Item listing / lookup
// ---------------------------------------------------------------------------

/// Returns a fresh list of all live items in [layer]. Prunes deleted entries.
/datum/nsfw_hole_storage/proc/get_layer_items(layer)
	var/list/items = list()
	if(!is_layer_available(layer))
		return items
	var/list/stored = layers[layer]
	if(!islist(stored))
		layers[layer] = list()
		return items
	var/pruned = FALSE
	for(var/obj/item/stored_item as anything in stored)
		if(QDELETED(stored_item))
			pruned = TRUE
			continue
		items += stored_item
	if(pruned)
		layers[layer] = items
		recalculate_bulk()
	return items

/// All stored items across layers, in outer -> inner -> deep order.
/datum/nsfw_hole_storage/proc/get_all_items()
	var/list/items = list()
	for(var/layer in list(NSFW_STORAGE_LAYER_OUTER, NSFW_STORAGE_LAYER_INNER, NSFW_STORAGE_LAYER_DEEP))
		items += get_layer_items(layer)
	return items

/datum/nsfw_hole_storage/proc/get_layer_count(layer)
	return length(get_layer_items(layer))

/// Current bulk of [layer], recomputed from live items.
/datum/nsfw_hole_storage/proc/get_layer_bulk(layer)
	var/total = 0
	for(var/obj/item/stored_item as anything in get_layer_items(layer))
		total += stored_item.get_nsfw_storage_bulk()
	if(islist(layer_cur_bulk))
		layer_cur_bulk[layer] = total
	return total

/// Returns the NSFW_STORAGE_LAYER_* the item is stored in, or null.
/datum/nsfw_hole_storage/proc/get_item_layer(obj/item/stored_item)
	if(QDELETED(stored_item))
		return null
	for(var/layer in layers)
		var/list/stored = layers[layer]
		if(islist(stored) && (stored_item in stored))
			return layer
	return null

/// TRUE when the layer (or any layer when null) holds at least one live item.
/datum/nsfw_hole_storage/proc/has_items(layer = null)
	if(layer)
		return length(get_layer_items(layer)) > 0
	return length(get_all_items()) > 0

/datum/nsfw_hole_storage/proc/get_total_item_count()
	return length(get_all_items())

/// Recomputes cached layer bulk counters.
/datum/nsfw_hole_storage/proc/recalculate_bulk()
	if(!islist(layers) || !islist(layer_cur_bulk))
		return
	for(var/layer in layers)
		var/total = 0
		var/list/stored = layers[layer]
		if(islist(stored))
			for(var/obj/item/stored_item as anything in stored)
				if(!QDELETED(stored_item))
					total += stored_item.get_nsfw_storage_bulk()
		layer_cur_bulk[layer] = total

// ---------------------------------------------------------------------------
// Fit checks and insertion
// ---------------------------------------------------------------------------

/// Checks whether [incoming_item] can enter [layer].
/// Returns one of NSFW_STORAGE_FIT_*; force is only for the old "shove it in"
/// band (above cap but not more than 1.5x cap).
/datum/nsfw_hole_storage/proc/check_fit(obj/item/incoming_item, layer = NSFW_STORAGE_LAYER_INNER, force = FALSE)
	if(!supported || QDELETED(incoming_item) || !is_layer_available(layer))
		return NSFW_STORAGE_FIT_BLOCKED
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return NSFW_STORAGE_FIT_BLOCKED
	var/datum/nsfw_organ/organ = owner_body.get_nsfw_organ(slot)
	if(!organ || !organ.present)
		return NSFW_STORAGE_FIT_NO_ORGAN
	if(get_item_layer(incoming_item))
		return NSFW_STORAGE_FIT_BLOCKED
	if(!incoming_item.can_enter_nsfw_storage_layer(layer))
		if(incoming_item.w_class > WEIGHT_CLASS_NORMAL)
			return NSFW_STORAGE_FIT_TOO_BIG
		return NSFW_STORAGE_FIT_BLOCKED

	// A nodrop item can't be taken out of the owner's hand, so it can't be stored.
	var/mob/living/carbon/human/owner = owner_body.get_owner()
	if(owner && (incoming_item in owner.get_held_items()) && HAS_TRAIT(incoming_item, TRAIT_NODROP))
		return NSFW_STORAGE_FIT_BLOCKED

	update_capacity()
	var/incoming_bulk = incoming_item.get_nsfw_storage_bulk()
	if(incoming_bulk > max_insert_bulk)
		return NSFW_STORAGE_FIT_TOO_BIG

	var/list/layer_items = get_layer_items(layer)
	if(length(layer_items) >= layer_max_count[layer])
		return NSFW_STORAGE_FIT_STUFFED

	var/max_bulk = layer_max_bulk[layer]
	if(max_bulk <= 0)
		return NSFW_STORAGE_FIT_BLOCKED
	var/new_bulk = get_layer_bulk(layer) + incoming_bulk
	if(new_bulk > max_bulk)
		if(new_bulk > max_bulk * 1.5)
			return NSFW_STORAGE_FIT_STUFFED
		if(force)
			return NSFW_STORAGE_FIT_OK_FORCE
		return NSFW_STORAGE_FIT_TRY_FORCE
	if((max_bulk - new_bulk) / max_bulk < 0.2)
		return NSFW_STORAGE_FIT_ALMOST_FULL
	return NSFW_STORAGE_FIT_OK

/// Attempts to store [incoming_item] in [layer]. Returns a NSFW_STORAGE_FIT_*
/// code. Only OK, ALMOST_FULL, OK_FORCE actually insert the item.
/datum/nsfw_hole_storage/proc/try_insert(obj/item/incoming_item, layer = NSFW_STORAGE_LAYER_INNER, force = FALSE)
	var/fit_result = check_fit(incoming_item, layer, force)
	if(!(fit_result in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL, NSFW_STORAGE_FIT_OK_FORCE)))
		return fit_result
	if(!detach_for_storage(incoming_item))
		return NSFW_STORAGE_FIT_BLOCKED
	add_to_layer(incoming_item, layer)
	return fit_result

/// Unconditional insertion for cleanup/regeneration-style callers and tests.
/// Still requires a valid live layer and a non-forbidden item of sane size; it
/// only bypasses count/bulk caps.
/datum/nsfw_hole_storage/proc/force_insert(obj/item/incoming_item, layer = NSFW_STORAGE_LAYER_INNER)
	if(!supported || QDELETED(incoming_item) || !is_layer_available(layer))
		return FALSE
	if(get_item_layer(incoming_item))
		return FALSE
	if(!incoming_item.can_enter_nsfw_storage_layer(layer))
		return FALSE
	if(!detach_for_storage(incoming_item))
		return FALSE
	add_to_layer(incoming_item, layer)
	return TRUE

/// Removes the item from a mob hand (respecting TRAIT_NODROP) or from its
/// current atom, then parks it in nullspace so it stays owned by this storage.
/datum/nsfw_hole_storage/proc/detach_for_storage(obj/item/incoming_item)
	if(!incoming_item || QDELETED(incoming_item))
		return FALSE
	var/atom/old_loc = incoming_item.loc
	if(ismob(old_loc))
		var/mob/holder = old_loc
		if(!(incoming_item in holder.get_held_items()))
			return FALSE
		if(!holder.transferItemToLoc(incoming_item, null, FALSE))
			return FALSE
		incoming_item.moveToNullspace()
		return TRUE
	if(old_loc)
		incoming_item.moveToNullspace()
	return TRUE

/// Adds an already-detached item to the layer list and hooks its deletion.
/datum/nsfw_hole_storage/proc/add_to_layer(obj/item/incoming_item, layer)
	if(!incoming_item || QDELETED(incoming_item) || !is_layer_available(layer))
		return FALSE
	var/list/stored = layers[layer]
	if(!islist(stored))
		stored = list()
	if(!(incoming_item in stored))
		stored += incoming_item
	layers[layer] = stored
	RegisterSignal(incoming_item, COMSIG_QDELETING, PROC_REF(on_stored_item_qdel))
	last_turf = get_turf(get_owner()) || last_turf
	recalculate_bulk()
	return TRUE

/// Removes a stored item that was deleted on its own.
/datum/nsfw_hole_storage/proc/on_stored_item_qdel(datum/source, force)
	SIGNAL_HANDLER
	if(!islist(layers))
		return
	for(var/layer in layers)
		var/list/stored = layers[layer]
		if(islist(stored) && (source in stored))
			stored -= source
			break
	recalculate_bulk()

/// Tries to push [stored_item] from INNER to DEEP. Returns TRUE when moved.
/datum/nsfw_hole_storage/proc/promote_item_to_deep(obj/item/stored_item)
	if(!is_layer_available(NSFW_STORAGE_LAYER_DEEP))
		return FALSE
	var/previous_layer = get_item_layer(stored_item)
	if(previous_layer != NSFW_STORAGE_LAYER_INNER)
		return FALSE
	// check_fit() rejects an item that is already stored, so lift it out first
	// and restore it on any failure.
	if(!remove_from_layer(stored_item, previous_layer, null))
		return FALSE
	var/deep_fit = check_fit(stored_item, NSFW_STORAGE_LAYER_DEEP, FALSE)
	if(!(deep_fit in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL, NSFW_STORAGE_FIT_OK_FORCE)))
		add_to_layer(stored_item, previous_layer)
		return FALSE
	var/insert_result = try_insert(stored_item, NSFW_STORAGE_LAYER_DEEP, FALSE)
	if(insert_result in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL, NSFW_STORAGE_FIT_OK_FORCE))
		return TRUE
	// Deep changed under us; put the item back where it came from.
	add_to_layer(stored_item, previous_layer)
	return FALSE

/// Promotes one random INNER item to DEEP; returns the moved item or null.
/datum/nsfw_hole_storage/proc/promote_random_inner_to_deep()
	var/list/candidates = get_layer_items(NSFW_STORAGE_LAYER_INNER)
	if(!length(candidates))
		return null
	while(length(candidates))
		var/obj/item/stored_item = pick(candidates)
		candidates -= stored_item
		if(promote_item_to_deep(stored_item))
			return stored_item
	return null

// ---------------------------------------------------------------------------
// Removal / emptying / cleanup
// ---------------------------------------------------------------------------

/// Removes [stored_item] from its layer. If [drop_turf] is given, moves it
/// there; otherwise the caller receives it still in nullspace.
/datum/nsfw_hole_storage/proc/remove_item(obj/item/stored_item, turf/drop_turf = null)
	var/layer = get_item_layer(stored_item)
	if(!layer)
		return null
	return remove_from_layer(stored_item, layer, drop_turf)

/// Removes [stored_item] from a known layer.
/datum/nsfw_hole_storage/proc/remove_from_layer(obj/item/stored_item, layer, turf/drop_turf = null)
	if(!stored_item || !is_layer_available(layer))
		return null
	var/list/stored = layers[layer]
	if(!islist(stored) || !(stored_item in stored))
		return null
	stored -= stored_item
	if(!QDELETED(stored_item))
		UnregisterSignal(stored_item, COMSIG_QDELETING)
	if(drop_turf && isturf(drop_turf))
		stored_item.forceMove(drop_turf)
	recalculate_bulk()
	return stored_item

/// Removes and returns the first item in [layer], or null.
/datum/nsfw_hole_storage/proc/pop_item(layer = NSFW_STORAGE_LAYER_INNER, turf/drop_turf = null)
	var/list/stored = get_layer_items(layer)
	if(!length(stored))
		return null
	return remove_from_layer(stored[1], layer, drop_turf)

/// Removes and returns a random item in [layer], or null.
/datum/nsfw_hole_storage/proc/remove_random(layer = NSFW_STORAGE_LAYER_INNER, turf/drop_turf = null)
	var/list/stored = get_layer_items(layer)
	if(!length(stored))
		return null
	return remove_from_layer(pick(stored), layer, drop_turf)

/// Removes every item from [layer] (optionally dropping them to a turf).
/// Returns the removed items; they are in nullspace if no turf was given.
/datum/nsfw_hole_storage/proc/empty_layer(layer = NSFW_STORAGE_LAYER_INNER, turf/drop_turf = null)
	var/list/removed = list()
	for(var/obj/item/stored_item as anything in get_layer_items(layer))
		var/obj/item/removed_item = remove_from_layer(stored_item, layer, drop_turf)
		if(removed_item)
			removed += removed_item
	return removed

/// Removes and returns all items without dropping them.
/datum/nsfw_hole_storage/proc/clear_layer(layer = NSFW_STORAGE_LAYER_INNER)
	return empty_layer(layer, null)

/// Removes and returns all items from every layer without dropping them.
/datum/nsfw_hole_storage/proc/clear_all()
	var/list/removed = list()
	for(var/layer in list(NSFW_STORAGE_LAYER_OUTER, NSFW_STORAGE_LAYER_INNER, NSFW_STORAGE_LAYER_DEEP))
		removed += clear_layer(layer)
	return removed

/// Drops every stored item to [target_turf] (or the owner's turf / last turf).
/// If no turf exists at all, items are deleted instead of leaking in nullspace.
/// Returns the number of items successfully dropped.
/datum/nsfw_hole_storage/proc/drop_all_to_turf(turf/target_turf = null)
	var/turf/drop_turf = target_turf
	if(!isturf(drop_turf))
		drop_turf = get_turf(get_owner()) || last_turf
	var/dropped = 0
	for(var/obj/item/stored_item as anything in get_all_items())
		var/layer = get_item_layer(stored_item)
		if(!layer)
			continue
		if(isturf(drop_turf))
			if(remove_from_layer(stored_item, layer, drop_turf))
				dropped++
		else
			remove_from_layer(stored_item, layer, null)
			if(!QDELETED(stored_item))
				qdel(stored_item)
	return dropped

// ---------------------------------------------------------------------------
// Owner lifecycle
// ---------------------------------------------------------------------------

/// Death drops everything; the storage datum itself survives for a revive.
/datum/nsfw_hole_storage/proc/on_owner_death(datum/source, gibbing)
	SIGNAL_HANDLER
	if(!supported)
		return
	drop_all_to_turf(get_turf(source) || last_turf)

/// Owner deletion: drop contents while the turf still exists, then self-delete.
/datum/nsfw_hole_storage/proc/on_owner_qdel(datum/source, force)
	SIGNAL_HANDLER
	if(!QDELETED(src))
		drop_all_to_turf(get_turf(source) || last_turf)
		qdel(src)

/// Body adapter deletion: same as owner deletion, using the body's owner turf.
/datum/nsfw_hole_storage/proc/on_body_qdel(datum/source, force)
	SIGNAL_HANDLER
	if(!QDELETED(src))
		var/turf/drop_turf = get_turf(get_owner()) || last_turf
		drop_all_to_turf(drop_turf)
		qdel(src)

// ---------------------------------------------------------------------------
// Fluid capacity / wetness integration
// ---------------------------------------------------------------------------

/// Total fluid currently held by this organ.
/datum/nsfw_hole_storage/proc/get_fluid_volume()
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return 0
	return owner_body.get_nsfw_fluid(slot)

/// Reagent type paths currently held by this organ.
/datum/nsfw_hole_storage/proc/get_fluid_types()
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return list()
	return owner_body.get_nsfw_fluid_types(slot)

/datum/nsfw_hole_storage/proc/get_fluid_amount(reagent_type)
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return 0
	return owner_body.get_nsfw_fluid(slot, reagent_type)

/datum/nsfw_hole_storage/proc/get_wetness()
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return 0
	return owner_body.get_nsfw_wetness(slot)

/datum/nsfw_hole_storage/proc/set_wetness(value)
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return null
	return owner_body.set_nsfw_wetness(slot, value)

/// TRUE when the opening is wet enough (or holds fluid) to ease insertion.
/datum/nsfw_hole_storage/proc/is_lubricated(threshold = 3)
	return get_wetness() >= threshold || get_fluid_volume() > NSFW_STORAGE_MIN_FLUID

/// Adds fluid to the organ (respecting organ capacity) and bumps surface
/// wetness. Returns units actually added.
/datum/nsfw_hole_storage/proc/add_fluid(reagent_type, amount, clamp_to_capacity = TRUE)
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body || !reagent_type || !ispath(reagent_type, /datum/reagent))
		return 0
	var/added = owner_body.add_nsfw_fluid(slot, reagent_type, amount, clamp_to_capacity)
	if(added > 0)
		bump_wetness(added)
	return added

/// Removes up to [amount] of one reagent type; adjusts wetness downward.
/datum/nsfw_hole_storage/proc/remove_fluid(reagent_type, amount)
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body || !reagent_type)
		return 0
	var/before_fluid = owner_body.get_nsfw_fluid(slot)
	var/removed = owner_body.remove_nsfw_fluid(slot, reagent_type, amount)
	if(removed > 0)
		update_wetness_after_drain(before_fluid, removed)
	return removed

/// Clears one reagent type, or all retained fluid when [reagent_type] is null.
/// Returns units removed.
/datum/nsfw_hole_storage/proc/clear_fluid(reagent_type = null)
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return 0
	var/before_fluid = owner_body.get_nsfw_fluid(slot)
	var/removed = owner_body.clear_nsfw_fluids(slot, reagent_type)
	if(removed > 0)
		if(reagent_type)
			update_wetness_after_drain(before_fluid, removed)
		else
			set_wetness(0)
	return removed

/datum/nsfw_hole_storage/proc/bump_wetness(added)
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body || added <= 0)
		return
	var/current = owner_body.get_nsfw_wetness(slot)
	var/new_wetness = min(NSFW_WETNESS_MAX, current + max(1, ceil(added / 10)))
	if(new_wetness != current)
		owner_body.set_nsfw_wetness(slot, new_wetness)

/datum/nsfw_hole_storage/proc/update_wetness_after_drain(before_fluid, removed)
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body || removed <= 0)
		return
	var/liquid_ratio = before_fluid > 0 ? max(0, before_fluid - removed) / before_fluid : 0
	var/current = owner_body.get_nsfw_wetness(slot)
	var/new_wetness = liquid_ratio <= 0 ? 0 : floor(current * liquid_ratio)
	if(new_wetness != current)
		owner_body.set_nsfw_wetness(slot, new_wetness)

/// Absorbs reagents from a held container/toy into the organ's fluid map, up to
/// [max_amount] and the organ's remaining capacity. Returns a list with
/// "absorbed" (units), "types" (reagent paths) and "names" (display names).
/datum/nsfw_hole_storage/proc/absorb_toy_reagents(obj/item/toy, max_amount = 10)
	var/list/result = list("absorbed" = 0, "types" = list(), "names" = list())
	if(!supported || QDELETED(toy) || !toy.reagents || toy.reagents.total_volume <= 0)
		return result
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return result
	var/datum/nsfw_organ/organ = owner_body.get_nsfw_organ(slot)
	if(!organ || !organ.present || organ.capacity <= 0)
		return result
	var/organ_space = organ.capacity - organ.get_fluid_amount()
	if(organ_space <= 0)
		return result
	var/remaining = min(max_amount, min(toy.reagents.total_volume, organ_space))
	if(remaining <= 0)
		return result

	for(var/datum/reagent/reagent as anything in toy.reagents.reagent_list.Copy())
		if(remaining <= 0)
			break
		if(QDELETED(reagent) || reagent.volume <= 0 || !reagent.type)
			continue
		var/reagent_type = reagent.type
		var/reagent_name = reagent.name
		var/take = min(reagent.volume, remaining)
		var/added = owner_body.add_nsfw_fluid(slot, reagent_type, take, TRUE)
		if(added <= 0)
			continue
		toy.reagents.remove_reagent(reagent_type, added)
		remaining -= added
		result["absorbed"] += added
		result["types"] += reagent_type
		result["names"] += reagent_name
	if(result["absorbed"] > 0)
		bump_wetness(result["absorbed"])
	return result

/// Expels up to [amount] fluid from the organ. Fills [container] first, then
/// [bucket], and spills any remainder as a floor decal at [spill_turf].
/// Returns a result list: total, container, bucket, floor, types.
/datum/nsfw_hole_storage/proc/expel_fluids(amount = INFINITY, obj/item/reagent_containers/container = null, turf/spill_turf = null, obj/item/reagent_containers/bucket = null)
	var/list/result = list("total" = 0, "container" = 0, "bucket" = 0, "floor" = 0, "types" = list())
	var/datum/nsfw_body/owner_body = get_body()
	if(!owner_body)
		return result
	var/held = owner_body.get_nsfw_fluid(slot)
	if(held <= NSFW_STORAGE_MIN_FLUID)
		return result
	if(!isnum(amount) || amount <= 0)
		return result
	if(!isturf(spill_turf))
		spill_turf = get_turf(owner_body.get_owner()) || last_turf
	var/remaining = min(amount, held)
	var/container_space = nsfw_can_collect_into(container) ? max(0, container.reagents.maximum_volume - container.reagents.total_volume) : 0
	var/bucket_space = nsfw_can_collect_into(bucket) ? max(0, bucket.reagents.maximum_volume - bucket.reagents.total_volume) : 0

	for(var/reagent_type in owner_body.get_nsfw_fluid_types(slot))
		if(remaining <= 0)
			break
		var/type_held = owner_body.get_nsfw_fluid(slot, reagent_type)
		if(type_held <= 0)
			continue
		var/removed = owner_body.remove_nsfw_fluid(slot, reagent_type, min(type_held, remaining))
		if(removed <= 0)
			continue
		remaining -= removed
		result["total"] += removed
		result["types"] += reagent_type

		var/left = removed
		if(container && container_space > 0)
			var/to_container = min(left, container_space)
			container.reagents.add_reagent(reagent_type, to_container)
			container_space -= to_container
			left -= to_container
			result["container"] += to_container
		if(bucket && bucket_space > 0 && left > 0)
			var/to_bucket = min(left, bucket_space)
			bucket.reagents.add_reagent(reagent_type, to_bucket)
			bucket_space -= to_bucket
			left -= to_bucket
			result["bucket"] += to_bucket
		if(left > 0 && isturf(spill_turf))
			spill_fluid_decal(reagent_type, spill_turf)
			result["floor"] += left

	if(result["total"] > 0)
		update_wetness_after_drain(held, result["total"])
	return result

/// Leaves a matching NTF fluid decal for cum / girlcum. Other reagents (milk,
/// lube, etc.) are reported as spilled but have no matching decal in NTF.
/datum/nsfw_hole_storage/proc/spill_fluid_decal(reagent_type, turf/spill_turf)
	if(!isturf(spill_turf))
		return
	if(reagent_type == /datum/reagent/consumable/nutriment/cum)
		new /obj/effect/decal/cleanable/blood/splatter/cum(spill_turf)
	else if(reagent_type == /datum/reagent/consumable/nutriment/cum/girl)
		new /obj/effect/decal/cleanable/blood/splatter/girlcum(spill_turf)
