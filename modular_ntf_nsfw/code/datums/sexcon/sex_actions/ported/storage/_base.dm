// Base datum and shared helpers for the Stage 3 object/toy/hole-storage actions.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\*.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\object\*.dm
//
// These actions use NTF's old /datum/sex_action API only. Mutable per-use state
// is never kept on the shared action singletons: the held item/container is
// re-read from the actor on every callback. Storage itself lives in
// /datum/nsfw_body (body/nsfw_storage.dm), so it survives action changes and
// drops correctly with its owner.
//
// Deliberate simplifications vs. the reference:
//   - No skill/grip/pain-roll system for toys (NTF has no equivalent); stuffing
//     uses the simplified NSFW_STORAGE_FIT_* result codes and the actor's force
//     step for the force band.
//   - Deep-empty is self-only, like the reference.
//   - Empty removes one item per action cycle (the hand fills); deep-empty keeps
//     pushing items out onto the floor until the deep layer is empty.
//   - Expel/Drain fills a held container, then a bucket on the floor, then
//     spills onto the floor.
//   - Collect fluids is self-only and fills a held reagent container with cum
//     (penis) or girlcum (vagina).

/datum/sex_action/ported/storage
	// Mark the base itself abstract so build_sex_actions() does not register it.
	abstract_type = /datum/sex_action/ported/storage
	check_same_tile = FALSE
	heal_sex = FALSE
	menu_priority = 55
	// Scene metadata defaults (see scene/scene_action_metadata.dm). Storage
	// actions are utility/held-item acts; only the toy-fuck actions below
	// declare a penetration interaction for pattern matching.
	scene_user_zone_mask = SEX_UI_ZONE_ARMS
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

	/// One of NSFW_STORAGE_OP_*.
	var/storage_operation = null
	/// Canonical NSFW_SLOT_* this action targets ("collect" derives it dynamically).
	var/storage_slot = null
	/// NSFW_STORAGE_LAYER_* used by the operation.
	var/storage_layer = NSFW_STORAGE_LAYER_INNER
	/// Short player-facing body-part name ("pussy", "ass", "cleavage").
	var/storage_label = "pussy"
	/// "in" for holes, "between" for cleavage.
	var/storage_placement = "in"
	/// Noun for third-person messages ("my pussy", "their pussy").
	var/storage_self_noun = "pussy"
	var/storage_other_noun = "their pussy"
	/// Expel-only cavity name ("vaginal cavity", "anal cavity").
	var/storage_cavity_name = "cavity"
	/// Whether force can push past the bulk cap (false for cleavage).
	var/storage_force_allowed = TRUE
	/// Base pain passed to perform_sex_action for this action.
	var/storage_base_pain = 2

// ---------------------------------------------------------------------------
// Actor/target/item helpers
// ---------------------------------------------------------------------------

/datum/sex_action/ported/storage/proc/get_human(mob/living/carbon/candidate)
	if(!ishuman(candidate))
		return null
	var/mob/living/carbon/human/human = candidate
	if(QDELETED(human))
		return null
	return human

/datum/sex_action/ported/storage/proc/get_body(mob/living/carbon/candidate)
	var/mob/living/carbon/human/human = get_human(candidate)
	return human ? human.get_nsfw_body() : null

/datum/sex_action/ported/storage/proc/get_storage(mob/living/carbon/candidate, create = FALSE)
	var/datum/nsfw_body/body = get_body(candidate)
	if(!body || !storage_slot)
		return null
	return create ? body.get_nsfw_storage(storage_slot) : body.peek_nsfw_storage(storage_slot)

/// TRUE when [target]'s storage slot exists and [actor] can reach it under
/// NTF's exposure rules (including Allow Reach Under Armor).
/datum/sex_action/ported/storage/proc/can_access_storage_slot(mob/living/carbon/actor, mob/living/carbon/target)
	var/datum/nsfw_body/body = get_body(target)
	if(!body || !storage_slot)
		return FALSE
	if(!body.has_nsfw_slot(storage_slot))
		return FALSE
	return body.can_access_slot(actor, storage_slot)

/// Actor's held item if it is allowed in a hole (nothing bigger than normal,
/// no weapons/ammunition/explosives, no abstract/nodrop-in-hand edge cases).
/datum/sex_action/ported/storage/proc/get_stuffable_item(mob/living/carbon/actor)
	if(!actor)
		return null
	var/obj/item/held_item = actor.get_active_held_item()
	if(!nsfw_is_stuffable_item(held_item))
		return null
	return held_item

