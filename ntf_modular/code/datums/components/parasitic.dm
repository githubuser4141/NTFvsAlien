//by vide noir

/datum/component/parasitic_clothing
	var/implant_delay = 29.9 SECONDS
	var/hivenumber = XENO_HIVE_NORMAL
	var/fixed_opening = null
	var/mob/living/carbon/human/wearer = null
	var/atom/origin = null
	COOLDOWN_DECLARE(implant_cooldown)

/datum/component/parasitic_clothing/Destroy(force, silent)
	QDEL_NULL(implant_cooldown)
	wearer = null
	return ..()

/datum/component/parasitic_clothing/Initialize(_hivenumber, _fixed_opening)
	. = ..()
	hiveify(_hivenumber, _fixed_opening)

/datum/component/parasitic_clothing/proc/hiveify(_hivenumber, _fixed_opening)
	if(_hivenumber)
		hivenumber = _hivenumber
	if(_fixed_opening)
		fixed_opening = _fixed_opening
	var/datum/hive_status/hive = GLOB.hive_datums[hivenumber]
	if(isclothing(parent))
		var/obj/item/clothing/cparent = parent
		cparent.color = hive.color
		cparent.update_icon(UPDATE_ICON)

/datum/component/parasitic_clothing/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_ITEM_EQUIPPED, PROC_REF(equipped))
	RegisterSignal(parent, COMSIG_ITEM_UNEQUIPPED, PROC_REF(dropped))

/datum/component/parasitic_clothing/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_UNEQUIPPED)

/datum/component/parasitic_clothing/proc/equipped(datum/source, mob/equipper, slot)
	SIGNAL_HANDLER
	if(slot != SLOT_L_HAND && slot != SLOT_R_HAND)
		wearer = equipper
		wearer.visible_message(span_warning("[parent] attaches itself to [wearer]!"),
				span_warning("[parent] attaches itself to you!"),
				span_notice("You hear rustling."))
		ADD_TRAIT(parent, TRAIT_NODROP, "parasite_trait")
		RegisterSignal(wearer, COMSIG_LIVING_IGNITED, PROC_REF(burn_moment))
		COOLDOWN_START(src, implant_cooldown, implant_delay) // so it dont instant egg
		START_PROCESSING(SSslowprocess, src)
	else
		dropped(source, equipper)


/datum/component/parasitic_clothing/proc/dropped(datum/source, mob/user)
	SIGNAL_HANDLER
	STOP_PROCESSING(SSslowprocess, src)
	UnregisterSignal(wearer, COMSIG_LIVING_IGNITED, PROC_REF(burn_moment))
	wearer = null
	REMOVE_TRAIT(parent, TRAIT_NODROP, "parasite_trait")

/datum/component/parasitic_clothing/proc/burn_moment(datum/source, fire_stacks)
	SIGNAL_HANDLER
	if(wearer)
		wearer.visible_message(span_warning("[parent] emits a screech and detaches from [wearer]!"),
				span_warning("[parent] screeches and detaches from you!"),
				span_notice("You hear screeching."))
		REMOVE_TRAIT(parent, TRAIT_NODROP, "parasite_trait")
		playsound(wearer.loc, 'sound/voice/alien/facehugger_dies.ogg', 25, 1)
		wearer.dropItemToGround(parent, TRUE)
		wearer = null
	qdel(parent)

/datum/component/parasitic_clothing/process()
	if(!wearer)
		STOP_PROCESSING(SSslowprocess, src)
		return
	if(wearer.stat == DEAD)
		return
	//wheel of press
	var/target_opening = pick(OPENING_LIST)
	if(wearer.gender != FEMALE && target_opening == OPENING_CANAL)
		target_opening = OPENING_POSTERIOR
	if(fixed_opening)
		target_opening = fixed_opening
	var/flags = CONTACTPREF_ALL
	if(wearer?.client)
		flags = wearer.client.prefs.contact_pref_flags
	if(flags & CONTACTPREF_TENDRIL_NEST)
		if(COOLDOWN_FINISHED(src, implant_cooldown))
			COOLDOWN_START(src, implant_cooldown, implant_delay)
			if(!(wearer.status_flags & XENO_HOST))
				wearer.visible_message(span_xenonotice("[parent] roughly pushes a tendril into [wearer]'s [target_opening], a round swelling visibly sliding through it as it inserts an egg into [wearer]!"),
				span_xenonotice("[parent] roughly pushes a tendril into your [target_opening], a round swelling visibly sliding through it as it inserts an egg into you!"),
				span_notice("You hear squelching."), 3)
				playsound(wearer, 'ntf_modular/sound/misc/mat/endin.ogg', 50, TRUE, 5, ignore_walls = FALSE)
				implant_embryo(wearer, target_opening, force_xenohive = hivenumber)
			else
				wearer.visible_message(span_love("[parent]'s tendril pumps globs slightly acidic fluid into [wearer]'s [target_opening]!"),
				span_love("[parent] tendril pumps globs of slightly acidic fluid into your [target_opening]!"),
				span_love("You hear spurting."), 3)
				playsound(wearer, 'ntf_modular/sound/misc/mat/endin.ogg', 50, TRUE, 5, ignore_walls = FALSE)
			wearer.reagents.add_reagent(/datum/reagent/consumable/nutriment/fluid/xeno, 3)
			wearer.reagents.add_reagent(/datum/reagent/toxin/acid/xeno_fluid, 1)
			if(wearer.reagents.get_reagent_amount(/datum/reagent/medicine/tricordrazine) < 4)
				wearer.reagents.add_reagent(/datum/reagent/medicine/tricordrazine, 2)
			if(wearer.reagents.get_reagent_amount(/datum/reagent/medicine/spaceacillin) < 2)
				wearer.reagents.add_reagent(/datum/reagent/medicine/spaceacillin, 2)
		else
			wearer.visible_message(span_love("[parent] roughly pushes a tendril into [wearer]'s [target_opening]!"),
			span_love("[parent] roughly pushes a tendril into your [target_opening]!"),
			span_love("You hear squelching."), 3)
			wearer.adjustStaminaLoss(2)
			playsound(wearer, 'ntf_modular/sound/misc/mat/segso.ogg', 50, TRUE, 5, ignore_walls = FALSE)
			wearer.contact.adjust_excitation(5)
	else //snowflake normal way
		if(COOLDOWN_FINISHED(src, implant_cooldown))
			COOLDOWN_START(src, implant_cooldown, implant_delay)
			if(!(wearer.status_flags & XENO_HOST))
				wearer.visible_message(span_xenonotice("[parent] impales [wearer] with a sharp tendril, implanting something!"),
				span_xenonotice("[parent] impales you with a sharp tendril, implanting something!"),
				span_notice("You hear stabbing."), 1)
			else
				wearer.visible_message(span_love("[parent]'s tendril injects acid into [wearer]!"),
				span_love("[parent]'s injects a sizzling reagent into you!"),
				span_love("You hear injecting."), 1)
				wearer.reagents.add_reagent(/datum/reagent/consumable/nutriment/fluid/xeno, 3)
				wearer.reagents.add_reagent(/datum/reagent/toxin/acid/xeno_fluid, 1)
		else
			wearer.visible_message(span_love("[parent] constraints [wearer]'s airway!"),
			span_love("[parent] constraints your airway!"),
			span_love("You hear choking."), 1)
			wearer.adjustOxyLoss(1)
			wearer.adjustStaminaLoss(2)
