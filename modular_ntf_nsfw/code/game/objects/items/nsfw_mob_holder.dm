// Module-only held-mob carrier for the NTF NSFW module.
//
// Reference: J:\Gaming\SS13\rivermist-ref\code\modules\mob\living\inhand_holder.dm
//
// NTF has no /obj/item/mob_holder, get_mob_weight, tiny species or
// in-hand mob rendering, so this is a self-contained adaptation:
//   * The occupant lives inside this item (in the carrier's hand), never in
//     nullspace. Dropping, destroying, the carrier dying or the occupant dying
//     always spills them back onto a real turf before anything is deleted.
//   * attack_self opens the normal NTF ERP panel on the occupant; the held
//     anal/vaginal/squirm actions are only listed while that holder is active.
//   * The occupant can press Resist or a movement key to struggle free, and
//     any onlooker can click the carrier with an empty hand to unbuckle.
//   * Because the holder is a bulky, non-slot item it cannot be pocketed; if it
//     is somehow stuffed into storage the occupant is released immediately.

/// How long a held occupant has to squirm free after pressing Resist/moving.
#define HELD_MOB_STRUGGLE_TIME (2 SECONDS)
/// Shared Squirm tuning (used by the holder's counterplay and the held squirm action).
#define HELD_MOB_SQUIRM_COOLDOWN (3 SECONDS)
#define HELD_MOB_SQUIRM_STAMINA_COST 8
#define HELD_MOB_SQUIRM_CAPTOR_STAMINA_DRAIN 10
#define HELD_MOB_SQUIRM_BREAK_CHANCE 25

/obj/item/nsfw_mob_holder
	name = "held mob"
	desc = "Someone being carried."
	icon = 'icons/mob/human.dmi'
	icon_state = "body_m_s"
	w_class = WEIGHT_CLASS_BULKY
	resistance_flags = INDESTRUCTIBLE
	equip_slot_flags = NONE

	/// The mob currently carried inside this item.
	var/mob/living/held_mob
	/// The living mob whose inventory currently contains this holder.
	var/mob/living/carrier
	/// Last turf the holder stood on, used as a release fallback if we are ever
	/// moved through nullspace before being destroyed.
	var/turf/last_known_turf
	/// Re-entrancy guards for release / struggle.
	var/releasing = FALSE
	var/struggling = FALSE
	var/deleting = FALSE
	/// Last world.time the occupant used the Squirm action; a shared cooldown so
	/// a handcuffed occupant cannot spam the instant NTF action tick.
	var/last_squirm_time = 0

/obj/item/nsfw_mob_holder/Initialize(mapload, mob/living/occupant)
	. = ..()
	last_known_turf = get_turf(src)
	if(occupant && !deposit(occupant))
		return INITIALIZE_HINT_QDEL

/obj/item/nsfw_mob_holder/Destroy()
	deleting = TRUE
	release_held_mob(FALSE)
	set_carrier(null)
	return ..()

/obj/item/nsfw_mob_holder/Moved(atom/OldLoc, Dir, Forced = FALSE, list/old_locs)
	. = ..()
	var/turf/current_turf = get_turf(src)
	if(current_turf)
		last_known_turf = current_turf

/obj/item/nsfw_mob_holder/Exited(atom/movable/gone, direction)
	. = ..()
	// An external forceMove (admin, teleport, another holder) takes the occupant
	// out from under us. Drop all references and signals so this holder cannot
	// keep claiming a mob it no longer contains.
	if(gone == held_mob)
		var/mob/living/occupant = held_mob
		clear_held_state(occupant)
		name = initial(name)
		desc = initial(desc)
		icon = initial(icon)
		icon_state = initial(icon_state)

/obj/item/nsfw_mob_holder/equipped(mob/user, slot)
	. = ..()
	if(isliving(user) && held_mob)
		set_carrier(user)

/obj/item/nsfw_mob_holder/dropped(mob/user)
	. = ..()
	set_carrier(null)
	if(QDELETED(src) || deleting)
		return
	// Only tear the holder apart when it actually reaches the floor. Transfers
	// into storage also call dropped() while the item is inside the container;
	// on_enter_storage() releases the occupant there instead.
	if(isturf(loc))
		release_held_mob(FALSE)
		if(!deleting && !QDELETED(src))
			qdel(src)

