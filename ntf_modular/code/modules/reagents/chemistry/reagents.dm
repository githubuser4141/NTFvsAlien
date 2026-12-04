/datum/reagent/consumable/nutriment/fluid
	name = "Humanoid Fluid"
	description = "Fluid, somehow is supposedly imbued with intimate magic, used in reproduction, fun and intimate healing."
	nutriment_factor = 1
	color = "#dadada"
	custom_metabolism = REAGENTS_METABOLISM
	reagent_ui_priority =  REAGENT_UI_MUNDANE
	brute_heal = 1
	burn_heal = 1
	blood_gain = 0.4

/datum/reagent/toxin/acid/xeno_fluid
	name = "Acidic Fluid"
	description = "The acidic fluid supposed to be nutrition source for xenomorph fluid, now burning pain inside people, thankfully it's not potent as regular acid."
	color = "#9bd19aff"
	toxpwr = 0.5
	meltprob = 0

/datum/reagent/toxin/acid/xeno_fluid/sfw
	name = "Corrosive Secretion"
	description = "Acidic xenomorphic liquid, corrosive."

/datum/reagent/consumable/milk/xeno
	name = "Xenomorphic Milk"
	description = "An opaque greenish liquid produced by the mammary glands of xenomorphs."
	color = "#c4e2c4"
	taste_description = "fizzy milk"
	reagent_ui_priority =  REAGENT_UI_MUNDANE

/datum/reagent/consumable/nutriment/fluid/xeno
	name = "Xenomorphic Fluid"
	description = "Xeno fluid, not directly harmful when not ejected alongside acid like most xenomorphs do."
	nutriment_factor = 2
	color = "#9bd19a"
	reagent_ui_priority =  REAGENT_UI_MUNDANE
	brute_heal = 1.2
	burn_heal = 1.2
	blood_gain = 0.4

/datum/reagent/consumable/nutriment/fluid/xeno/sfw
	name = "Nutrient Slush"
	description = "Nutrient slush fed by a xenomorph to keep their hosts alive for a while..."

//generates genetic material
/datum/reagent/consumable/nutriment/fluid/xeno/strong
	name = "Xenomorphic Fluid"
	description = "Xeno fluid, not directly harmful when not ejected alongside acid like most xenomorphs do."
	nutriment_factor = 2
	color = "#9bd19a"
	reagent_ui_priority =  REAGENT_UI_MUNDANE
	brute_heal = 1.2
	burn_heal = 1.2
	blood_gain = 0.4

/datum/reagent/consumable/milk/human
	name = "Human Milk"
	description = "An opaque white liquid from the mammary glands of a human being."
	color = "#ebebeb"
	taste_description = "warm milk"
	reagent_ui_priority =  REAGENT_UI_MUNDANE

/datum/reagent/consumable/nutriment/fluid/xeno/resin
	name = "Xenomorphic Resin"
	description = "Strange xenomorph outflow thet numbs the victim, slowing them and also it's extremely hard to clean from orifices due how sticky it is."
	nutriment_factor = 1
	color = "#360242"
	custom_metabolism = REAGENTS_METABOLISM * 0.5
	reagent_ui_priority =  REAGENT_UI_MUNDANE
	brute_heal = 1.4
	burn_heal = 1.4
	blood_gain = 0.2

/datum/reagent/consumable/nutriment/fluid/xeno/resin/sfw
	name = "Xenomorphic Resin"
	description = "Strange xenomorph resin thet numbs the victim, slowing them. Hard to remove."

/datum/reagent/consumable/nutriment/fluid/xeno/resin/on_mob_life(mob/living/L, metabolism)
	L.reagent_pain_modifier += PAIN_REDUCTION_VERY_HEAVY
	if(prob(50))
		L.heal_limb_damage(brute_heal, burn_heal)
	if(iscarbon(L))
		var/mob/living/carbon/C = L
		if(C.get_blood_volume() < BLOOD_VOLUME_NORMAL)
			C.adjust_blood_volume(blood_gain)
		C.add_slowdown(0.2,2)

	return ..()

