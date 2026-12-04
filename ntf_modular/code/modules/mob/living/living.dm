
//quicksex
/mob/living/MouseDrop_T(atom/dropping, mob/user)
	. = ..()
	if(!user.client || !user.client.prefs)
		return
	if(dropping != usr)
		return
	if(!isliving(dropping))
		return
	if(!isliving(user) || !isliving(src))
		return
	if(!user.contact || !contact)
		return
	if(user.incapacitated(TRUE))
		return
	if(dropping != src)
		if(!(user.client?.prefs.contact_pref_flags & CONTACTPREF_QUICK_CONTACT))
			balloon_alert(user,"Your QK contact pref is OFF!")
			return
		//they are just warnings to show your action isnt working on this pressing snowflake
		if(user.a_intent == INTENT_DISARM && !((client?.prefs.contact_pref_flags & CONTACTPREF_QUICK_CONTACT_HEAL)))
			balloon_alert(user,"QK Heal contact is off!")
			return
		if(user.a_intent == INTENT_DISARM && !((client?.prefs.contact_pref_flags & CONTACTPREF_STAMINA_DRAIN) && (client?.prefs.contact_pref_flags & CONTACTPREF_CHOKING)))
			balloon_alert(user,"Some Stam Contact Prefs are OFF!")
			return
		if(user.a_intent == INTENT_HARM && !(client?.prefs.contact_pref_flags & CONTACTPREF_BLOOD_DRAIN) && ((client?.prefs.contact_pref_flags & CONTACTPREF_ALL) && (client?.prefs.contact_pref_flags & CONTACTPREF_ROUGH_CONTACT)))
			balloon_alert(user,"Some Harm Contact Prefs are OFF!")
			return
		user.contact.set_target(src)
		if(user.a_intent != INTENT_HELP && !user.contact.current_action)
			user.face_atom(src)
			face_atom(user)
			var/action = /datum/contact_action/nuzzling // neuter things ig
			if(contact.can_use_protrusion()) //male target
				if(user.contact.can_use_canal())
					action = pick(/datum/contact_action/front_ride_contact, /datum/contact_action/posterior_ride_contact, /datum/contact_action/mouthcontact)
					if(user.a_intent == INTENT_DISARM)
						action = /datum/contact_action/facecontact
				else if(user.contact.can_use_protrusion() || (isxeno(user) && user.client?.prefs?.xenogender > 2)) //gay
					action = pick(/datum/contact_action/posterior_contact, /datum/contact_action/throat_contact, /datum/contact_action/bodypress) //funny frot
					if(user.a_intent == INTENT_DISARM) //prioritise stamdrain acts
						action = /datum/contact_action/throat_contact
				else
					action = /datum/contact_action/posterior_contact
			else if(contact.can_use_canal()) //female target
				if(user.contact.can_use_protrusion() || (isxeno(user) && user.client?.prefs?.xenogender <= 2))
					action = pick(/datum/contact_action/front_contact, /datum/contact_action/posterior_contact, /datum/contact_action/throat_contact)
					if(user.a_intent == INTENT_DISARM)
						action = /datum/contact_action/throat_contact
				else if(user.contact.can_use_canal())
					action = pick(/datum/contact_action/legcross, /datum/contact_action/frontmouth)
					if(user.a_intent == INTENT_DISARM)
						action = /datum/contact_action/facecontact
				else
					action = /datum/contact_action/facecontact
			user.contact.speed = CONTACT_SPEED_HIGH
			if(user.a_intent == INTENT_GRAB) //in place of help cuz that opens regular contact
				balloon_alert_to_viewers("QK heal contact")
				if(!buckled)
					user.start_pulling(src)
				user.contact.drain_style = CONTACT_DRAIN_STYLE_HEAL_TARGET
				user.contact.force = CONTACT_FORCE_LOW
			if(user.a_intent == INTENT_HARM)
				balloon_alert_to_viewers("QK health-drain contact")
				user.contact.drain_style = CONTACT_DRAIN_STYLE_DRAIN_BLOOD_FAST
				user.contact.force = CONTACT_FORCE_EXTREME
			if(user.a_intent == INTENT_DISARM)
				balloon_alert_to_viewers("QK stam-drain contact")
				if(!buckled)
					user.start_pulling(src)
				user.contact.drain_style = CONTACT_DRAIN_STYLE_DRAIN_STAMINA
				user.contact.force = CONTACT_FORCE_EXTREME
			if(lying_angle)
				AdjustParalyzed(3 SECONDS)
				user.Move(loc)
				user.contact.speed = CONTACT_SPEED_EXTREME
			else
				AdjustImmobilized(1 SECONDS)
			user.contact.try_start_action(action)
	erptime(user, src)