/obj/item/nsfw_mob_holder/on_enter_storage(obj/item/storage/S = null)
	. = ..()
	if(held_mob)
		release_held_mob(FALSE)

/obj/item/nsfw_mob_holder/on_exit_storage(obj/item/storage/S)
	. = ..()
	if(held_mob)
		release_held_mob(FALSE)

/obj/item/nsfw_mob_holder/attack_self(mob/user)
	if(!isliving(user) || !istype(held_mob) || QDELETED(held_mob))
		return ..()
	// Match the reference: mindless/clientless critters are just carried, not
	// opened in the ERP panel.
	if(!held_mob.client && !held_mob.mind)
		return ..()
	var/mob/living/living_user = user
	living_user.erptime(living_user, held_mob)
	return TRUE

/// Puts [occupant] inside this holder. Returns TRUE on success.
/obj/item/nsfw_mob_holder/proc/deposit(mob/living/occupant)
	if(!istype(occupant) || QDELETED(occupant) || held_mob)
		return FALSE
	if(istype(occupant.loc, /obj/item/nsfw_mob_holder))
		return FALSE
	if(!occupant.forceMove(src))
		return FALSE
	held_mob = occupant
	last_known_turf = get_turf(src) || get_turf(occupant) || last_known_turf
	register_held_signals(occupant)
	update_visuals(occupant)
	return TRUE

/// Holds the occupant's icon/name so it reads as a person in hand and in the
/// hand HUD slot. In-hand overlays use the overridden get_worn_icon_* procs.
/obj/item/nsfw_mob_holder/proc/update_visuals(mob/living/occupant)
	if(!occupant || QDELETED(occupant))
		return
	name = occupant.name
	desc = occupant.desc
	if(occupant.icon)
		icon = occupant.icon
		icon_state = occupant.icon_state

/obj/item/nsfw_mob_holder/get_worn_icon_file(species_type, slot_name, default_icon, inhands, icon_file_override)
	if(inhands && held_mob && !QDELETED(held_mob) && held_mob.icon)
		return held_mob.icon
	return ..()

/obj/item/nsfw_mob_holder/get_worn_icon_state(slot_name, inhands)
	if(inhands && held_mob && !QDELETED(held_mob) && held_mob.icon_state)
		return held_mob.icon_state
	return ..()

// ---------------------------------------------------------------------------
// Occupant signals / release
// ---------------------------------------------------------------------------

/obj/item/nsfw_mob_holder/proc/register_held_signals(mob/living/occupant)
	if(!occupant)
		return
	RegisterSignal(occupant, COMSIG_LIVING_DO_RESIST, PROC_REF(on_held_resist))
	RegisterSignal(occupant, COMSIG_MOB_DEATH, PROC_REF(on_held_death))
	RegisterSignal(occupant, COMSIG_QDELETING, PROC_REF(on_held_deleting))

/obj/item/nsfw_mob_holder/proc/clear_held_state(mob/living/occupant)
	if(occupant && !QDELETED(occupant))
		UnregisterSignal(occupant, list(COMSIG_LIVING_DO_RESIST, COMSIG_MOB_DEATH, COMSIG_QDELETING))
	held_mob = null

/obj/item/nsfw_mob_holder/proc/set_carrier(mob/living/new_carrier)
	if(carrier == new_carrier)
		return
	if(carrier && !QDELETED(carrier))
		UnregisterSignal(carrier, COMSIG_MOB_DEATH)
	carrier = new_carrier
	if(carrier && !QDELETED(carrier))
		RegisterSignal(carrier, COMSIG_MOB_DEATH, PROC_REF(on_carrier_death))

/// Where the occupant goes when released. Never returns nullspace while a real
/// turf is reachable.
/obj/item/nsfw_mob_holder/proc/find_release_destination()
	return get_turf(src) || (carrier ? get_turf(carrier) : null) || (held_mob ? get_turf(held_mob) : null) || last_known_turf