/// Toy actions use the same held-item rule as stuffing.
/datum/sex_action/ported/storage/proc/get_toy_item(mob/living/carbon/actor)
	return get_stuffable_item(actor)

/// Active-hand reagent container that can still take fluid, or null.
/datum/sex_action/ported/storage/proc/get_collection_container(mob/living/carbon/actor)
	if(!actor)
		return null
	var/obj/item/held_item = actor.get_active_held_item()
	if(nsfw_can_collect_into(held_item))
		return held_item
	return null

/// Best organ slot for self fluid collection: exposed penis first, then exposed
/// vagina. Matches the reference "semen, or femcum if no penis" rule.
/datum/sex_action/ported/storage/proc/get_collect_slot(mob/living/carbon/actor, require_exposed = TRUE)
	var/mob/living/carbon/human/human = get_human(actor)
	if(!human)
		return null
	var/datum/nsfw_body/body = human.get_nsfw_body()
	if(!body)
		return null
	for(var/candidate in list(NSFW_SLOT_PENIS, NSFW_SLOT_VAGINA))
		if(!body.has_nsfw_slot(candidate))
			continue
		if(require_exposed && !body.can_access_slot(human, candidate))
			continue
		return candidate
	return null

/// Reagent produced by a collectable slot (penis -> semen, vagina -> girlcum).
/datum/sex_action/ported/storage/proc/get_collect_reagent(slot)
	if(slot == NSFW_SLOT_VAGINA)
		return /datum/reagent/consumable/nutriment/cum/girl
	return /datum/reagent/consumable/nutriment/cum

// ---------------------------------------------------------------------------
// Message / sound helpers
// ---------------------------------------------------------------------------

/// Sends a force-styled action line, deduplicated through the controller's
/// message signature cooldown (same contract as the other ported actions).
/datum/sex_action/ported/storage/proc/show_action(mob/living/carbon/actor, message, sigkey = null)
	if(!actor?.sexcon || !message)
		return FALSE
	if(!actor.sexcon.do_message_signature(sigkey || "[type]"))
		return FALSE
	actor.visible_message(actor.sexcon.spanify_force(message))
	return TRUE

/// Third-person message always; first-person variant only for self actions.
/datum/sex_action/ported/storage/proc/announce(mob/living/carbon/actor, mob/living/carbon/target, third_person, first_person = null)
	if(!actor || !third_person)
		return
	if(actor == target && first_person)
		actor.visible_message(third_person, first_person)
	else
		actor.visible_message(third_person)

/// Insertion cycle sound (module assets, always available).
/datum/sex_action/ported/storage/proc/play_insert_sound(mob/living/at, vol = 25)
	if(!at)
		return
	sexcon_play_sound(at, pick(list(
		'modular_ntf_nsfw/sound/misc/mat/insert (1).ogg',
		'modular_ntf_nsfw/sound/misc/mat/insert (2).ogg',
	)), vol)

/// Toy thrust / rubbing sound.
/datum/sex_action/ported/storage/proc/play_fuck_sound(mob/living/at, vol = 35)
	if(!at)
		return
	sexcon_play_sound(at, pick(list(
		'modular_ntf_nsfw/sound/misc/mat/segso.ogg',
		'modular_ntf_nsfw/sound/misc/mat/fap.ogg',
	)), vol)

/// Reagent names joined for a spill line.
/datum/sex_action/ported/storage/proc/format_fluid_names(list/names)
	if(!length(names))
		return "something"
	return english_list(names)

/// First-person phrase for self ("in my pussy"); third-person for others
/// ("in [target]'s pussy").
/datum/sex_action/ported/storage/proc/place_phrase(mob/living/carbon/actor, mob/living/carbon/target)
	if(storage_placement == "between")
		return actor == target ? "between my boobs" : "between [target]'s boobs"
	return actor == target ? "in my [storage_label]" : "in [target]'s [storage_label]"

/// Third-person phrasing when the actor is also the target: "in their pussy".
/datum/sex_action/ported/storage/proc/place_phrase_third(mob/living/carbon/actor, mob/living/carbon/target)
	if(storage_placement == "between")
		return actor == target ? "between their boobs" : "between [target]'s boobs"
	return actor == target ? "in their [storage_label]" : "in [target]'s [storage_label]"