/datum/reagent/consumable/nutriment/fluid/girl
	name = "Female Lubricant"
	description = "Canalfluid, less potent than fluid for some reason but still somehow is imbued with magic, used in reproduction aid, fun and intimate healing."
	nutriment_factor = 1
	brute_heal = 0.75
	burn_heal = 0.75
	blood_gain = 0.7
	color = "#dadada63"

// Start of various fluid research options, for squad sluts, or for med researchers

/datum/chemical_reaction/milkresearch
	results = null
	required_reagents = list(/datum/reagent/consumable/milk/human = 10)
	required_catalysts = list(/datum/reagent/medicine/lemoline = 5)

/datum/chemical_reaction/milkresearch/on_reaction(datum/reagents/holder, created_volume)
	var/location = get_turf(holder.get_holder())
	new /obj/item/research_resource/humanfluid(location)

/datum/chemical_reaction/girlresearch
	results = null
	required_reagents = list(/datum/reagent/consumable/nutriment/fluid/girl = 10)
	required_catalysts = list(/datum/reagent/medicine/lemoline = 5)

/datum/chemical_reaction/girlresearch/on_reaction(datum/reagents/holder, created_volume)
	var/location = get_turf(holder.get_holder())
	new /obj/item/research_resource/humanfluid(location)

/datum/chemical_reaction/boyresearch
	results = null
	required_reagents = list(/datum/reagent/consumable/nutriment/fluid = 10)
	required_catalysts = list(/datum/reagent/medicine/lemoline = 5)

/datum/chemical_reaction/boyresearch/on_reaction(datum/reagents/holder, created_volume)
	var/location = get_turf(holder.get_holder())
	new /obj/item/research_resource/humanfluid(location)

/datum/chemical_reaction/xoyresearch
	results = null
	required_reagents = list(/datum/reagent/consumable/nutriment/fluid/xeno/strong = 30)
	required_catalysts = list(/datum/reagent/medicine/lemoline = 5)

/datum/chemical_reaction/xoyresearch/on_reaction(datum/reagents/holder, created_volume)
	var/location = get_turf(holder.get_holder())
	new /obj/item/research_resource/xenofluid(location)

/datum/chemical_reaction/xirlresearch
	results = null
	required_reagents = list(/datum/reagent/consumable/milk/xeno = 30)
	required_catalysts = list(/datum/reagent/medicine/lemoline = 5)

/datum/chemical_reaction/xirlresearch/on_reaction(datum/reagents/holder, created_volume)
	var/location = get_turf(holder.get_holder())
	new /obj/item/research_resource/xenofluid(location)

// End of various fluid based researches

///ADRENALINE, basically old synaptizine with buffs?
/datum/reagent/medicine/adrenaline
	name = "Adrenaline"
	description = "Gotta go fast!"
	color = "#f14a17"
	overdose_threshold = REAGENTS_OVERDOSE/5
	overdose_crit_threshold = REAGENTS_OVERDOSE_CRITICAL/5
	scannable = TRUE
	custom_metabolism = REAGENTS_METABOLISM * 0.5
	purge_rate = 5

/datum/reagent/medicine/adrenaline/on_mob_add(mob/living/carbon/human/L, metabolism)
	if(TIMER_COOLDOWN_RUNNING(L, name))
		return
	L.adjustStaminaLoss(-30 * effect_str)
	to_chat(L, span_userdanger("You feel a burst of energy as the adrenaline courses through you!!"))

	if(L.health < L.health_threshold_crit && volume >= 3)
		to_chat(L, span_userdanger("Power flows through your veins!"))
		L.adjustBruteLoss(-L.getBruteLoss(TRUE) * 0.40)
		L.jitter(5)

/datum/reagent/medicine/adrenaline/on_mob_life(mob/living/L, metabolism)
	L.reagent_shock_modifier += PAIN_REDUCTION_MEDIUM
	L.adjustDrowsyness(-0.5 SECONDS)
	L.AdjustUnconscious(-2 SECONDS)
	L.AdjustStun(-2 SECONDS)
	L.AdjustParalyzed(-2 SECONDS)
	L.adjustToxLoss(0.8 * effect_str)
	L.hallucination = max(0, L.hallucination - 10)
	switch(current_cycle)
		if(1 to 10)
			L.adjustStaminaLoss(-7.5 * effect_str)
		if(11 to 40)
			L.adjustStaminaLoss((current_cycle*0.75 - 14)*effect_str)
		if(41 to INFINITY)
			L.adjustStaminaLoss(15 * effect_str)
	return ..()

