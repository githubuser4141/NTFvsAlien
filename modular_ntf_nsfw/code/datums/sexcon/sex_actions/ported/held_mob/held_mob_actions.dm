// Held-mob actions adapted from Rivermist's held_mob action set.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\held_mob\base.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\held_mob\held_anal.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\held_mob\held_vaginal.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\held_mob\held_squirm.dm
//
// NTF adaptations:
//   * The reference's organ slots (ORGAN_SLOT_PENIS/ANUS/VAGINA) do not exist
//     here. This uses NTF's sexcon_has_penis/vagina/ass helpers and the human
//     anatomy vars instead.
//   * The reference's get_mob_weight() is absent; size mismatch comes from
//     NTF's mob_size tiers (MOB_SIZE_SMALL..MOB_SIZE_BIG).
//   * Held actions skip the controller's view/adjacency check because the
//     target is inside the carrier's holder item (see _base: check_proximity).
//     Target holes are checked for presence only (the reference only checked
//     organ presence); the carrier's cock must still be exposed.
//   * NTF's old action API has no handle_climax_message() hook, so climaxes are
//     announced and resolved directly in on_perform/apply_held_mob_thrust().
//   * Squirm normally needs a 2 second do_time, but NTF's action loop calls
//     do_mob() without IGNORE_INCAPACITATION and a handcuffed held mob counts as
//     incapacitated. Held squirm therefore resolves as an instant tick with a
//     holder-side cooldown (HELD_MOB_SQUIRM_COOLDOWN); the occupant can also use
//     the Squirm in Grip verb or Resist to escape.
//
// Scene metadata is set directly on the types (see scene_action_metadata.dm)
// so a held act can still take part in scene role/pattern matching when the
// carrier's target is linked to the held mob.

#define HELD_MOB_FUCK_BASE_PAIN 3
#define HELD_MOB_FUCK_SAFE_MISMATCH 1.5

/datum/sex_action/held_mob_fuck
	abstract_type = /datum/sex_action/held_mob_fuck
	name = "Held mob"
	check_same_tile = FALSE
	// Target is inside the carrier's active-hand holder item; view()/Adjacent()
	// cannot see them. get_holder_for() in can_perform() is the real proximity
	// and reach check.
	check_proximity = FALSE
	// Reference allows held actions while restrained (requires_free_hands =
	// FALSE). NTF's controller cannot pass IGNORE_RESTRAINTS, so do the check
	// explicitly here and allow handcuffed carriers, matching the reference.
	check_incapacitated = FALSE
	stamina_cost = 0.5
	do_time = 3 SECONDS
	menu_priority = 58
	require_user_penis = TRUE
	require_user_penis_exposed = TRUE
	heal_sex = TRUE

	/// NTF hole token: HOLE_VAGINA or HOLE_ASS (subclasses set this).
	var/hole_id = null

	// Scene metadata (see scene_action_metadata.dm).
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_user_slot = SEX_SCENE_SLOT_PENIS
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_user_zone_mask = SEX_UI_ZONE_GENITALS
	scene_target_zone_mask = SEX_UI_ZONE_GENITALS

/// Returns the carrier's active-hand holder if it is holding [target].
/datum/sex_action/held_mob_fuck/proc/get_holder_for(mob/living/user, mob/living/target)
	if(!ishuman(user) || !target || QDELETED(target))
		return null
	var/obj/item/nsfw_mob_holder/holder = user.get_active_held_item()
	if(!istype(holder) || QDELETED(holder) || holder.held_mob != target)
		return null
	return holder

/// Size mismatch from NTF mob_size tiers: equal sizes are a safe 1x, a smaller
/// held mob is correspondingly tighter. MOB_SIZE_SMALL=0 .. MOB_SIZE_BIG=3.
/datum/sex_action/held_mob_fuck/proc/get_size_mismatch(mob/living/user, mob/living/target)
	if(!user || !target)
		return 1
	var/user_size = max(1, user.mob_size + 1)
	var/target_size = max(1, target.mob_size + 1)
	return max(1, user_size / target_size)

/// Whether the held target has the needed hole (presence-only; the reference
/// did not require the held mob's clothes to be removed).
/datum/sex_action/held_mob_fuck/proc/target_has_hole(mob/living/target)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_target = target
	switch(hole_id)
		if(HOLE_VAGINA)
			return human_target.sexcon_has_vagina(FALSE)
		if(HOLE_ASS)
			return human_target.sexcon_has_ass(FALSE)
	return FALSE

/datum/sex_action/held_mob_fuck/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!get_holder_for(user, target))
		return FALSE
	if(!user.sexcon_has_penis(require_user_penis_exposed))
		return FALSE
	return target_has_hole(target)

/datum/sex_action/held_mob_fuck/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!ishuman(user) || !ishuman(target))
		return FALSE
	if(user.stat != CONSCIOUS || target.stat == DEAD)
		return FALSE
	if(!get_holder_for(user, target))
		return FALSE
	if(!meets_anatomy_requirements(user, target))
		return FALSE
	return target_has_hole(target)

