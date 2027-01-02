// Erotic leech attachment layer for NTF humans.
//
// Reference: .rivermist-ref/code/modules/fishing/leeches.dm
//   (get_grabbable_leech_for_zone, pull_off_host, can_attach_to_organ,
//    get_intimate_spot_options, place_on_intimate_spot, erotic_unattach)
//
// NTF has no Vanderlin organ/body-storage system, so attachments are tracked on
// the human in a slot -> leech list and the leech item itself is moved inside
// the human. Five intimate slots are supported: penis, vagina, anus, left
// nipple and right nipple. Exposure and anatomy come from the existing NTF
// sexcon helpers (sexcon_has_penis/vagina/breasts, sexcon_part_exposed).
//
// Every proc here is brand-new; this file intentionally does not override any
// existing human proc (death/deletion are handled through signals registered
// only while something is attached).

/// Intimate attachment slots. The string values are shared with
/// modular_ntf_nsfw/code/game/objects/items/erotic_leeches.dm.
#define LEECH_SLOT_PENIS "penis"
#define LEECH_SLOT_VAGINA "vagina"
#define LEECH_SLOT_ANUS "anus"
#define LEECH_SLOT_NIPPLE_LEFT "nipple_l"
#define LEECH_SLOT_NIPPLE_RIGHT "nipple_r"

/mob/living/carbon/human
	/// Associative slot -> /obj/item/natural/worms/leech attached to us.
	var/list/leech_attachments = list()
	/// /obj/item/leech_egg instances currently held inside us (allow_inside_hatching).
	var/list/leech_eggs = list()
	/// Whether our death/qdeleting signal handlers are currently registered.
	var/leech_signals_registered = FALSE

/// Visual overlay object used to draw attached leeches over the host sprite.
/// Mirrors the xeno genital overlay (vis_contents + VIS_INHERIT_DIR) so it
/// follows the host's facing direction without touching human icon caching.
/atom/movable/vis_obj/leech_overlay
	layer = ABOVE_MOB_LAYER
	vis_flags = VIS_INHERIT_DIR|VIS_INHERIT_ID|VIS_INHERIT_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/obj/item/natural/worms/leech/leech

/atom/movable/vis_obj/leech_overlay/Initialize(mapload, obj/item/natural/worms/leech/new_leech, icon_file, new_state)
	leech = new_leech
	icon = icon_file
	icon_state = new_state
	return ..()

/atom/movable/vis_obj/leech_overlay/Destroy()
	leech = null
	return ..()

// ---------------------------------------------------------------------------
// Slot helpers
// ---------------------------------------------------------------------------

/// Display name of an attachment slot, also used as the tgui_input_list entry.
/mob/living/carbon/human/proc/get_leech_slot_label(slot)
	switch(slot)
		if(LEECH_SLOT_PENIS)
			return "Penis"
		if(LEECH_SLOT_VAGINA)
			return "Vagina"
		if(LEECH_SLOT_ANUS)
			return "Anus"
		if(LEECH_SLOT_NIPPLE_LEFT)
			return "Left nipple"
		if(LEECH_SLOT_NIPPLE_RIGHT)
			return "Right nipple"
	return null

/// Reverse of get_leech_slot_label().
/mob/living/carbon/human/proc/get_leech_slot_from_label(label)
	switch(label)
		if("Penis")
			return LEECH_SLOT_PENIS
		if("Vagina")
			return LEECH_SLOT_VAGINA
		if("Anus")
			return LEECH_SLOT_ANUS
		if("Left nipple")
			return LEECH_SLOT_NIPPLE_LEFT
		if("Right nipple")
			return LEECH_SLOT_NIPPLE_RIGHT
	return null

/// Slots reachable by clicking the chest or groin body zone.
/mob/living/carbon/human/proc/get_leech_zone_slots(zone)
	switch(zone)
		if(BODY_ZONE_CHEST)
			return list(LEECH_SLOT_NIPPLE_LEFT, LEECH_SLOT_NIPPLE_RIGHT)
		if(BODY_ZONE_PRECISE_GROIN)
			return list(LEECH_SLOT_PENIS, LEECH_SLOT_VAGINA, LEECH_SLOT_ANUS)
	return list()