/datum/reagent/medicine/adrenaline/overdose_process(mob/living/L, metabolism)
	L.apply_damage(effect_str, TOX)

/datum/reagent/medicine/adrenaline/overdose_crit_process(mob/living/L, metabolism)
	L.apply_damages(effect_str, effect_str, effect_str)

/datum/reagent/medicine/adrenaline/on_mob_delete(mob/living/L, metabolism)
	to_chat(L, span_userdanger("The room spins as your adrenaline starts to wear off!"))
	TIMER_COOLDOWN_START(L, name, 60 SECONDS)

//aphrotoxin
/datum/reagent/toxin/xeno_aphrotoxin
	name = "Aphrotoxin"
	description = "An aphrodisiac made naturally by some xenos, it is used to disorient hosts and eventually break their minds on sustained use. Very dangerous and slow to metabolise."
	reagent_state = LIQUID
	color = COLOR_TOXIN_APHROTOXIN
	overdose_threshold = 10000
	scannable = TRUE
	custom_metabolism = REAGENTS_METABOLISM*0.2
	toxpwr = 0
	var/mob/living/carbon/debuff_owner
	var/obj/effect/abstract/particle_holder/particle_holder
	var/mob/living/carbon/human/debuff_ownerhuman
	var/clothesundoed = 0
	var/neuro_stun_cd

/particles/aphrodisiac
	icon = 'ntf_modular/icons/effects/particles/generic_particles.dmi'
	icon_state = "heart"
	width = 100
	height = 100
	count = 1000
	spawning = 4
	lifespan = 9
	fade = 10
	grow = 0.2
	velocity = list(0, 0)
	position = generator(GEN_SPHERE, 10, 10, NORMAL_RAND)
	drift = generator(GEN_VECTOR, list(0, -0.15), list(0, 0.15))
	gravity = list(0, 0.4)
	scale = generator(GEN_VECTOR, list(0.3, 0.3), list(0.9,0.9), NORMAL_RAND)
	rotation = 0
	color = "#b002db"