/// First-person phrase for self ("from my pussy"); third-person for others.
/datum/sex_action/ported/storage/proc/source_phrase(mob/living/carbon/actor, mob/living/carbon/target)
	if(storage_placement == "between")
		return actor == target ? "from between my boobs" : "from between [target]'s boobs"
	return actor == target ? "from my [storage_label]" : "from [target]'s [storage_label]"

/// Third-person phrasing when the actor is also the target: "from their pussy".
/datum/sex_action/ported/storage/proc/source_phrase_third(mob/living/carbon/actor, mob/living/carbon/target)
	if(storage_placement == "between")
		return actor == target ? "from between their boobs" : "from between [target]'s boobs"
	return actor == target ? "from their [storage_label]" : "from [target]'s [storage_label]"

/// Third-person possessive hole reference for "too full"/"blocked" lines.
/datum/sex_action/ported/storage/proc/hole_owner_phrase(mob/living/carbon/actor, mob/living/carbon/target)
	if(storage_placement == "between")
		return actor == target ? "[actor]'s cleavage" : "[target]'s cleavage"
	return actor == target ? "[actor]'s [storage_label]" : "[target]'s [storage_label]"

// ---------------------------------------------------------------------------
// Menu / availability
// ---------------------------------------------------------------------------

/datum/sex_action/ported/storage/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(user) || !ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_user = get_human(user)
	var/mob/living/carbon/human/human_target = get_human(target)
	if(!human_user || !human_target)
		return FALSE
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	if(!body)
		return FALSE

	switch(storage_operation)
		if(NSFW_STORAGE_OP_STUFF)
			if(!body.has_nsfw_slot(storage_slot))
				return FALSE
			return get_stuffable_item(human_user) != null
		if(NSFW_STORAGE_OP_EMPTY)
			if(!body.has_nsfw_slot(storage_slot))
				return FALSE
			var/datum/nsfw_hole_storage/storage = body.peek_nsfw_storage(storage_slot)
			return storage ? storage.has_items(storage_layer) : FALSE
		if(NSFW_STORAGE_OP_DEEP_EMPTY)
			if(user != target || !body.has_nsfw_slot(storage_slot))
				return FALSE
			var/datum/nsfw_hole_storage/storage = body.peek_nsfw_storage(storage_slot)
			return storage ? storage.has_items(NSFW_STORAGE_LAYER_DEEP) : FALSE
		if(NSFW_STORAGE_OP_EXPEL)
			if(!body.has_nsfw_slot(storage_slot))
				return FALSE
			// Fluid can be added directly through /datum/nsfw_body without
			// storage having been created yet, so check the organ, not storage.
			return body.get_nsfw_fluid(storage_slot) > NSFW_STORAGE_MIN_FLUID
		if(NSFW_STORAGE_OP_TOY_SELF)
			if(user != target || !body.has_nsfw_slot(storage_slot))
				return FALSE
			return get_toy_item(human_user) != null
		if(NSFW_STORAGE_OP_TOY_OTHER)
			if(user == target || !body.has_nsfw_slot(storage_slot))
				return FALSE
			return get_toy_item(human_user) != null
		if(NSFW_STORAGE_OP_COLLECT)
			if(user != target)
				return FALSE
			if(!get_collection_container(human_user))
				return FALSE
			return get_collect_slot(human_user, FALSE) != null
	return FALSE

