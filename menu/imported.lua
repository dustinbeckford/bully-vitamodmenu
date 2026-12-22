-- BULLY MODERN - moves with animations converted from the user's own copies of other games (combat.lua uses them).
-- The animations themselves live only on that computer, never in this mod; these are only names and frame times.
-- A file named melee_anims.txt (storm_anims.txt) next to the scripts says they are installed; without it each move falls back to the one named last.
-- Its own file because the fighting script of the PS Vita has to stay under 100,000 bytes.
-- name, length in ms, blow after ms, fallback; the action tree is BM_<name> (Act/Anim/BM_<name>.act, one node copied from G_Ranged_A).
-- Captain Falcon (ca) and Mario (mr), times from Melee's own move data:
IMPORTED = {}
IMPORTED.MELEE = {
	"ca_jab1", 266, 50, "left", "ca_jab2", 300, 66, "right", "ca_knee", 600, 233, "knee2", "ca_punch", 1083, 866, "ko",
	"ca_stomp", 633, 266, "stomp", "ca_raptor", 416, 50, "super", "ca_fkick", 666, 233, "kick", "ca_dtilt", 583, 166, "legs",
	"ca_dive", 1083, 216, "upper", "ca_usmash", 666, 350, "boot2", "ca_dsmash", 750, 316, "legs", "ca_fsmash", 1000, 300, "smash",
	"ca_uair", 500, 100, "boot2", "mr_jab1", 266, 33, "left", "mr_jab2", 300, 33, "right", "mr_jab3", 366, 66, "boot",
	"mr_fsmash", 700, 200, "smash", "mr_fireball", 733, 283, "push", "mr_sjp", 633, 50, "super", "mr_dtilt", 583, 83, "low",
	"mr_usmash", 666, 150, "upper", "mr_dsmash", 633, 83, "legs", "mr_tornado", 1333, 133, "hook", "mr_cape", 600, 200, "round",
	"mr_uair", 500, 66, "boot2", "mr_meteor", 1000, 300, "smash",
}
-- young Rock Lee from Naruto Storm Generations (storm_anims.txt): cmb = his combo and its branches, cmr = out of a dash, cma = in the air
IMPORTED.STORM = {
	"le_cmb00", 416, 166, "snap", "le_cmb01", 383, 133, "left", "le_cmb02", 450, 200, "right", "le_cmb03", 416, 166, "jab",
	"le_cmb04", 383, 133, "smash2", "le_cmb05", 383, 133, "right", "le_cmb06", 516, 266, "round", "le_cmb07", 550, 300, "push",
	"le_cmb08", 616, 366, "smash", "le_cmb09", 516, 266, "boot", "le_cmb10", 450, 200, "boot2", "le_cmb11", 450, 200, "snap",
	"le_cmb12", 716, 466, "kick", "le_cmb13", 550, 300, "snap", "le_cmb14", 416, 166, "round", "le_cmb15", 1016, 766, "smash",
	"le_cmb16", 616, 366, "left", "le_cmb17", 316, 66, "jab", "le_cmb18", 383, 133, "right", "le_cmb19", 383, 133, "left",
	"le_cmb20", 316, 66, "right", "le_cmb21", 383, 133, "jab", "le_cmb22", 316, 66, "right", "le_cmb23", 650, 400, "super",
	"le_cmr00", 650, 400, "kick", "le_cmr01", 350, 100, "round", "le_cmr02", 450, 200, "boot2", "le_cmr03", 783, 533, "axe",
	"le_cma00", 766, 533, "boot", "le_cma01", 350, 100, "boot2", "le_cma02", 383, 133, "right", "le_cma03", 383, 133, "smash2",
	"le_cma04", 416, 166, "snap", "le_cma05", 716, 466, "axe",
}