/datum/reagent/toxin/xeno_aphrotoxin/on_mob_life(mob/living/L, metabolism)
	if(debuff_owner)
		particle_holder.particles.spawning = 1 + round(debuff_owner.reagents.get_reagent_amount(/datum/reagent/toxin/xeno_aphrotoxin) / 4)
	var/excitation_to_add = 5
	var/power = 0 //stamina damage to do
	var/flags = CONTACTPREF_ALL
	if(L?.client)
		flags = L.client.prefs.contact_pref_flags
	if(L.contact)
		excitation_to_add += min(25, (L.reagents.get_reagent_amount(/datum/reagent/toxin/xeno_aphrotoxin)))
		switch(L.contact.excitation)
			if(1 to MAX_EXCITATION*0.3)
				if(prob(15))
					if(flags & CONTACTPREF_APHRO)
						to_chat(L, span_warning("You feel your [L.gender==MALE ? "protrusion throb a little," : "canal get a bit wet,"] distracting you.") )
					else
						to_chat(L, span_warning("You off...") )
			if(MAX_EXCITATION*0.3 to MAX_EXCITATION*0.5)
				if(prob(15))
					if(flags & CONTACTPREF_APHRO)
						to_chat(L, span_warning("You feel your [L.gender==MALE ? "protrusion harden and throb." : "canal drip down your legs."] your knees feel weak!") )
					else
						to_chat(L, span_warning("You weak and disoriented...") )
			if(MAX_EXCITATION*0.5 to MAX_EXCITATION*0.7)
				if(prob(15))
					if(flags & CONTACTPREF_APHRO)
						L.emote("blush")
					L.AdjustConfused(1 SECONDS)
				if(prob(15))
					if(flags & CONTACTPREF_APHRO)
						to_chat(L, span_warning("You feel your [L.gender==MALE ? "protrusion throb with need!" : "canal is dripping a trail!"] Your legs tremble, too weak to walk for a moment.") )
					else
						to_chat(L, span_warning("You feel confused and nauseous..!") )
				power = 5
			if(MAX_EXCITATION*0.7 to MAX_EXCITATION)
				if(prob(15))
					if(flags & CONTACTPREF_APHRO)
						L.emote("moan")
					L.AdjustConfused(2 SECONDS)
				if(prob(15))
					if(flags & CONTACTPREF_APHRO)
						to_chat(L, span_warning("You feel your [L.gender==MALE ? "protrusion throb hard as steel!" : "canal is dripping like a waterfall!"] your legs almost give up as you come near surge!") )
					else
						to_chat(L, span_warning("You feel extremely sick and disoriented..!") )
				power = 5
	var/stamina_loss_limit = L.maxHealth * STAMINA_LOSS_LIMIT_MULTIPLIER
	var/applied_damage = clamp(power, 0, (stamina_loss_limit - L.getStaminaLoss()))
	var/damage_overflow = power - applied_damage
	if((damage_overflow > 0) && COOLDOWN_FINISHED(src, neuro_stun_cd))
		L.adjustStaminaLoss(power)
		COOLDOWN_START(src, neuro_stun_cd, 5 MINUTES) //only do the hard stun once every five minutes, unless the reagent is cleared completely
	else
		L.adjustStaminaLoss(applied_damage)
	if(L.contact.excitation + excitation_to_add < (MAX_EXCITATION - 30))
		if(flags & CONTACTPREF_APHRO)
			L.contact.adjust_excitation(excitation_to_add)
		else
			L.adjustOxyLoss(max(1, excitation_to_add/8))
	else //rest here shouldnt be relevant if pref is off
		if(prob(5))
			if(flags & CONTACTPREF_APHRO)
				to_chat(L, span_warning("You HAVE to [L.gender==MALE ? "press!" : "get pressed!"] you are going crazy with need!") )
				L.contact.adjust_excitation(5) //slow creep of cooming
	return ..()

/// Called when the debuff's owner uses the Resist action for this debuff.
/datum/reagent/toxin/xeno_aphrotoxin/proc/call_resist_debuff()
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(resist_debuff)) // grilled cheese sandwich

/// Resisting the debuff will allow the debuff's owner to remove some stacks from themselves.
/datum/reagent/toxin/xeno_aphrotoxin/proc/resist_debuff()
	var/channel = SSsounds.random_available_channel()
	var/flags = debuff_owner.client.prefs.contact_pref_flags
	if(length(debuff_owner.do_actions))
		return
	if(clothesundoed != 1)
		if(debuff_ownerhuman.w_uniform)
			if(flags & CONTACTPREF_APHRO)
				debuff_ownerhuman.visible_message(span_warning("[debuff_ownerhuman] begins to undo [debuff_ownerhuman.p_their()] clothes and expose [debuff_ownerhuman.p_their()] [debuff_ownerhuman.gender==MALE ? "protrusion" : "canal"]!"), span_warning("You begin to undo your clothes and expose your [debuff_ownerhuman.gender==MALE ? "protrusion" : "canal"]."), span_warning("You hear ruffling."), 5)
			if(!do_after(debuff_owner, 1.5 SECONDS, TRUE, debuff_owner, BUSY_ICON_CLOCK))
				debuff_owner?.balloon_alert(debuff_owner, "Interrupted")
				return
	clothesundoed = 1
	playsound(debuff_owner, "sound/effects/squelch2.ogg", 30, channel = channel)
	debuff_ownerhuman.visible_message(span_warning("[debuff_ownerhuman] begins to [debuff_ownerhuman.gender==MALE ? "jack off" : "rub her slit"]!"), span_warning("You begin to [debuff_ownerhuman.gender==MALE ? "jack off" : "rub your canal"]."), span_warning("You hear slapping."), 5)
	if(!do_after(debuff_owner, 10 SECONDS, TRUE, debuff_owner, BUSY_ICON_GENERIC))
		debuff_owner?.balloon_alert(debuff_owner, "Interrupted.")
		debuff_owner.stop_sound_channel(channel)
		clothesundoed = 0
		return
	if(!debuff_owner)
		debuff_owner.stop_sound_channel(channel)
		return
	if(flags & CONTACTPREF_APHRO)
		debuff_owner.emote("moan")
		debuff_owner.visible_message(span_warning("[debuff_owner] releases on the floor!"), span_warning("You fluid on the floor."), span_warning("You hear a splatter."), 5)
		debuff_owner.balloon_alert(debuff_owner, "Surged.")
		debuff_owner.contact.set_excitation(0)
	debuff_owner.adjustStaminaLoss(75)

	if(flags & CONTACTPREF_APHRO)
		playsound(debuff_owner.loc, "sound/effects/splat.ogg", 30)
	else
		playsound(debuff_owner.loc, 'sound/effects/slosh.ogg', 30)
	debuff_owner.reagents.remove_reagent(/datum/reagent/toxin/xeno_aphrotoxin, 20)
	debuff_owner.update_eye_blur()
	if(flags & CONTACTPREF_APHRO)
		debuff_owner.contact?.outflow(debuff_owner)
	if(debuff_owner.getStaminaLoss() > 150)
		if(flags & CONTACTPREF_APHRO)
			debuff_owner.visible_message(span_warning("[debuff_owner] manages to black out from releasing too hard..."), 4)
			debuff_owner.reagents.remove_reagent(/datum/reagent/toxin/xeno_aphrotoxin, 50) //gonna be knocked out so lets
		debuff_owner.SetUnconscious(8 SECONDS)
	if(debuff_owner.reagents.get_reagent_amount(/datum/reagent/toxin/xeno_aphrotoxin) > 0)
		resist_debuff() // We repeat ourselves as long as the debuff persists.
		return
	clothesundoed = 0