/datum/sex_action/ported/storage/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(user) || !ishuman(target))
		return FALSE
	if(user.stat == DEAD || target.stat == DEAD)
		return FALSE
	var/mob/living/carbon/human/human_user = get_human(user)
	var/mob/living/carbon/human/human_target = get_human(target)
	if(!human_user || !human_target)
		return FALSE

	switch(storage_operation)
		if(NSFW_STORAGE_OP_STUFF)
			if(!can_access_storage_slot(user, target))
				return FALSE
			var/obj/item/item = get_stuffable_item(human_user)
			if(!item)
				return FALSE
			var/datum/nsfw_body/body = human_target.get_nsfw_body()
			if(!body || !body.has_nsfw_slot(storage_slot))
				return FALSE
			var/datum/nsfw_hole_storage/storage = body.get_nsfw_storage(storage_slot)
			if(!storage)
				return FALSE
			var/use_force = storage_force_allowed && (get_force(user) >= SEX_FORCE_HIGH)
			var/fit_result = storage.check_fit(item, storage_layer, use_force)
			if(fit_result == NSFW_STORAGE_FIT_TRY_FORCE)
				// Pussy/ass actions stay available to hint that more force helps.
				return storage_force_allowed
			return fit_result in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL, NSFW_STORAGE_FIT_OK_FORCE)

		if(NSFW_STORAGE_OP_EMPTY)
			if(!can_access_storage_slot(user, target))
				return FALSE
			if(human_user.get_active_held_item())
				return FALSE
			var/datum/nsfw_hole_storage/storage = get_storage(target, FALSE)
			return storage ? storage.has_items(storage_layer) : FALSE

		if(NSFW_STORAGE_OP_DEEP_EMPTY)
			if(user != target)
				return FALSE
			if(!can_access_storage_slot(user, target))
				return FALSE
			if(human_user.get_active_held_item())
				return FALSE
			var/datum/nsfw_hole_storage/storage = get_storage(target, FALSE)
			return storage ? storage.has_items(NSFW_STORAGE_LAYER_DEEP) : FALSE

		if(NSFW_STORAGE_OP_EXPEL)
			if(!can_access_storage_slot(user, target))
				return FALSE
			var/datum/nsfw_body/body = get_body(target)
			return body ? body.get_nsfw_fluid(storage_slot) > NSFW_STORAGE_MIN_FLUID : FALSE

		if(NSFW_STORAGE_OP_TOY_SELF)
			if(user != target)
				return FALSE
			if(!can_access_storage_slot(user, target))
				return FALSE
			return get_toy_item(human_user) != null

		if(NSFW_STORAGE_OP_TOY_OTHER)
			if(user == target)
				return FALSE
			if(!can_access_storage_slot(user, target))
				return FALSE
			return get_toy_item(human_user) != null

		if(NSFW_STORAGE_OP_COLLECT)
			if(user != target)
				return FALSE
			if(!get_collection_container(human_user))
				return FALSE
			return get_collect_slot(human_user, TRUE) != null
	return FALSE

// ---------------------------------------------------------------------------
// Callbacks (dispatch by operation)
// ---------------------------------------------------------------------------

/datum/sex_action/ported/storage/on_start(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(user) || !ishuman(target))
		return

	switch(storage_operation)
		if(NSFW_STORAGE_OP_STUFF)
			var/obj/item/item = get_stuffable_item(user)
			if(!item)
				return
			var/phrase = place_phrase(user, target)
			var/third_phrase = place_phrase_third(user, target)
			announce(
				user, target,
				span_warning("[user] starts inserting \the [item] [third_phrase]..."),
				span_warning("I start inserting \the [item] [phrase]..."),
			)
		if(NSFW_STORAGE_OP_EMPTY)
			var/source = source_phrase(user, target)
			var/third_source = source_phrase_third(user, target)
			announce(
				user, target,
				span_warning("[user] starts removing items [third_source]..."),
				span_warning("I start removing items [source]..."),
			)
		if(NSFW_STORAGE_OP_DEEP_EMPTY)
			announce(
				user, target,
				span_warning("[user] braces themselves and starts pushing out items from deep inside their [storage_label]..."),
				span_warning("I brace myself and start pushing out items from deep inside my [storage_label]..."),
			)
		if(NSFW_STORAGE_OP_EXPEL)
			if(user == target)
				announce(
					user, target,
					span_notice("[user] prepares to expel retained fluid from their [storage_cavity_name]."),
					span_notice("I brace myself and start expelling retained fluid from my [storage_cavity_name]."),
				)
			else
				user.visible_message(span_notice("[user] prepares to help [target] expel retained fluid from [target.p_their()] [storage_cavity_name]."))
		if(NSFW_STORAGE_OP_TOY_SELF)
			var/obj/item/toy = get_toy_item(user)
			if(!toy)
				return
			announce(
				user, target,
				span_warning("[user] stuffs \the [toy] in their [storage_label]..."),
				span_warning("I stuff \the [toy] in my [storage_label]..."),
			)
			play_insert_sound(user)
			if(istype(toy, /obj/item/reagent_containers) && toy.reagents?.total_volume > 0)
				to_chat(user, span_info("\The [toy] will likely spill inside me."))
		if(NSFW_STORAGE_OP_TOY_OTHER)
			var/obj/item/toy = get_toy_item(user)
			if(!toy)
				return
			announce(
				user, target,
				span_warning("[user] stuffs \the [toy] in [target]'s [storage_label]..."),
			)
			play_insert_sound(target)
			if(istype(toy, /obj/item/reagent_containers) && toy.reagents?.total_volume > 0)
				to_chat(user, span_info("\The [toy] will likely spill inside [target]."))
		if(NSFW_STORAGE_OP_COLLECT)
			var/obj/item/container = get_collection_container(user)
			if(!container)
				return
			announce(
				user, target,
				span_warning("[user] holds \the [container] to their crotch and starts pleasuring themselves..."),
				span_warning("I hold \the [container] to my crotch and start pleasuring myself..."),
			)