/datum/sex_action/held_mob_fuck/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	if(user?.sexcon?.finished_check())
		return TRUE
	return FALSE

/// Announces and resolves an ONTO climax for a held mob. NTF's old ejaculate()
/// places its decal at the mob's loc; for a held mob that would be inside the
/// holder item, so this uses the reachable turf instead and still runs NTF's
/// normal drain/climax bookkeeping.
/datum/sex_action/held_mob_fuck/proc/do_held_onto_climax(mob/living/climaxer, mob/living/partner, message)
	if(!climaxer?.sexcon)
		return FALSE
	if(message)
		climaxer.visible_message(span_lovebold(message))
	climaxer.sexcon.handle_ejaculation_drain(partner)
	var/turf/climax_turf = get_turf(climaxer)
	if(climax_turf)
		playsound(climax_turf, 'modular_ntf_nsfw/sound/misc/mat/endout.ogg', 50, TRUE, 7, ignore_walls = FALSE)
		if(!isrobot(climaxer))
			if(climaxer.gender == MALE)
				new /obj/effect/decal/cleanable/blood/splatter/cum(climax_turf)
			else
				new /obj/effect/decal/cleanable/blood/splatter/girlcum(climax_turf)
		else
			new /obj/effect/decal/cleanable/blood/splatter/robotcum(climax_turf)
	climaxer.sexcon.after_ejaculation()
	return TRUE

/datum/sex_action/held_mob_fuck/proc/get_user_climax_message(mob/living/user, mob/living/target)
	return "[user] finishes inside [target]!"

/datum/sex_action/held_mob_fuck/proc/get_target_climax_message(mob/living/user, mob/living/target)
	return "[target] shudders and spills over [user]'s hands!"

/// Shared thrust tick: the carrier's cock gets its pleasure; the held target's
/// hole gets pleasure and pain scaled by the mob_size mismatch. The carrier's
/// climax goes INTO the target; the target's climax spills onto the carrier.
/datum/sex_action/held_mob_fuck/proc/apply_held_mob_thrust(mob/living/carbon/human/user, mob/living/carbon/human/target)
	if(!user?.sexcon || !target?.sexcon)
		return FALSE
	var/mismatch = get_size_mismatch(user, target)
	var/pleasure = 2 * min(mismatch, 2)

	user.sexcon.perform_sex_action(user, pleasure, 0, TRUE, pleasure)
	if(user.sexcon.check_active_ejaculation())
		user.visible_message(span_lovebold(get_user_climax_message(user, target)))
		user.sexcon.cum_into(FALSE, target)

	user.sexcon.perform_sex_action(target, 2, HELD_MOB_FUCK_BASE_PAIN * mismatch, FALSE, 2)
	if(target.sexcon.check_active_ejaculation())
		do_held_onto_climax(target, user, get_target_climax_message(user, target))

	if(mismatch > HELD_MOB_FUCK_SAFE_MISMATCH && prob(20))
		to_chat(target, span_userdanger("[user] is far too big for me - it hurts!"))
	return TRUE

// --- Held anal -----------------------------------------------------------------------------------

/datum/sex_action/held_mob_fuck/anal
	name = "Held anal"
	hole_id = HOLE_ASS
	scene_target_slot = SEX_SCENE_SLOT_ANUS

/datum/sex_action/held_mob_fuck/anal/get_user_climax_message(mob/living/user, mob/living/target)
	return "[user] empties themselves into [target]!"

/datum/sex_action/held_mob_fuck/anal/get_target_climax_message(mob/living/user, mob/living/target)
	return "[target] spills over [user]'s hands while held!"

/datum/sex_action/held_mob_fuck/anal/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	if(!get_holder_for(user, target))
		return
	user.visible_message(span_warning("[user] forces [target] down onto [user.p_their()] cock!"))
	to_chat(target, span_warning("[user] forces me down onto [user.p_their()] cock!"))
	sexcon_play_sound(user, pick(list(
		'modular_ntf_nsfw/sound/misc/mat/insert (1).ogg',
		'modular_ntf_nsfw/sound/misc/mat/insert (2).ogg',
	)), 20)

/datum/sex_action/held_mob_fuck/anal/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!get_holder_for(user, target))
		return
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] pumps [target] along [user.p_their()] cock."))
	sexcon_play_sound(user, 'modular_ntf_nsfw/sound/misc/mat/segso.ogg', 50)
	apply_held_mob_thrust(user, target)

/datum/sex_action/held_mob_fuck/anal/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	if(QDELETED(user) || QDELETED(target))
		return
	user.visible_message(span_warning("[user] pulls [target] free with a wet sound."))

// --- Held vaginal --------------------------------------------------------------------------------

/datum/sex_action/held_mob_fuck/vaginal
	name = "Held vaginal"
	hole_id = HOLE_VAGINA
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/held_mob_fuck/vaginal/get_user_climax_message(mob/living/user, mob/living/target)
	return "[user] fills [target] to bursting!"