/datum/reagent/toxin/xeno_aphrotoxin/on_mob_add(mob/living/L)
	if(L.status_flags & GODMODE)
		qdel(src)
		return
	if(isxeno(L))
		qdel(src)
		return
	. = ..()
	debuff_ownerhuman = L
	debuff_owner = L
	RegisterSignal(L, COMSIG_LIVING_DO_RESIST, PROC_REF(call_resist_debuff))
	L.balloon_alert(L, "Aphrotoxin")
	particle_holder = new(L, /particles/aphrodisiac)
	particle_holder.particles.spawning = 1 + round(debuff_owner.reagents.get_reagent_amount(/datum/reagent/toxin/xeno_aphrotoxin) / 2)
	particle_holder.pixel_x = -2
	particle_holder.pixel_y = 0
	if(HAS_TRAIT(debuff_owner, TRAIT_INTOXICATION_RESISTANT) || (debuff_owner.get_soft_armor(BIO) >= 65))
		custom_metabolism = REAGENTS_METABOLISM

/datum/reagent/toxin/xeno_aphrotoxin/on_mob_delete()
	UnregisterSignal(debuff_owner, COMSIG_LIVING_DO_RESIST)
	debuff_owner = null
	QDEL_NULL(particle_holder)
	return ..()

/datum/chemical_reaction/aphrotojelly
	results = list(/datum/reagent/consumable/larvajelly = 2.5)
	required_reagents = list(/datum/reagent/toxin/xeno_aphrotoxin = 5)
	required_catalysts = list(/datum/reagent/consumable/nutriment/fluid/xeno = 5)

//acid hugger stuff
/datum/reagent/toxin/acid/potent_xenofluid
	name = "High-Corrosive Acidic Fluid"
	description = "A very corrosive acid fluid, get it out quick."
	color = COLOR_TOXIN_ACID
	custom_metabolism = REAGENTS_METABOLISM //drips i guess
	toxpwr = 1
	meltprob = 5
	taste_description = "acid"

/datum/reagent/toxin/acid/potent_xenofluid/on_mob_life(mob/living/L, metabolism)
	L.take_limb_damage(0, 1.5*effect_str)
	return ..()

/datum/reagent/toxin/acid/potent_xenofluid/sfw
	name = "High-Corrosive Acid"
	description = "A very corrosive acid, get it out quick."