/// Overlay icon state for a slot. leeches_overlay.dmi/velvet_leech.dmi have no
/// anus state, so anus attachments have no overlay.
/mob/living/carbon/human/proc/get_leech_overlay_state(slot)
	switch(slot)
		if(LEECH_SLOT_PENIS)
			return "penis"
		if(LEECH_SLOT_VAGINA)
			return "vagina"
		if(LEECH_SLOT_NIPPLE_LEFT)
			return "nip_l"
		if(LEECH_SLOT_NIPPLE_RIGHT)
			return "nip_r"
	return null

/// True when NTF anatomy for the slot exists and is currently exposed.
/// Uses the same exposure rules as sexcon (clothing/underwear aware).
/mob/living/carbon/human/proc/leech_slot_available(slot)
	switch(slot)
		if(LEECH_SLOT_PENIS)
			return sexcon_has_penis(TRUE)
		if(LEECH_SLOT_VAGINA)
			return sexcon_has_vagina(TRUE)
		if(LEECH_SLOT_ANUS)
			// NTF has no anus var; the ass overlay/exposure is the anal access gate.
			return (ass || ass_size > 0) && sexcon_part_exposed("ass")
		if(LEECH_SLOT_NIPPLE_LEFT, LEECH_SLOT_NIPPLE_RIGHT)
			return sexcon_has_breasts(TRUE)
	return FALSE

/// True when a leech may be attached to this slot right now (ignoring which
/// leech is being placed; the leech checks its own preferences separately).
/mob/living/carbon/human/proc/can_attach_leech_to_slot(slot)
	if(stat == DEAD)
		return FALSE
	if(!leech_slot_available(slot))
		return FALSE
	if(leech_attachments[slot] && !QDELETED(leech_attachments[slot]))
		return FALSE
	return TRUE

/// Free slots matching an optional list of slot ids (for wild spawns / eggs).
/mob/living/carbon/human/proc/get_free_leech_slots(list/allowed_slots = null)
	var/list/free_slots = list()
	for(var/slot in list(LEECH_SLOT_PENIS, LEECH_SLOT_VAGINA, LEECH_SLOT_ANUS, LEECH_SLOT_NIPPLE_LEFT, LEECH_SLOT_NIPPLE_RIGHT))
		if(allowed_slots && !(slot in allowed_slots))
			continue
		if(!can_attach_leech_to_slot(slot))
			continue
		free_slots += slot
	return free_slots

/// tgui_input_list options for a body zone. Returns display labels.
/mob/living/carbon/human/proc/get_leech_spot_options(zone, list/allowed_slots = null)
	var/list/options = list()
	for(var/slot in get_leech_zone_slots(zone))
		if(allowed_slots && !(slot in allowed_slots))
			continue
		if(!can_attach_leech_to_slot(slot))
			continue
		options += get_leech_slot_label(slot)
	return options

/// Whether this human still satisfies everything needed to keep [leech] on
/// [slot]. Used by the leech's 10 second tick: death, pref revocation, removed
/// anatomy, covering clothing or a stale slot all release the leech.
/mob/living/carbon/human/proc/can_host_leech(obj/item/natural/worms/leech/leech, slot)
	if(!leech || QDELETED(leech) || !slot)
		return FALSE
	if(stat == DEAD)
		return FALSE
	if(leech_attachments[slot] != leech)
		return FALSE
	if(!leech.can_attach_to_host(src))
		return FALSE
	if(!leech.can_use_slot(src, slot))
		return FALSE
	if(!leech_slot_available(slot))
		return FALSE
	return TRUE

// ---------------------------------------------------------------------------
// Attach / detach
// ---------------------------------------------------------------------------

/// Slots the leech into the host. Validation is repeated here (after the
/// interaction do_after) so two simultaneous placements cannot share a slot.
/mob/living/carbon/human/proc/attach_leech(obj/item/natural/worms/leech/leech, slot)
	if(!leech || QDELETED(leech) || !istype(leech, /obj/item/natural/worms/leech))
		return FALSE
	if(!slot || !can_attach_leech_to_slot(slot))
		return FALSE
	if(!leech.can_attach_to_host(src))
		return FALSE
	if(!leech.can_use_slot(src, slot))
		return FALSE
	if(leech_attachments[slot] && !QDELETED(leech_attachments[slot]))
		return FALSE
	if(!leech_attachments)
		leech_attachments = list()
	// Clear any hand/inventory slot the leech is currently held in before it is
	// moved inside the host, so no stale held_items reference is left behind.
	// This also covers self-placement, where the holder is the host itself.
	var/atom/old_loc = leech.loc
	if(ismob(old_loc))
		var/mob/holder = old_loc
		holder.temporarilyRemoveItemFromInventory(leech)
	leech_attachments[slot] = leech
	leech.on_attached(src, slot)
	add_leech_overlay(leech, slot)
	update_leech_signals()
	return TRUE

