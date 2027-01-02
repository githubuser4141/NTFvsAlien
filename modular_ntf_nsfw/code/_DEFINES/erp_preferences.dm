// Bitflags for the ERP preference framework.
// Adapted from Rivermist-Hollow-Vanderlin:
//   .rivermist-ref/code/__DEFINES/sex.dm
//   .rivermist-ref/code/datums/sex/preferences/bitflag/horny_mobs.dm
//   .rivermist-ref/code/datums/sex/preferences/bitflag/horny_mob_types.dm

/// Gender tags used by /datum/erp_preference/bitflag/horny_mobs.
#define HORNY_MOBS_TAG_MALES (1 << 0)
#define HORNY_MOBS_TAG_FEMALES (1 << 1)

/// Mob families used by /datum/erp_preference/bitflag/horny_mob_types.
///
/// The reference game defines all 16 families at bits 0..15. NTF already
/// shipped HORNY_MOB_TYPE_BEASTS and HORNY_MOB_TYPE_AQUATIC at bits 0 and 1
/// (the horny AI and its tests rely on them being distinct), so the NTF port
/// preserves those two bits and appends the reference families at bits 2..16.
/// HORNY_MOB_TYPE_ALL therefore covers all 17 flags (0x1FFFF).
#define HORNY_MOB_TYPE_BEASTS (1 << 0)
#define HORNY_MOB_TYPE_AQUATIC (1 << 1)
#define HORNY_MOB_TYPE_HUMANOIDS (1 << 2)
#define HORNY_MOB_TYPE_SPIDERS (1 << 3)
#define HORNY_MOB_TYPE_BOG_BUGS (1 << 4)
#define HORNY_MOB_TYPE_TROLLS (1 << 5)
#define HORNY_MOB_TYPE_LAMIAS (1 << 6)
#define HORNY_MOB_TYPE_MINOTAURS (1 << 7)
#define HORNY_MOB_TYPE_LYCANS (1 << 8)
#define HORNY_MOB_TYPE_LIZARDS (1 << 9)
#define HORNY_MOB_TYPE_UNDEAD (1 << 10)
#define HORNY_MOB_TYPE_TENTACLES (1 << 11)
#define HORNY_MOB_TYPE_MANEATERS (1 << 12)
#define HORNY_MOB_TYPE_ELEMENTALS (1 << 13)
#define HORNY_MOB_TYPE_INFERNALS (1 << 14)
#define HORNY_MOB_TYPE_FAE (1 << 15)
#define HORNY_MOB_TYPE_ABYSSAL (1 << 16)
#define HORNY_MOB_TYPE_ALL (HORNY_MOB_TYPE_BEASTS | HORNY_MOB_TYPE_AQUATIC | HORNY_MOB_TYPE_HUMANOIDS | HORNY_MOB_TYPE_SPIDERS | HORNY_MOB_TYPE_BOG_BUGS | HORNY_MOB_TYPE_TROLLS | HORNY_MOB_TYPE_LAMIAS | HORNY_MOB_TYPE_MINOTAURS | HORNY_MOB_TYPE_LYCANS | HORNY_MOB_TYPE_LIZARDS | HORNY_MOB_TYPE_UNDEAD | HORNY_MOB_TYPE_TENTACLES | HORNY_MOB_TYPE_MANEATERS | HORNY_MOB_TYPE_ELEMENTALS | HORNY_MOB_TYPE_INFERNALS | HORNY_MOB_TYPE_FAE | HORNY_MOB_TYPE_ABYSSAL)
