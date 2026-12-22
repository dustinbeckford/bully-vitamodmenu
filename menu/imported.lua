-- BULLY MODERN - moves with animations converted from the user's own copies of other games (combat.lua uses them).
-- The animations themselves live only on that computer, never in this mod; these are only names and frame times.
-- A file named melee_anims.txt (storm_anims.txt) next to the scripts says they are installed; without it each move falls back to the one named last.
-- Its own file because the fighting script of the PS Vita has to stay under 100,000 bytes.
-- name, length in ms, blow after ms, fallback. The action tree is BM_ and the first two letters of the name (Act/Anim/BM_kz.act):
-- copies of G_Ranged_A's HeavyKnee node, one for each move, named like the move. One tree for each fighter: the game takes only 50 trees on a character.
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
-- Kazuya (kz), Jin (jn), Heihachi (hh), Paul (pl) and King (kg) from Tekken 6 (tekken_anims.txt): their strings, times from its frame data
IMPORTED.TEKKEN = {
	"kz_1", 466, 166, "left", "kz_12", 466, 166, "right", "kz_122", 583, 283, "cross", "kz_124", 683, 383, "low",
	"kz_1243", 833, 533, "thrust", "kz_df1", 566, 266, "left", "kz_df1f2", 633, 333, "straight", "kz_df14", 566, 266, "kick",
	"kz_b2", 533, 233, "hook", "kz_b24", 666, 366, "kick", "kz_b241", 616, 316, "straight", "kz_df3", 600, 300, "knee",
	"kz_df32", 633, 333, "right", "kz_df321", 716, 416, "straight", "kz_4", 566, 266, "kick", "kz_43", 816, 516, "thrust",
	"kz_df2", 533, 233, "upper", "jn_1", 466, 166, "left", "jn_12", 466, 166, "right", "jn_123", 700, 400, "thrust",
	"jn_124", 633, 333, "kick", "jn_df1", 516, 216, "left", "jn_df14", 600, 300, "thrust", "jn_2", 466, 166, "right",
	"jn_21", 566, 266, "left", "jn_24", 700, 400, "kick", "jn_f3", 500, 200, "thrust", "jn_f33", 666, 366, "kick",
	"jn_f33d3", 616, 316, "knee", "jn_3", 533, 233, "kick", "jn_31", 633, 333, "left", "jn_314", 600, 300, "low",
	"jn_df2", 550, 250, "upper", "hh_1", 466, 166, "left", "hh_12", 466, 166, "right", "hh_122", 583, 283, "cross",
	"hh_1221", 516, 216, "hook", "hh_f2", 583, 283, "cross", "hh_f21", 516, 216, "hook", "hh_b1", 583, 283, "left",
	"hh_b12", 566, 266, "right", "hh_b14", 633, 333, "low", "hh_3", 533, 233, "knee", "hh_34", 700, 400, "thrust",
	"hh_b4", 600, 300, "kick", "hh_b43", 883, 583, "thrust", "hh_df2", 550, 250, "upper", "pl_1", 466, 166, "left",
	"pl_12", 466, 166, "right", "pl_123", 566, 266, "thrust", "pl_1231", 783, 483, "left", "pl_12312", 866, 566, "straight",
	"pl_f2", 500, 200, "right", "pl_f23", 633, 333, "kick", "pl_f231", 583, 283, "hook", "pl_df1", 533, 233, "left",
	"pl_df11", 633, 333, "left", "pl_df112", 666, 366, "straight", "pl_df3", 566, 266, "knee", "pl_df34", 650, 350, "thrust",
	"pl_3", 550, 250, "kick", "pl_32", 683, 383, "cross", "pl_df2", 550, 250, "upper", "kg_1", 466, 166, "left",
	"kg_12", 500, 200, "right", "kg_121", 483, 400, "hook", "kg_f2", 550, 250, "right", "kg_f22", 616, 316, "right",
	"kg_f222", 750, 450, "straight", "kg_b1", 500, 200, "left", "kg_b12", 616, 316, "cross", "kg_b14", 733, 433, "thrust",
	"kg_df3", 533, 233, "knee", "kg_df34", 533, 233, "kick", "kg_df4", 533, 233, "low", "kg_df43", 666, 366, "kick",
	"kg_df434", 766, 466, "thrust", "kg_df2", 516, 216, "upper",
}
