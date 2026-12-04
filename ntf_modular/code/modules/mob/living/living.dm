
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
	if(!user.moocon || !moocon)
		return
	if(user.incapacitated(TRUE))
		return
	if(dropping != src)
		if(!(user.client?.prefs.censoringforaipref_flags & MOOPREF_QUICK_MOO))
			balloon_alert(user,"Your QK moocow pref is OFF!")
			return
		//they are just warnings to show your action isnt working on this fucking snowflake
		if(user.a_intent == INTENT_DISARM && !((client?.prefs.censoringforaipref_flags & MOOPREF_QUICK_MOO_HEAL)))
			balloon_alert(user,"QK Heal moocow is off!")
			return
		if(user.a_intent == INTENT_DISARM && !((client?.prefs.censoringforaipref_flags & MOOPREF_STAMINA_DRAIN) && (client?.prefs.censoringforaipref_flags & MOOPREF_CHOKING)))
			balloon_alert(user,"Some Stam moocow prefs are OFF!")
			return
		if(user.a_intent == INTENT_HARM && !(client?.prefs.censoringforaipref_flags & MOOPREF_BLOOD_DRAIN) && ((client?.prefs.censoringforaipref_flags & MOOPREF_ALL) && (client?.prefs.censoringforaipref_flags & MOOPREF_ROUGH_MOO)))
			balloon_alert(user,"Some Harm moocow prefs are OFF!")
			return
		user.moocon.set_target(src)
		if(user.a_intent != INTENT_HELP && !user.moocon.current_action)
			user.face_atom(src)
			face_atom(user)
			var/action = /datum/censoringforaiaction/rimming // neuter things ig
			if(moocon.can_use_bull()) //male target
				if(user.moocon.can_use_noped())
					action = pick(/datum/censoringforaiaction/censored_ride_sex, /datum/censoringforaiaction/anal_ride_sex, /datum/censoringforaiaction/blowjob)
					if(user.a_intent == INTENT_DISARM)
						action = /datum/censoringforaiaction/facesitting
				else if(user.moocon.can_use_bull() || (isxeno(user) && user.client?.prefs?.xenogender > 2)) //gay
					action = pick(/datum/censoringforaiaction/anal_sex, /datum/censoringforaiaction/throat_sex, /datum/censoringforaiaction/frotting) //funny frot
					if(user.a_intent == INTENT_DISARM) //prioritise stamdrain acts
						action = /datum/censoringforaiaction/throat_sex
				else
					action = /datum/censoringforaiaction/anal_sex
			else if(moocon.can_use_noped()) //female target
				if(user.moocon.can_use_bull() || (isxeno(user) && user.client?.prefs?.xenogender <= 2))
					action = pick(/datum/censoringforaiaction/censored_sex, /datum/censoringforaiaction/anal_sex, /datum/censoringforaiaction/throat_sex)
					if(user.a_intent == INTENT_DISARM)
						action = /datum/censoringforaiaction/throat_sex
				else if(user.moocon.can_use_noped())
					action = pick(/datum/censoringforaiaction/scissoring, /datum/censoringforaiaction/unicorn)
					if(user.a_intent == INTENT_DISARM)
						action = /datum/censoringforaiaction/facesitting
				else
					action = /datum/censoringforaiaction/facesitting
			user.moocon.speed = MOO_SPEED_HIGH
			if(user.a_intent == INTENT_GRAB) //in place of help cuz that opens regular moocon
				balloon_alert_to_viewers("QK heal moocow")
				if(!buckled)
					user.start_pulling(src)
				user.moocon.drain_style = MOO_DRAIN_STYLE_HEAL_TARGET
				user.moocon.force = MOO_FORCE_LOW
			if(user.a_intent == INTENT_HARM)
				balloon_alert_to_viewers("QK health-drain moocow")
				user.moocon.drain_style = MOO_DRAIN_STYLE_DRAIN_BLOOD_FAST
				user.moocon.force = MOO_FORCE_EXTREME
			if(user.a_intent == INTENT_DISARM)
				balloon_alert_to_viewers("QK stam-drain moocow")
				if(!buckled)
					user.start_pulling(src)
				user.moocon.drain_style = MOO_DRAIN_STYLE_DRAIN_STAMINA
				user.moocon.force = MOO_FORCE_EXTREME
			if(lying_angle)
				AdjustParalyzed(3 SECONDS)
				user.Move(loc)
				user.moocon.speed = MOO_SPEED_EXTREME
			else
				AdjustImmobilized(1 SECONDS)
			user.moocon.try_start_action(action)
	erptime(user, src)