/datum/sex_action/ported/storage/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!ishuman(user) || !ishuman(target))
		return
	switch(storage_operation)
		if(NSFW_STORAGE_OP_STUFF)
			perform_stuff(user, target)
		if(NSFW_STORAGE_OP_EMPTY)
			perform_empty(user, target)
		if(NSFW_STORAGE_OP_DEEP_EMPTY)
			perform_deep_empty(user, target)
		if(NSFW_STORAGE_OP_EXPEL)
			perform_expel(user, target)
		if(NSFW_STORAGE_OP_TOY_SELF)
			perform_toy_self(user, target)
		if(NSFW_STORAGE_OP_TOY_OTHER)
			perform_toy_other(user, target)
		if(NSFW_STORAGE_OP_COLLECT)
			perform_collect(user, target)

/datum/sex_action/ported/storage/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	switch(storage_operation)
		if(NSFW_STORAGE_OP_EMPTY)
			var/datum/nsfw_hole_storage/storage = get_storage(target, FALSE)
			return !storage || !storage.has_items(storage_layer)
		if(NSFW_STORAGE_OP_DEEP_EMPTY)
			var/datum/nsfw_hole_storage/storage = get_storage(target, FALSE)
			return !storage || !storage.has_items(NSFW_STORAGE_LAYER_DEEP)
		if(NSFW_STORAGE_OP_EXPEL)
			var/datum/nsfw_body/body = get_body(target)
			return !body || body.get_nsfw_fluid(storage_slot) <= NSFW_STORAGE_MIN_FLUID
		if(NSFW_STORAGE_OP_TOY_SELF)
			return user?.sexcon ? user.sexcon.finished_check() : TRUE
		if(NSFW_STORAGE_OP_TOY_OTHER)
			return target?.sexcon ? target.sexcon.finished_check() : TRUE
		if(NSFW_STORAGE_OP_COLLECT)
			return user?.sexcon ? user.sexcon.finished_check() : TRUE
	return FALSE

// ---------------------------------------------------------------------------
// Operation implementations
// ---------------------------------------------------------------------------

