// Power armor (ntf_modular/code/modules/clothing/power_armor/).

/// Seconds it takes to climb into or out of a power armor frame.
#define POWER_ARMOR_SEAL_TIME 3 SECONDS
/// Seconds it takes someone else to crowbar a downed wearer out.
#define POWER_ARMOR_PRY_TIME 6 SECONDS

/// Trait source for the suit, helmet and backpack being locked on while sealed.
#define POWER_ARMOR_TRAIT "power_armor"
/// Movespeed modifier id for the suit's weight, servos, leg damage and EMPs.
#define MOVESPEED_ID_POWER_ARMOR "power_armor"

// Module slots.
#define POWER_ARMOR_HEAD "head"
#define POWER_ARMOR_TORSO "torso"
#define POWER_ARMOR_ARMS "arms"
#define POWER_ARMOR_LEGS "legs"
#define POWER_ARMOR_SLOTS list(POWER_ARMOR_HEAD, POWER_ARMOR_TORSO, POWER_ARMOR_ARMS, POWER_ARMOR_LEGS)

// Where a knockdown came from, relative to the way the wearer faces.
#define POWER_ARMOR_FROM_FRONT "front"
#define POWER_ARMOR_FROM_SIDE "side"
#define POWER_ARMOR_FROM_BACK "back"

/// Below this share of its integrity a module starts misbehaving.
#define POWER_ARMOR_MODULE_DAMAGED 0.5
/// Below this share of charge the low power alarm sounds.
#define POWER_ARMOR_LOW_POWER 0.2
/// The wearer is reported unresponsive after standing still this long.
#define POWER_ARMOR_IDLE_TIME 60 SECONDS
/// Fewer than this many loaded magazines/cells in the backpack is "low ammunition".
#define POWER_ARMOR_LOW_AMMO 2
/// Fewer than this many medical items in the backpack is "low medicine".
#define POWER_ARMOR_LOW_MEDS 2

// Alarm wires. Cutting one silences that alarm.
#define WIRE_PA_AMMO "Ammunition Alarm"
#define WIRE_PA_MEDS "Medical Alarm"
#define WIRE_PA_POWER "Power Alarm"
#define WIRE_PA_HEALTH "Vitals Alarm"
#define WIRE_PA_IDLE "Motion Alarm"
#define WIRE_PA_POSTURE "Posture Alarm"
#define WIRE_PA_DIAGNOSTICS "Diagnostics Alarm"

/// Build with -DPOWER_ARMOR_TEST_FOCUS (and -DCIBUILDING) to run only the power armor unit tests.
#ifdef POWER_ARMOR_TEST_FOCUS
#define POWER_ARMOR_FOCUS TRUE
#else
#define POWER_ARMOR_FOCUS FALSE
#endif
