// Focused checks for held-mob actions and the bellyriding harness.

/datum/unit_test/ntf_held_mob_actions
	focus = FALSE

/datum/unit_test/ntf_held_mob_actions/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/carrier = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/held = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	carrier.stat = CONSCIOUS
	held.stat = CONSCIOUS
	carrier.gender = MALE
	carrier.cock = "human"
	carrier.vagina = null
	carrier.testicles = null
	held.gender = FEMALE
	held.vagina = "human"
	held.ass = "pair"
	held.ass_size = 2
	carrier.drop_all_held_items()

	if(!carrier.can_scoop_up_target(carrier, held))
		return Fail("A human carrier could not preflight scooping an equal-size human.")
	if(!carrier.mob_pickup(carrier, held))
		return Fail("mob_pickup() failed.")
	var/obj/item/nsfw_mob_holder/holder = carrier.get_active_held_item()
	if(!istype(holder))
		return Fail("Pickup did not leave a mob holder in the active hand.")
	if(holder.held_mob != held || held.loc != holder)
		return Fail("Holder did not contain the picked-up mob.")
	if(get_turf(held) != null && !isturf(held.loc))
		// held.loc is the item; find_release_destination should still resolve a turf.
		if(!holder.find_release_destination())
			return Fail("Held mob had no reachable release turf.")

	var/datum/sex_action/held_mob_fuck/anal = GLOB.sex_actions[/datum/sex_action/held_mob_fuck/anal]
	var/datum/sex_action/held_mob_fuck/vaginal = GLOB.sex_actions[/datum/sex_action/held_mob_fuck/vaginal]
	var/datum/sex_action/held_mob_squirm/squirm = GLOB.sex_actions[/datum/sex_action/held_mob_squirm]
	if(!anal || !vaginal || !squirm)
		return Fail("Held-mob actions were not registered in GLOB.sex_actions.")
	if(anal.name != "Held anal" || vaginal.name != "Held vaginal" || squirm.name != "Squirm")
		return Fail("Held-mob action names are wrong.")
	if(!anal.shows_on_menu(carrier, held) || !anal.can_perform(carrier, held))
		return Fail("Held anal did not show/perform for a carrier holding a target with an ass.")
	if(!vaginal.shows_on_menu(carrier, held) || !vaginal.can_perform(carrier, held))
		return Fail("Held vaginal did not show/perform for a carrier holding a target with a vagina.")
	if(anal.can_perform(held, carrier))
		return Fail("Held anal allowed the held mob to perform on the carrier.")
	if(anal.can_perform(carrier, carrier))
		return Fail("Held anal allowed self-targeting.")

	var/arousal_before = carrier.sexcon.arousal
	anal.on_start(carrier, held)
	anal.on_perform(carrier, held)
	if(carrier.sexcon.arousal <= arousal_before)
		return Fail("Held anal on_perform did not raise the carrier's arousal.")
	anal.on_finish(carrier, held)

	// The occupant can counterplay with Squirm while inside the holder.
	if(!squirm.shows_on_menu(held, carrier) || !squirm.can_perform(held, carrier))
		return Fail("Squirm did not show/perform for the held mob against its captor.")
	if(!holder.perform_squirm(held, carrier))
		return Fail("Holder Squirm rejected the first attempt.")
	if(holder.perform_squirm(held, carrier))
		return Fail("Holder Squirm ignored its cooldown.")

	// Dropping or deleting the holder releases the mob to a real turf.
	holder.release_held_mob(TRUE)
	if(held.loc == holder || !isturf(held.loc))
		return Fail("Releasing the holder did not place the mob on a turf.")
	if(!QDELETED(holder))
		return Fail("Released holder was not deleted.")

	// Pickup/remove again, then test dropping the carrier's item.
	if(!carrier.mob_pickup(carrier, held))
		return Fail("Second pickup failed after release.")
	var/obj/item/nsfw_mob_holder/second_holder = carrier.get_active_held_item()
	if(!istype(second_holder) || second_holder.held_mob != held)
		return Fail("Second holder did not claim the mob.")
	carrier.dropItemToGround(second_holder)
	if(held.loc == second_holder || !isturf(held.loc))
		return Fail("Dropping the holder did not spill the mob onto a turf.")
	if(!QDELETED(second_holder))
		return Fail("Dropped holder was not deleted.")