/// One stuffing attempt. Success consumes the held item; a too-small fit hint
/// keeps the action running so the player can raise force and retry.
/datum/sex_action/ported/storage/proc/perform_stuff(mob/living/carbon/user, mob/living/carbon/target)
	var/obj/item/item = get_stuffable_item(user)
	if(!item)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/mob/living/carbon/human/human_target = get_human(target)
	if(!human_target)
		return
	var/datum/nsfw_body/body = human_target.get_nsfw_body()
	if(!body || !body.has_nsfw_slot(storage_slot))
		return
	var/datum/nsfw_hole_storage/storage = body.get_nsfw_storage(storage_slot)
	if(!storage)
		return

	var/use_force = storage_force_allowed && (get_force(user) >= SEX_FORCE_HIGH)
	var/fit_result = storage.check_fit(item, storage_layer, use_force)
	var/pain_amt = storage_base_pain
	var/phrase = place_phrase(user, target)
	var/third_phrase = place_phrase_third(user, target)

	switch(fit_result)
		if(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL)
			if(!storage.try_insert(item, storage_layer, FALSE))
				to_chat(user, span_warning("\The [item] will not go in."))
				return
			play_insert_sound(target)
			if(fit_result == NSFW_STORAGE_FIT_ALMOST_FULL)
				pain_amt += 2
				announce(
					user, target,
					span_warning("[user] stuffs \the [item] [third_phrase], seems like it won't fit much more..."),
					span_warning("I stuff \the [item] [phrase], seems like it won't fit much more..."),
				)
			else
				announce(
					user, target,
					span_warning("[user] stuffs \the [item] [third_phrase]..."),
					span_warning("I stuff \the [item] [phrase]..."),
				)
			apply_stuff_effect(user, target, pain_amt)

		if(NSFW_STORAGE_FIT_OK_FORCE)
			if(!storage.try_insert(item, storage_layer, TRUE))
				to_chat(user, span_warning("\The [item] will not go in."))
				return
			pain_amt += 4
			// Forced stuffing can shove something else deeper.
			if(prob(20))
				storage.promote_random_inner_to_deep()
			play_insert_sound(target)
			announce(
				user, target,
				span_warning("[user] forces \the [item] [third_phrase], fighting the pressure!"),
				span_warning("I force \the [item] [phrase], fighting the pressure!"),
			)
			apply_stuff_effect(user, target, pain_amt)

		if(NSFW_STORAGE_FIT_TRY_FORCE)
			show_action(
				user,
				"[user] tries to push \the [item] [third_phrase], but it feels like it needs more force or something slick...",
				"[type]-[REF(item)]-force",
			)
			apply_stuff_effect(user, target, pain_amt + 1)

		if(NSFW_STORAGE_FIT_STUFFED)
			var/obj/item/pushed = null
			if(use_force)
				pushed = storage.promote_random_inner_to_deep()
			if(pushed)
				var/retry_result = storage.check_fit(item, storage_layer, use_force)
				if(retry_result in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL, NSFW_STORAGE_FIT_OK_FORCE))
					if(storage.try_insert(item, storage_layer, retry_result == NSFW_STORAGE_FIT_OK_FORCE))
						play_insert_sound(target)
						announce(
							user, target,
							span_warning("\The [pushed] slips deeper [third_phrase], making room for \the [item]..."),
							span_warning("\The [pushed] slips deeper [phrase], making room for \the [item]..."),
						)
						apply_stuff_effect(user, target, pain_amt + 2)
						return
			announce(
				user, target,
				span_warning("[hole_owner_phrase(user, target)] is too full to fit \the [item]."),
				span_warning("My [storage_label] is too full to fit \the [item]."),
			)
			if(user.sexcon)
				user.sexcon.try_stop_current_action()

		if(NSFW_STORAGE_FIT_TOO_BIG)
			announce(
				user, target,
				span_warning("\The [item] is too big to fit [third_phrase]."),
				span_warning("\The [item] is too big to fit [phrase]."),
			)
			if(user.sexcon)
				user.sexcon.try_stop_current_action()

		if(NSFW_STORAGE_FIT_BLOCKED, NSFW_STORAGE_FIT_NO_ORGAN)
			announce(
				user, target,
				span_warning("[hole_owner_phrase(user, target)] is blocked."),
				span_warning("My [storage_label] is blocked."),
			)
			if(user.sexcon)
				user.sexcon.try_stop_current_action()

		else
			if(user.sexcon)
				user.sexcon.try_stop_current_action()

/// Shared arousal/pain application for stuffing attempts.
/datum/sex_action/ported/storage/proc/apply_stuff_effect(mob/living/carbon/user, mob/living/carbon/target, pain_amt)
	if(!user.sexcon || !target.sexcon)
		return
	var/self = (user == target)
	user.sexcon.perform_sex_action(target, 0.5, pain_amt, self, 0.5)
	target.sexcon.handle_passive_ejaculation(user)

/// Fish one item out of the inner layer into the actor's empty hand (or floor).
/datum/sex_action/ported/storage/proc/perform_empty(mob/living/carbon/user, mob/living/carbon/target)
	var/datum/nsfw_hole_storage/storage = get_storage(target, FALSE)
	if(!storage)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/obj/item/removed = storage.pop_item(storage_layer)
	if(!removed)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/self = (user == target)
	var/source = source_phrase(user, target)
	var/third_source = source_phrase_third(user, target)
	play_insert_sound(target, 20)
	if(!user.get_active_held_item() && user.put_in_active_hand(removed))
		announce(
			user, target,
			span_warning("[user] fishes \the [removed] out [third_source]..."),
			span_warning("I fish \the [removed] out [source]..."),
		)
	else
		var/turf/drop_turf = get_turf(user) || get_turf(target)
		if(isturf(drop_turf))
			removed.forceMove(drop_turf)
		announce(
			user, target,
			span_warning("\The [removed] falls out [third_source] onto the floor..."),
			span_warning("\The [removed] falls out [source] onto the floor..."),
		)
	if(user.sexcon)
		user.sexcon.perform_sex_action(target, 0.5, storage_base_pain, self, 0.5)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)

