// Bitflags for the ERP preference framework.
// Adapted from Rivermist-Hollow-Vanderlin:
//   .rivermist-ref/code/__DEFINES/sex.dm
//   .rivermist-ref/code/datums/sex/preferences/bitflag/horny_mobs.dm
//   .rivermist-ref/code/datums/sex/preferences/bitflag/horny_mob_types.dm

/// Gender tags used by /datum/erp_preference/bitflag/horny_mobs.
#define HORNY_MOBS_TAG_MALES (1 << 0)
#define HORNY_MOBS_TAG_FEMALES (1 << 1)

/// Mob families used by /datum/erp_preference/bitflag/horny_mob_types.
#define HORNY_MOB_TYPE_BEASTS (1 << 0)
#define HORNY_MOB_TYPE_AQUATIC (1 << 1)
#define HORNY_MOB_TYPE_ALL (HORNY_MOB_TYPE_BEASTS | HORNY_MOB_TYPE_AQUATIC)
