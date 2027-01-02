// Normal pickup interaction for the module-only held-mob holder.
//
// NTF has no /obj/item/mob_holder, tiny species, can_be_held flag or combat
// mode drag pickup, so the reference's drag-scoop is exposed as a normal IC
// verb on the target mob instead. It keeps the reference's contract:
//   * only an adjacent living target that is smaller or equal in mob_size,
//   * the picker needs an empty active hand and must not be restrained/lying,
//   * the target must be on a turf and not buckled/anchored,
//   * a 2 second do_after gives the target and bystanders time to react,
//   * the holder item carries the mob on the picker's person until dropped,
//     destroyed, or someone dies, and the target can Resist or move to escape.
//
// Reference: J:\Gaming\SS13\rivermist-ref\code\modules\mob\living\living.dm:2557-2593

#define HELD_MOB_SCOOP_TIME (2 SECONDS)

/mob/living/verb/scoop_up_mob()
	set category = "IC"
	set name = "Scoop Up Mob"
	set desc = "Scoop a smaller living mob into your arms."
	set src in view(1)

	if(!isliving(usr))
		return
	try_scoop_up_mob(usr, src)

/// Pre-flight for Scoop Up Mob. Re-checked after the wind-up so two pickers
/// cannot create two holders for the same target.
/mob/living/proc/can_scoop_up_target(mob/living/user, mob/living/target, silent = FALSE)
	if(!ishuman(user))
		if(!silent)
			to_chat(user, span_warning("I need hands and a humanoid frame to scoop someone up!"))
		return FALSE
	if(!istype(target) || QDELETED(user) || QDELETED(target) || user == target)
		return FALSE
	if(user.stat != CONSCIOUS)
		if(!silent)
			to_chat(user, span_warning("I'm in no state to carry anyone."))
		return FALSE
	if(user.incapacitated())
		if(!silent)
			to_chat(user, span_warning("I can't use my hands right now!"))
		return FALSE
	if(user.lying_angle)
		if(!silent)
			to_chat(user, span_warning("I can't scoop anyone up while I'm lying down!"))
		return FALSE
	if(user.get_active_held_item())
		if(!silent)
			to_chat(user, span_warning("My hands are full!"))
		return FALSE
	if(!user.Adjacent(target))
		if(!silent)
			to_chat(user, span_warning("I need to be next to [target]."))
		return FALSE
	if(target.stat == DEAD)
		if(!silent)
			to_chat(user, span_warning("[target] is dead."))
		return FALSE
	if(target.buckled)
		if(!silent)
			to_chat(user, span_warning("[target] is buckled to something!"))
		return FALSE
	if(target.anchored)
		if(!silent)
			to_chat(user, span_warning("[target] is anchored in place!"))
		return FALSE
	if(!isturf(target.loc))
		if(!silent)
			to_chat(user, span_warning("[target] is inside something!"))
		return FALSE
	if(istype(target.loc, /obj/item/nsfw_mob_holder))
		if(!silent)
			to_chat(user, span_warning("[target] is already being carried!"))
		return FALSE
	if(target.mob_size > user.mob_size)
		if(!silent)
			to_chat(user, span_warning("[target] is too big for me to scoop up!"))
		return FALSE
	return TRUE

/// Starts the visible wind-up and, if it completes, puts the target in a holder.
/mob/living/proc/try_scoop_up_mob(mob/living/user, mob/living/target)
	if(!can_scoop_up_target(user, target))
		return FALSE
	user.visible_message(
		span_warning("[user] starts trying to scoop up [target]!"),
		span_warning("I start trying to scoop up [target]..."),
		ignored_mob = target,
	)
	to_chat(target, span_danger("[user] starts trying to scoop you up!"))
	if(!do_after(user, HELD_MOB_SCOOP_TIME, TRUE, target))
		return FALSE
	if(!can_scoop_up_target(user, target))
		return FALSE
	return mob_pickup(user, target)

/// Builds the holder only after the wind-up so aborted attempts cannot leak one.
/mob/living/proc/mob_pickup(mob/living/user, mob/living/target)
	if(!can_scoop_up_target(user, target))
		return FALSE
	var/obj/item/nsfw_mob_holder/holder = new(user.loc, target)
	if(QDELETED(holder))
		return FALSE
	if(!user.put_in_active_hand(holder))
		holder.release_held_mob(TRUE)
		return FALSE
	user.visible_message(
		span_warning("[user] scoops up [target]!"),
		span_warning("I scoop up [target]!"),
		ignored_mob = target,
	)
	to_chat(target, span_danger("[user] scoops you up into [user.p_their()] arms!"))
	return TRUE

// ---------------------------------------------------------------------------
// Occupant counterplay verb
// ---------------------------------------------------------------------------

/// Self verb for a held occupant who cannot easily target the captor through
/// the normal ERP panel while inside the holder. Runs the same Squirm logic as
/// the held_mob_squirm action.
/mob/living/verb/squirm_in_grip()
	set category = "IC"
	set name = "Squirm in Grip"
	set desc = "Thrash about to throw off whoever is holding you."

	if(!isliving(usr))
		return
	var/mob/living/user = usr
	var/obj/item/nsfw_mob_holder/holder = user.loc
	if(!istype(holder) || holder.held_mob != user)
		to_chat(user, span_notice("I'm not being held by anyone!"))
		return
	var/mob/living/captor = holder.loc
	if(!isliving(captor))
		to_chat(user, span_warning("Nobody is holding me!"))
		return
	var/datum/sex_action/held_mob_squirm/squirm = SEX_ACTION(/datum/sex_action/held_mob_squirm)
	if(!squirm)
		return
	squirm.try_squirm(user, captor)

#undef HELD_MOB_SCOOP_TIME