/// Self-only deep push-out; one item per cycle, drops to the floor.
/datum/sex_action/ported/storage/proc/perform_deep_empty(mob/living/carbon/user, mob/living/carbon/target)
	var/datum/nsfw_hole_storage/storage = get_storage(target, FALSE)
	if(!storage)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/obj/item/removed = storage.pop_item(NSFW_STORAGE_LAYER_DEEP)
	if(!removed)
		announce(
			user, target,
			span_love("[user] squeezes and pushes... but nothing comes out."),
			span_love("I *squeeze* and push... but nothing comes out, and I finally feel empty."),
		)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/turf/drop_turf = get_turf(user) || get_turf(target)
	announce(
		user, target,
		span_love("[user] tenses up and pushes \the [removed] out of their [storage_label]."),
		span_love("With some effort, I push \the [removed] out of my [storage_label]."),
	)
	if(isturf(drop_turf))
		removed.forceMove(drop_turf)
	user.adjustStaminaLoss(NSFW_STORAGE_EXPEL_STAMINA_COST)
	if(user.sexcon)
		user.sexcon.perform_sex_action(target, 0.5, storage_base_pain, TRUE, 0.5)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)

/// Drain a portion of retained fluid into a held container, a floor bucket, or
/// the floor. Repeats until empty or stopped.
/datum/sex_action/ported/storage/proc/perform_expel(mob/living/carbon/user, mob/living/carbon/target)
	var/datum/nsfw_hole_storage/storage = get_storage(target, TRUE)
	if(!storage)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/held = storage.get_fluid_volume()
	if(held <= NSFW_STORAGE_MIN_FLUID)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return

	var/portion = min(held, max(NSFW_STORAGE_EXPEL_MIN_PORTION, held * NSFW_STORAGE_EXPEL_PORTION_SHARE))
	var/obj/item/reagent_containers/held_container = get_collection_container(user)
	var/turf/spill_turf = get_turf(target)
	var/obj/item/reagent_containers/ground_bucket = nsfw_get_ground_bucket(spill_turf, held_container)
	var/list/result = storage.expel_fluids(portion, held_container, spill_turf, ground_bucket)
	var/moved = result["total"]
	if(moved <= NSFW_STORAGE_MIN_FLUID)
		to_chat(user, span_warning("Nothing comes out."))
		return

	var/list/destinations = list()
	if(result["container"] > NSFW_STORAGE_MIN_FLUID && held_container)
		destinations += "\the [held_container]"
	if(result["bucket"] > NSFW_STORAGE_MIN_FLUID && ground_bucket)
		destinations += "\the [ground_bucket]"
	if(result["floor"] > NSFW_STORAGE_MIN_FLUID)
		destinations += "the floor"
	var/destination_text = length(destinations) ? english_list(destinations) : "the floor"

	target.adjustStaminaLoss(NSFW_STORAGE_EXPEL_STAMINA_COST)
	if(user == target)
		announce(
			user, target,
			span_notice("[user] strains and pushes out some fluid into [destination_text]."),
			span_notice("I push some fluid out of my [storage_cavity_name] into [destination_text]."),
		)
	else
		user.visible_message(span_notice("[user] helps [target] push out some fluid into [destination_text]."))
		to_chat(user, span_notice("I help [target] push some fluid out of [target.p_their()] [storage_cavity_name] into [destination_text]."))
		to_chat(target, span_notice("[user] helps me push some fluid out into [destination_text]."))

	if(storage.get_fluid_volume() <= NSFW_STORAGE_MIN_FLUID)
		to_chat(target, span_notice("That was the last of it."))

/// Toy-fuck self (user == target).
/datum/sex_action/ported/storage/proc/perform_toy_self(mob/living/carbon/user, mob/living/carbon/target)
	var/obj/item/toy = get_toy_item(user)
	if(!toy)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/datum/nsfw_hole_storage/storage = get_storage(user, TRUE)
	var/pain_amt = storage_base_pain

	show_action(
		user,
		"[user] [user.sexcon.get_generic_force_adjective()] fucks [user.p_their()] [storage_label] with \the [toy]...",
		"[type]-[REF(toy)]",
	)
	play_fuck_sound(user)
	if(storage)
		var/list/spill = process_toy_spill(user, user, storage, toy)
		if(spill["absorbed"] > 0)
			pain_amt = max(0, pain_amt - 2)

	if(user.sexcon)
		user.sexcon.perform_sex_action(user, 2, pain_amt, TRUE, 2)
		user.sexcon.handle_passive_ejaculation(user)