/datum/unit_test/ntf_bellyriding_harness
	focus = FALSE

/datum/unit_test/ntf_bellyriding_harness/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/wearer = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	wearer.stat = CONSCIOUS
	victim.stat = CONSCIOUS
	wearer.gender = MALE
	wearer.cock = "human"
	wearer.vagina = null
	victim.gender = FEMALE
	victim.vagina = "human"
	victim.ass = "pair"
	victim.ass_size = 2

	var/obj/item/clothing/under/lewd/gear_harness/harness = allocate(/obj/item/clothing/under/lewd/gear_harness)
	wearer.equip_to_slot(harness, SLOT_W_UNIFORM)
	if(wearer.w_uniform != harness)
		return Fail("Gear harness did not equip to the uniform slot.")
	var/datum/component/bellyriding/comp = wearer.GetComponent(/datum/component/bellyriding)
	if(!comp)
		return Fail("Equipping the gear harness did not add the bellyriding component.")
	if(comp.harness != harness)
		return Fail("Bellyriding component did not record its harness.")

	// Without restraints, fastening must be rejected.
	if(comp.can_buckle_victim(victim, wearer, TRUE))
		return Fail("Harness fastening accepted an unrestrained victim.")

	var/obj/item/restraints/handcuffs/cuffs = allocate(/obj/item/restraints/handcuffs)
	victim.equip_to_slot(cuffs, SLOT_HANDCUFFED)
	if(!victim.handcuffed)
		return Fail("Test setup: handcuffs did not equip to the victim.")
	if(!comp.can_buckle_victim(victim, wearer, TRUE))
		return Fail("Harness fastening rejected a handcuffed victim.")

	if(!comp.strap_victim(victim, wearer))
		return Fail("strap_victim() failed.")
	if(comp.current_victim != victim)
		return Fail("Component did not record the strapped victim.")
	if(victim.buckled != wearer)
		return Fail("Victim was not buckled to the harness wearer.")
	if(!victim.notransform)
		return Fail("Strapped victim was not held in place.")

	var/datum/sex_action/bellyriding/groin_rub/grind = GLOB.sex_actions[/datum/sex_action/bellyriding/groin_rub]
	var/datum/sex_action/bellyriding/anal/anal = GLOB.sex_actions[/datum/sex_action/bellyriding/anal]
	var/datum/sex_action/bellyriding/vaginal/vaginal = GLOB.sex_actions[/datum/sex_action/bellyriding/vaginal]
	if(!grind || !anal || !vaginal)
		return Fail("Bellyriding actions were not registered in GLOB.sex_actions.")
	if(!grind.shows_on_menu(wearer, victim) || !grind.can_perform(wearer, victim))
		return Fail("Bellyriding Grind did not show/perform for the linked pair.")
	if(!anal.shows_on_menu(wearer, victim) || !anal.can_perform(wearer, victim))
		return Fail("Bellyriding Anal did not show/perform for the linked pair.")
	if(!vaginal.shows_on_menu(wearer, victim) || !vaginal.can_perform(wearer, victim))
		return Fail("Bellyriding Vaginal did not show/perform for the linked pair.")
	if(grind.shows_on_menu(victim, wearer) || grind.can_perform(victim, wearer))
		return Fail("A strapped victim was allowed to drive the bellyriding action.")

	comp.unbuckle_victim()
	if(comp.current_victim)
		return Fail("Unbuckling did not clear the strapped victim.")
	if(victim.buckled)
		return Fail("Unbuckling did not detach the victim from the wearer.")
	if(grind.shows_on_menu(wearer, victim) || grind.can_perform(wearer, victim))
		return Fail("Bellyriding actions remained available after unbuckling.")

	// Taking the harness off removes the component.
	harness.unequipped(wearer, SLOT_W_UNIFORM)
	if(wearer.GetComponent(/datum/component/bellyriding))
		return Fail("Unequipping the gear harness did not remove the bellyriding component.")