/// Spills the occupant out onto a turf and clears all held state.
/// Returns FALSE (and leaves the occupant held) if no turf is reachable and we
/// are not already being destroyed. When [delete_holder] is TRUE the empty
/// holder deletes itself afterwards.
/obj/item/nsfw_mob_holder/proc/release_held_mob(delete_holder = FALSE, custom_message = null)
	if(releasing)
		return FALSE
	var/mob/living/released = held_mob
	if(QDELETED(released))
		clear_held_state(null)
		if(delete_holder && !deleting && !QDELETED(src))
			qdel(src)
		return FALSE

	var/turf/destination = find_release_destination()
	if(!destination && !deleting)
		return FALSE

	releasing = TRUE
	var/mob/living/holding_mob = carrier

	clear_held_state(released)
	set_carrier(null)

	if(destination)
		released.forceMove(destination)
		released.setDir(SOUTH)
		if(custom_message)
			released.visible_message(custom_message)
		else if(holding_mob && !QDELETED(holding_mob))
			holding_mob.visible_message(
				span_warning("[released] wriggles free of [holding_mob]'s grip!"),
				span_warning("I wriggle free of [holding_mob]'s grip!"),
				ignored_mob = released,
			)
			to_chat(released, span_notice("I wriggle free of [holding_mob]'s grip!"))
		else
			released.visible_message(span_warning("[released] spills out!"))
	else
		// Destroy() has no luxury of waiting for a turf; never keep the occupant
		// inside a holder that is about to be deleted.
		stack_trace("nsfw_mob_holder deleted with no reachable turf; [released] had to be moved to nullspace")
		released.moveToNullspace()

	name = initial(name)
	desc = initial(desc)
	icon = initial(icon)
	icon_state = initial(icon_state)
	releasing = FALSE

	// End any held-mob act the carrier was running on the occupant.
	stop_carrier_held_action(holding_mob, released)
	// Make sure an in-flight do_after on the holder cannot leave stale state.
	struggling = FALSE

	if(delete_holder && !deleting && !QDELETED(src))
		qdel(src)
	return TRUE

/// Stops the carrier's current action when it was one of our held-mob actions
/// aimed at the released occupant.
/obj/item/nsfw_mob_holder/proc/stop_carrier_held_action(mob/living/holding_mob, mob/living/released)
	if(!holding_mob || QDELETED(holding_mob) || !holding_mob.sexcon || !released)
		return
	if(holding_mob.sexcon.target != released || !holding_mob.sexcon.current_action)
		return
	var/datum/sex_action/action = holding_mob.sexcon.resolve_action(holding_mob.sexcon.current_action)
	if(istype(action, /datum/sex_action/held_mob_fuck))
		holding_mob.sexcon.try_stop_current_action()

/// Carrier died while still holding the holder: spill the occupant, remove the
/// holder from the corpse's hand and delete it.
/obj/item/nsfw_mob_holder/proc/on_carrier_death(datum/source, gibbing)
	SIGNAL_HANDLER
	if(QDELETED(src) || deleting)
		return
	var/mob/living/dead_carrier = source
	release_held_mob(FALSE)
	if(QDELETED(src) || deleting)
		return
	if(dead_carrier && !QDELETED(dead_carrier) && (dead_carrier.l_hand == src || dead_carrier.r_hand == src))
		dead_carrier.dropItemToGround(src, TRUE)
	else if(!QDELETED(src))
		qdel(src)

/obj/item/nsfw_mob_holder/proc/on_held_resist(datum/source)
	SIGNAL_HANDLER
	if(!istype(source, /mob/living) || source != held_mob)
		return
	try_struggle_release(source)

/obj/item/nsfw_mob_holder/proc/on_held_death(datum/source, gibbing)
	SIGNAL_HANDLER
	if(!istype(source, /mob/living) || source != held_mob)
		return
	var/mob/living/dead_occupant = held_mob
	var/mob/living/holding_mob = carrier
	release_held_mob(TRUE)
	if(holding_mob && !QDELETED(holding_mob) && !QDELETED(dead_occupant))
		holding_mob.visible_message(span_warning("[dead_occupant] goes limp and slips from [holding_mob]'s grasp!"))