/// Toy-fuck someone else (user != target).
/datum/sex_action/ported/storage/proc/perform_toy_other(mob/living/carbon/user, mob/living/carbon/target)
	var/obj/item/toy = get_toy_item(user)
	if(!toy)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/datum/nsfw_hole_storage/storage = get_storage(target, TRUE)
	var/pain_amt = storage_base_pain

	show_action(
		user,
		"[user] [user.sexcon.get_generic_force_adjective()] fucks [target]'s [storage_label] with \the [toy]...",
		"[type]-[REF(toy)]",
	)
	play_fuck_sound(target)
	do_thrust_animate(user, target)
	if(storage)
		var/list/spill = process_toy_spill(user, target, storage, toy)
		if(spill["absorbed"] > 0)
			pain_amt = max(0, pain_amt - 2)

	if(user.sexcon)
		user.sexcon.perform_sex_action(target, 2, pain_amt, FALSE, 2)
	if(target.sexcon)
		target.sexcon.handle_passive_ejaculation(user)

/// Shared reagent-container "toy spills inside" roll from the reference object
/// actions. Only containers with reagents take part; otherwise this is a no-op.
/datum/sex_action/ported/storage/proc/process_toy_spill(mob/living/carbon/user, mob/living/carbon/target, datum/nsfw_hole_storage/storage, obj/item/toy)
	var/list/empty_result = list("absorbed" = 0, "types" = list(), "names" = list())
	if(!storage || !istype(toy, /obj/item/reagent_containers) || !toy.reagents || toy.reagents.total_volume <= 0)
		return empty_result
	var/speed = user?.sexcon ? user.sexcon.speed : SEX_SPEED_MID
	var/spill_chance = clamp(15 * speed, 10, 75)
	if(!prob(spill_chance))
		return empty_result
	var/max_absorb = max(1, speed)
	var/list/result = storage.absorb_toy_reagents(toy, max_absorb)
	if(result["absorbed"] <= 0)
		return empty_result
	var/fluid_text = format_fluid_names(result["names"])
	play_insert_sound(target, 25)
	if(user == target)
		announce(
			user, target,
			span_notice("[fluid_text] from \the [toy] floods into [user]'s [storage_label]."),
			span_notice("[fluid_text] from \the [toy] floods into my [storage_label]."),
		)
	else
		announce(
			user, target,
			span_notice("[fluid_text] from \the [toy] floods into [target]'s [storage_label]."),
		)
	return result

/// Collect release into a held container, self-only.
/datum/sex_action/ported/storage/proc/perform_collect(mob/living/carbon/user, mob/living/carbon/target)
	var/obj/item/reagent_containers/container = get_collection_container(user)
	if(!container)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return
	var/collect_slot = get_collect_slot(user, TRUE)
	if(!collect_slot)
		if(user.sexcon)
			user.sexcon.try_stop_current_action()
		return

	var/chosen_verb = pick(list(
		"strokes themselves over",
		"works themselves over",
		"pleasures themselves into",
	))
	show_action(
		user,
		"[user] [user.sexcon.get_generic_force_adjective()] [chosen_verb] \the [container]...",
		"[type]",
	)
	play_rub_sound(user, "finger", 30)

	user.sexcon.perform_sex_action(user, 2, 0, TRUE, 2)
	if(user.sexcon.arousal >= PASSIVE_EJAC_THRESHOLD || user.sexcon.check_orgasm_climax())
		collect_release_into_container(user, container, collect_slot)

/// Fills [container] with the actor's release and runs the normal climax reset.
/datum/sex_action/ported/storage/proc/collect_release_into_container(mob/living/carbon/user, obj/item/reagent_containers/container, collect_slot)
	if(!user?.sexcon || !container || !container.reagents)
		return FALSE
	if(!nsfw_can_collect_into(container))
		to_chat(user, span_warning("\The [container] is full."))
		return FALSE
	var/reagent_type = get_collect_reagent(collect_slot)
	var/amount = user.sexcon.reagent_amount(user)
	var/space = container.reagents.maximum_volume - container.reagents.total_volume
	amount = min(amount, space)
	if(amount <= 0)
		return FALSE
	container.reagents.add_reagent(reagent_type, amount)
	user.visible_message(span_lovebold("[user] spills their release into \the [container]!"))
	user.sexcon.after_ejaculation()
	return TRUE
