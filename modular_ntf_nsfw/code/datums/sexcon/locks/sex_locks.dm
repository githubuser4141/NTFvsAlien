// Lightweight sex-lock registry adapted from Rivermist's action resource claims
// (_base_action.dm add_sex_lock/check_sex_lock/lock_sex_object).
//
// NTF has no action resource-claim system. This module version locks the body
// slots and active hand an action occupies, blocks conflicting action starts,
// shows a disabled reason in the interaction menu, and releases everything when
// the action/controller stops or is destroyed. Locks are module-only and never
// touch base items or mob equipment.

GLOBAL_LIST_INIT(nsfw_sex_locks, list())

/datum/nsfw_sex_lock
	var/mob/living/host
	var/slot
	var/obj/item/locked_item
	var/hard_lock = TRUE
	var/datum/sex_controller/owner
	var/datum/sex_action/action
	var/acquired_at = 0

/datum/nsfw_sex_lock/Destroy()
	host = null
	locked_item = null
	owner = null
	action = null
	GLOB.nsfw_sex_locks -= src
	return ..()

/// True when this lock still points at live objects.
/datum/nsfw_sex_lock/proc/is_valid()
	if(QDELETED(host) || !host)
		return FALSE
	if(owner && QDELETED(owner))
		return FALSE
	return TRUE

/// Removes stale locks (deleted mobs/controllers) opportunistically.
/proc/nsfw_prune_sex_locks()
	for(var/datum/nsfw_sex_lock/lock as anything in GLOB.nsfw_sex_locks.Copy())
		if(!lock.is_valid())
			qdel(lock)

/// Finds a lock on [host]'s [slot] (and/or [item]) not owned by [ignore_owner].
/proc/nsfw_find_sex_lock(mob/living/host, slot, obj/item/item = null, datum/sex_controller/ignore_owner = null)
	nsfw_prune_sex_locks()
	for(var/datum/nsfw_sex_lock/lock as anything in GLOB.nsfw_sex_locks)
		if(ignore_owner && lock.owner == ignore_owner)
			continue
		if(item && lock.locked_item == item)
			return lock
		if(slot && lock.host == host && lock.slot == slot)
			return lock
	return null

/// Adds one lock. Returns the lock datum, or null if already held by someone else.
/proc/nsfw_add_sex_lock(mob/living/host, slot, obj/item/item = null, hard_lock = TRUE, datum/sex_controller/owner = null, datum/sex_action/action = null)
	if(!host || QDELETED(host) || !length("[slot]"))
		return null
	var/datum/nsfw_sex_lock/existing = nsfw_find_sex_lock(host, slot, item, owner)
	if(existing)
		return null
	var/datum/nsfw_sex_lock/lock = new
	lock.host = host
	lock.slot = "[slot]"
	lock.locked_item = item
	lock.hard_lock = hard_lock
	lock.owner = owner
	lock.action = action
	lock.acquired_at = world.time
	GLOB.nsfw_sex_locks += lock
	return lock

/// Releases every lock owned by [owner] (usually a controller's active action).
/proc/nsfw_release_action_locks(datum/sex_controller/owner)
	if(!owner)
		return FALSE
	var/released = FALSE
	for(var/datum/nsfw_sex_lock/lock as anything in GLOB.nsfw_sex_locks.Copy())
		if(lock.owner == owner)
			qdel(lock)
			released = TRUE
	return released

/// Releases all locks on one mob (admin/tests/cleanup).
/proc/nsfw_clear_locks_for_mob(mob/living/host)
	var/released = FALSE
	for(var/datum/nsfw_sex_lock/lock as anything in GLOB.nsfw_sex_locks.Copy())
		if(lock.host == host)
			qdel(lock)
			released = TRUE
	return released

/datum/sex_controller/proc/add_sex_lock(mob/living/host, slot, obj/item/item = null, hard_lock = TRUE)
	return nsfw_add_sex_lock(host, slot, item, hard_lock, src, resolve_action(current_action))

/datum/sex_controller/proc/check_sex_lock(mob/living/host, slot, obj/item/item = null)
	return nsfw_find_sex_lock(host, slot, item, src)

/// Reads an optional action var without tripping DM's undefined-var runtime
/// on action types that do not declare it (e.g. require_target_knot).
/proc/nsfw_action_var(datum/sex_action/action, name, default_value = null)
	if(!action)
		return default_value
	if(!(name in action.vars))
		return default_value
	return action.vars[name]

/// Normalizes a scene slot or requirement into a lock slot key.
/proc/nsfw_lock_slot_key(slot)
	if(isnull(slot) || slot == "")
		return null
	if(slot == SEX_SCENE_SLOT_MOUTH || slot == BODY_ZONE_PRECISE_MOUTH)
		return "mouth"
	return "[slot]"