/obj/item/nsfw_mob_holder/proc/on_held_deleting(datum/source)
	SIGNAL_HANDLER
	if(source != held_mob)
		return
	// The occupant was deleted out from under us (gibbed, admin-deleted, ...).
	clear_held_state(held_mob)
	if(!deleting && !QDELETED(src))
		qdel(src)

/// Occupant uses Resist or a movement key while held. Starts a short, interruptible
/// struggle; success releases them to the floor and stops any held-mob action.
/obj/item/nsfw_mob_holder/proc/try_struggle_release(mob/living/occupant)
	set waitfor = FALSE
	if(struggling || releasing || QDELETED(src) || QDELETED(occupant) || held_mob != occupant)
		return FALSE
	if(occupant.incapacitated(TRUE))
		return FALSE
	struggling = TRUE
	var/mob/living/holding_mob = carrier
	occupant.visible_message(
		span_warning("[occupant] starts squirming against [holding_mob ? "[holding_mob]'s grip" : "the grip"]!"),
		span_notice("I start squirming out of [holding_mob ? "[holding_mob]'s grip" : "the grip"]..."),
		ignored_mob = holding_mob,
	)
	var/freed = do_after(occupant, HELD_MOB_STRUGGLE_TIME, FALSE, null, ignore_turf_checks = TRUE)
	struggling = FALSE
	if(!freed || QDELETED(src) || held_mob != occupant)
		return FALSE
	release_held_mob(TRUE)
	return TRUE

/obj/item/nsfw_mob_holder/relaymove(mob/living/user, direction)
	if(user != held_mob)
		return FALSE
	try_struggle_release(user)
	return TRUE

// NTF has no generic item container_resist hook; the held occupant can use the
// "Squirm in Grip" IC verb, relaymove, or the Squirm action instead.

// ---------------------------------------------------------------------------
// Squirm support (called by the held squirm action / IC verb)
// ---------------------------------------------------------------------------

/// One Squirm attempt by the held occupant against the mob holding them.
/// Drains the captor's stamina and can throw off an active Held anal/vaginal.
/// Returns TRUE if the attempt landed.
/obj/item/nsfw_mob_holder/proc/perform_squirm(mob/living/occupant, mob/living/captor)
	if(!istype(occupant) || !istype(captor) || QDELETED(occupant) || QDELETED(captor))
		return FALSE
	if(held_mob != occupant || loc != captor)
		return FALSE
	if(last_squirm_time + HELD_MOB_SQUIRM_COOLDOWN > world.time)
		return FALSE
	last_squirm_time = world.time

	var/leverage = 1
	var/occupant_size = max(1, occupant.mob_size + 1)
	var/captor_size = max(1, captor.mob_size + 1)
	leverage = clamp(occupant_size / captor_size, 0.1, 1)

	// Positive stamina loss tires both parties. The occupant pays for thrashing,
	// the captor loses grip from being kicked against.
	occupant.adjustStaminaLoss(HELD_MOB_SQUIRM_STAMINA_COST)
	captor.adjustStaminaLoss(HELD_MOB_SQUIRM_CAPTOR_STAMINA_DRAIN * leverage)

	if(occupant.sexcon && occupant.sexcon.do_message_signature("[type]-squirm"))
		occupant.visible_message(
			span_warning("[occupant] bucks and kicks against [captor]'s fingers."),
			span_warning("I buck and kick against [captor]'s fingers."),
			ignored_mob = captor,
		)
		to_chat(captor, span_warning("[occupant] bucks and kicks against your grip!"))

	var/datum/sex_action/running = captor.sexcon ? captor.sexcon.resolve_action(captor.sexcon.current_action) : null
	if(running && istype(running, /datum/sex_action/held_mob_fuck) && captor.sexcon.target == occupant)
		if(prob(HELD_MOB_SQUIRM_BREAK_CHANCE * leverage))
			captor.sexcon.try_stop_current_action()
			to_chat(captor, span_warning("[occupant] wrenches out of rhythm and I lose my grip on them!"))
			to_chat(occupant, span_notice("I throw [captor] off their stride!"))
			return TRUE
	return TRUE

#undef HELD_MOB_STRUGGLE_TIME