/// Removes [leech] from us. Caller is responsible for any visible message.
/// put_in_hands places it in the remover's hand (falling back to the floor);
/// otherwise it is dropped at drop_location, our turf, or the remover's turf.
/mob/living/carbon/human/proc/detach_leech(obj/item/natural/worms/leech/leech, mob/living/remover = null, put_in_hands = FALSE, atom/drop_location = null)
	if(!leech || QDELETED(leech))
		return FALSE
	var/slot = leech.attached_slot
	if(!slot || leech_attachments[slot] != leech)
		// Recover from a stale slot reference if the list and leech disagree.
		var/found_slot = null
		for(var/check_slot in leech_attachments)
			if(leech_attachments[check_slot] == leech)
				found_slot = check_slot
				break
		if(!found_slot)
			return FALSE
		slot = found_slot
	leech_attachments -= slot
	remove_leech_overlay(leech)
	leech.on_detached(src)
	update_leech_signals()
	if(put_in_hands && remover && !QDELETED(remover) && get_turf(remover))
		remover.put_in_hands(leech)
	else
		var/atom/drop_at = drop_location || get_turf(src) || get_turf(remover)
		if(drop_at)
			leech.forceMove(drop_at)
		else
			leech.moveToNullspace()
	return TRUE

/// Cleanup path used when a leech is deleted while still attached (admin qdel
/// or similar). Does not move or delete the host.
/mob/living/carbon/human/proc/on_leech_destroyed(obj/item/natural/worms/leech/leech)
	cleanup_leech_reference(leech)

/mob/living/carbon/human/proc/cleanup_leech_reference(obj/item/natural/worms/leech/leech)
	if(!leech)
		return
	var/removed = FALSE
	for(var/slot in leech_attachments)
		if(leech_attachments[slot] == leech)
			leech_attachments -= slot
			removed = TRUE
			break
	remove_leech_overlay(leech)
	if(removed)
		update_leech_signals()

// ---------------------------------------------------------------------------
// Overlays
// ---------------------------------------------------------------------------

/mob/living/carbon/human/proc/add_leech_overlay(obj/item/natural/worms/leech/leech, slot)
	if(!leech || leech.attachment_overlay)
		return
	var/state = get_leech_overlay_state(slot)
	if(!state)
		return
	var/icon_file = leech.get_attachment_overlay_icon()
	if(!icon_file)
		return
	var/atom/movable/vis_obj/leech_overlay/overlay = new(src, leech, icon_file, state)
	leech.attachment_overlay = overlay
	vis_contents += overlay

/mob/living/carbon/human/proc/remove_leech_overlay(obj/item/natural/worms/leech/leech)
	if(!leech || !leech.attachment_overlay)
		return
	var/atom/movable/vis_obj/leech_overlay/overlay = leech.attachment_overlay
	leech.attachment_overlay = null
	if(QDELETED(overlay))
		return
	vis_contents -= overlay
	qdel(overlay)

// ---------------------------------------------------------------------------
// Eggs held inside the host
// ---------------------------------------------------------------------------

/mob/living/carbon/human/proc/add_leech_egg(obj/item/leech_egg/egg)
	if(!egg)
		return FALSE
	if(!leech_eggs)
		leech_eggs = list()
	if(!(egg in leech_eggs))
		leech_eggs += egg
	egg.host = src
	update_leech_signals()
	return TRUE

/mob/living/carbon/human/proc/remove_leech_egg(obj/item/leech_egg/egg)
	if(!egg)
		return FALSE
	if(leech_eggs)
		leech_eggs -= egg
	if(egg.host == src)
		egg.host = null
	update_leech_signals()
	return TRUE

// ---------------------------------------------------------------------------
// Lifecycle: host death and deletion
// ---------------------------------------------------------------------------

/mob/living/carbon/human/proc/update_leech_signals()
	var/has_anything = length(leech_attachments) || length(leech_eggs)
	if(has_anything && !leech_signals_registered)
		RegisterSignal(src, COMSIG_MOB_DEATH, PROC_REF(on_leech_host_death))
		RegisterSignal(src, COMSIG_QDELETING, PROC_REF(on_leech_host_qdel))
		leech_signals_registered = TRUE
	else if(!has_anything && leech_signals_registered)
		unregister_leech_signals()