/datum/sex_action/held_mob_fuck/vaginal/get_target_climax_message(mob/living/user, mob/living/target)
	return "[target] creams themselves around [user]'s cock while held!"

/datum/sex_action/held_mob_fuck/vaginal/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	if(!get_holder_for(user, target))
		return
	user.visible_message(span_warning("[user] presses [target] down onto [user.p_their()] cock!"))
	to_chat(target, span_warning("[user] presses me down onto [user.p_their()] cock!"))
	sexcon_play_sound(user, pick(list(
		'modular_ntf_nsfw/sound/misc/mat/insert (1).ogg',
		'modular_ntf_nsfw/sound/misc/mat/insert (2).ogg',
	)), 20)

/datum/sex_action/held_mob_fuck/vaginal/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(!get_holder_for(user, target))
		return
	if(user.sexcon.do_message_signature("[type]"))
		user.visible_message(user.sexcon.spanify_force("[user] [user.sexcon.get_generic_force_adjective()] works [target] up and down [user.p_their()] cock like a toy."))
	sexcon_play_sound(user, 'modular_ntf_nsfw/sound/misc/mat/segso.ogg', 50)
	apply_held_mob_thrust(user, target)

/datum/sex_action/held_mob_fuck/vaginal/on_finish(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	if(QDELETED(user) || QDELETED(target))
		return
	user.visible_message(span_warning("[user] lifts [target] off [user.p_their()] cock."))

// --- Held squirm (occupant counterplay) ----------------------------------------------------------

/// Occupant's counterplay. Not an escape: Resist / Squirm in Grip own getting out.
/// This is for making the carrier regret the grip: drains the carrier's stamina
/// and can throw off an active Held anal/vaginal.
/datum/sex_action/held_mob_squirm
	name = "Squirm"
	check_same_tile = FALSE
	check_proximity = FALSE
	check_incapacitated = FALSE
	heal_sex = FALSE
	continous = FALSE
	stamina_cost = 0
	// NTF's action loop cannot pass IGNORE_INCAPACITATION to do_mob(). A
	// handcuffed held mob must still be able to Squirm, so this is an instant
	// tick limited by HELD_MOB_SQUIRM_COOLDOWN on the holder instead of a
	// 2 second wind-up (see header).
	do_time = 0
	menu_priority = 62

/datum/sex_action/held_mob_squirm/proc/get_captor_holder(mob/living/user, mob/living/target)
	if(!user || !target || QDELETED(user) || QDELETED(target))
		return null
	var/obj/item/nsfw_mob_holder/holder = user.loc
	if(!istype(holder) || QDELETED(holder) || holder.held_mob != user)
		return null
	if(holder.loc != target)
		return null
	return holder

/datum/sex_action/held_mob_squirm/shows_on_menu(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	return get_captor_holder(user, target) != null

/datum/sex_action/held_mob_squirm/can_perform(mob/living/carbon/user, mob/living/carbon/target)
	if(user == target)
		return FALSE
	if(!isliving(user) || !isliving(target))
		return FALSE
	if(user.stat != CONSCIOUS || target.stat == DEAD)
		return FALSE
	return get_captor_holder(user, target) != null

/datum/sex_action/held_mob_squirm/is_finished(mob/living/carbon/user, mob/living/carbon/target)
	var/obj/item/nsfw_mob_holder/holder = get_captor_holder(user, target)
	if(!holder)
		return TRUE
	if(holder.last_squirm_time + HELD_MOB_SQUIRM_COOLDOWN > world.time)
		return TRUE
	return FALSE

/datum/sex_action/held_mob_squirm/on_start(mob/living/carbon/user, mob/living/carbon/target)
	. = ..()
	var/obj/item/nsfw_mob_holder/holder = get_captor_holder(user, target)
	if(!holder)
		return
	if(holder.last_squirm_time + HELD_MOB_SQUIRM_COOLDOWN > world.time)
		to_chat(user, span_warning("I'm still catching my breath!"))
		return
	user.visible_message(
		span_warning("[target]'s hand jerks as [user] thrashes inside it!"),
		span_warning("I thrash inside [target]'s grip!"),
		ignored_mob = target,
	)
	to_chat(target, span_warning("[user] thrashes inside my grip!"))

/datum/sex_action/held_mob_squirm/on_perform(mob/living/carbon/user, mob/living/carbon/target)
	try_squirm(user, target)

/// Shared with the Squirm in Grip verb. Returns TRUE when the attempt landed.
/datum/sex_action/held_mob_squirm/proc/try_squirm(mob/living/user, mob/living/target)
	var/obj/item/nsfw_mob_holder/holder = get_captor_holder(user, target)
	if(!holder)
		return FALSE
	if(holder.last_squirm_time + HELD_MOB_SQUIRM_COOLDOWN > world.time)
		return FALSE
	return holder.perform_squirm(user, target)

#undef HELD_MOB_FUCK_BASE_PAIN
#undef HELD_MOB_FUCK_SAFE_MISMATCH