/// Resources an action occupies: body slots from scene metadata/requirements,
/// target hole vars, plus active hands for held/storage actions. Returns a list
/// of list("host", "slot", "item").
/proc/nsfw_action_lock_resources(datum/sex_action/action, mob/living/user, mob/living/target)
	var/list/resources = list()
	if(!action)
		return resources

	var/list/user_slots = list()
	var/list/target_slots = list()

	var/user_meta = nsfw_lock_slot_key(action.get_scene_user_slot())
	var/target_meta = nsfw_lock_slot_key(action.get_scene_target_slot())
	if(user_meta)
		user_slots += user_meta
	if(target_meta)
		target_slots += target_meta

	// Anatomy requirements fallback when an action has no scene metadata.
	if(action.require_user_penis || nsfw_action_var(action, "require_user_knot") || nsfw_action_var(action, "require_user_flare"))
		user_slots |= list("penis")
	if(action.require_user_vagina)
		user_slots |= list("vagina")
	if(action.require_user_breasts)
		user_slots |= list("breasts")
	if(action.require_user_testicles)
		user_slots |= list("testicles")
	if(action.require_target_penis || nsfw_action_var(action, "require_target_knot") || nsfw_action_var(action, "require_target_flare"))
		target_slots |= list("penis")
	if(action.require_target_vagina)
		target_slots |= list("vagina")
	if(action.require_target_breasts)
		target_slots |= list("breasts")
	if(action.require_target_testicles)
		target_slots |= list("testicles")
	if(action.require_target_ass)
		target_slots |= list("anus")

	// Legacy simple_interaction hole token and held/storage hole vars.
	var/action_hole = nsfw_action_var(action, "target_hole") || nsfw_action_var(action, "hole_id")
	if(action_hole)
		switch(action_hole)
			if(HOLE_VAGINA)
				target_slots |= list("vagina")
			if(HOLE_ASS)
				target_slots |= list("anus")
			if(HOLE_MOUTH)
				target_slots |= list("mouth")
			if(HOLE_BELLY)
				target_slots |= list("belly")
	var/storage_slot = nsfw_action_var(action, "storage_slot")
	if(storage_slot)
		var/mapped = null
		switch(storage_slot)
			if(NSFW_SLOT_VAGINA)
				mapped = "vagina"
			if(NSFW_SLOT_ANUS)
				mapped = "anus"
			if(NSFW_SLOT_BREASTS)
				mapped = "breasts"
			if(NSFW_SLOT_TESTICLES)
				mapped = "testicles"
			if(NSFW_SLOT_BELLY)
				mapped = "belly"
		if(mapped)
			target_slots |= list(mapped)

	// Hand/item locks for actions that hold items (storage/toy) or a carried mob.
	var/locks_hand = istype(action, /datum/sex_action/ported/storage) || istype(action, /datum/sex_action/held_mob_fuck)
	if(locks_hand && ishuman(user))
		var/mob/living/carbon/human/human_user = user
		var/hand_key = "hand[human_user.hand]"
		var/obj/item/active_item = human_user.get_active_held_item()
		resources += list(list("host" = human_user, "slot" = hand_key, "item" = active_item))

	for(var/slot in user_slots)
		if(user)
			resources += list(list("host" = user, "slot" = slot, "item" = null))
	for(var/slot in target_slots)
		if(target)
			resources += list(list("host" = target, "slot" = slot, "item" = null))

	// Deduplicate by host+slot.
	var/list/deduped = list()
	var/list/seen = list()
	for(var/list/resource as anything in resources)
		var/key = "[REF(resource["host"])]:[resource["slot"]]"
		if(key in seen)
			continue
		seen += key
		deduped += list(resource)
	return deduped

/// TRUE when every resource [action] would occupy is free for [owner].
/proc/nsfw_can_acquire_action_locks(datum/sex_action/action, mob/living/user, mob/living/target, datum/sex_controller/owner)
	for(var/list/resource as anything in nsfw_action_lock_resources(action, user, target))
		if(nsfw_find_sex_lock(resource["host"], resource["slot"], resource["item"], owner))
			return FALSE
	return TRUE

/// Acquires all resources for [action]. Returns the locks created.
/proc/nsfw_acquire_action_locks(datum/sex_action/action, mob/living/user, mob/living/target, datum/sex_controller/owner)
	var/list/created = list()
	for(var/list/resource as anything in nsfw_action_lock_resources(action, user, target))
		var/datum/nsfw_sex_lock/lock = nsfw_add_sex_lock(resource["host"], resource["slot"], resource["item"], TRUE, owner, action)
		if(lock)
			created += lock
	if(length(created) != length(nsfw_action_lock_resources(action, user, target)))
		// A race slipped in; release the partial set so we never deadlock.
		nsfw_release_action_locks(owner)
		return list()
	return created

/// User-facing reason an action is blocked by another active action, or null.
/proc/nsfw_get_action_lock_reason(datum/sex_action/action, mob/living/user, mob/living/target, datum/sex_controller/owner)
	for(var/list/resource as anything in nsfw_action_lock_resources(action, user, target))
		var/datum/nsfw_sex_lock/lock = nsfw_find_sex_lock(resource["host"], resource["slot"], resource["item"], owner)
		if(!lock)
			continue
		if(resource["slot"] == "hand0" || resource["slot"] == "hand1" || resource["item"])
			return "Hands busy"
		if(lock.host == target)
			return "Their [resource["slot"]] is in use"
		return "Your [resource["slot"]] is in use"
	return null