/mob/living/carbon/human/proc/unregister_leech_signals()
	if(!leech_signals_registered)
		return
	UnregisterSignal(src, list(COMSIG_MOB_DEATH, COMSIG_QDELETING))
	leech_signals_registered = FALSE

/// Host death: leeches and eggs lose their grip and fall to the turf. Eggs that
/// were being carried inside the host continue their hatch timer and hatch on
/// the floor (the host can no longer hatch them inside).
/mob/living/carbon/human/proc/on_leech_host_death(datum/source, gibbing)
	SIGNAL_HANDLER
	var/list/dropped_leeches = list()
	for(var/slot in leech_attachments)
		dropped_leeches += leech_attachments[slot]
	var/list/dropped_eggs = leech_eggs ? leech_eggs.Copy() : list()
	leech_attachments = list()
	leech_eggs = list()
	unregister_leech_signals()
	var/turf/drop_turf = get_turf(src)
	for(var/obj/item/natural/worms/leech/leech in dropped_leeches)
		if(QDELETED(leech))
			continue
		remove_leech_overlay(leech)
		leech.on_detached(src)
		if(drop_turf)
			leech.forceMove(drop_turf)
		else
			leech.moveToNullspace()
	for(var/obj/item/leech_egg/egg in dropped_eggs)
		if(QDELETED(egg))
			continue
		egg.on_host_gone()
		if(drop_turf)
			egg.forceMove(drop_turf)
		else
			egg.moveToNullspace()
	if(!gibbing && length(dropped_leeches))
		visible_message(span_warning("The leeches on [src] lose their grip and fall away."))

/// Host deletion: clean up references and overlays only. Contents (including
/// any uneaten eggs and attached leeches) are deleted by the host Destroy().
/mob/living/carbon/human/proc/on_leech_host_qdel(datum/source, force)
	SIGNAL_HANDLER
	var/list/dropped_leeches = list()
	for(var/slot in leech_attachments)
		dropped_leeches += leech_attachments[slot]
	var/list/dropped_eggs = leech_eggs ? leech_eggs.Copy() : list()
	leech_attachments = list()
	leech_eggs = list()
	leech_signals_registered = FALSE
	for(var/obj/item/natural/worms/leech/leech in dropped_leeches)
		if(QDELETED(leech))
			continue
		remove_leech_overlay(leech)
		leech.on_host_deleted()
	for(var/obj/item/leech_egg/egg in dropped_eggs)
		if(QDELETED(egg))
			continue
		egg.on_host_deleted()

// ---------------------------------------------------------------------------
// Host removal verb
// ---------------------------------------------------------------------------

/mob/living/carbon/human/verb/remove_attached_leeches()
	set name = "Remove Attached Leeches"
	set desc = "Pull any leeches attached to your body off."
	set category = "IC"
	set src = usr
	if(!usr || usr != src)
		return
	pull_off_all_leeches(src)

/// Pulls every attached leech off and tries to hand them to [remover].
/mob/living/carbon/human/proc/pull_off_all_leeches(mob/living/remover = src)
	if(!remover)
		return FALSE
	if(!length(leech_attachments))
		to_chat(remover, span_notice("There are no leeches attached to me."))
		return FALSE
	var/list/leeches = list()
	for(var/slot in leech_attachments)
		leeches += leech_attachments[slot]
	var/pulled_any = FALSE
	for(var/obj/item/natural/worms/leech/leech in leeches)
		if(QDELETED(leech))
			continue
		var/slot = leech.attached_slot
		if(!slot)
			continue
		var/label = lowertext(get_leech_slot_label(slot) || "body")
		if(!detach_leech(leech, remover, TRUE))
			continue
		pulled_any = TRUE
		if(remover == src)
			remover.visible_message(span_notice("[remover] pulls [leech] off [remover.p_their()] [label]."), span_notice("I pull [leech] off my [label]."))
		else
			remover.visible_message(span_notice("[remover] pulls [leech] off [src]'s [label]."), span_notice("I pull [leech] off [src]'s [label]."))
	return pulled_any

// LEECH_SLOT_* are intentionally left defined for other module files/tests that
// may need to address a specific attachment slot (the item file uses the same
// string ids in valid_leech_slots).
