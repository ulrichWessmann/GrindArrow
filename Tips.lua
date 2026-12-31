local _, ns = ...

-- What to bring and what to look out for, in the same order as the camps in Camps.lua.
-- Mob abilities are from the CMaNGOS Classic database, so Forever may have changed some of them.
-- The ones for Riverglades and the Blackmaw furbolgs are from leveling videos, those are not in the database.
local POISON_CLEANSING = { id = 3386, name = "Potion of Poison Cleansing", level = 14 }
local JUNGLE_REMEDY = { id = 2633, name = "Jungle Remedy", level = 22 }
local DEMON_SLAYING = { id = 9224, name = "Potion of Demon Slaying", level = 40 }
local PURIFICATION = { id = 13462, name = "Purification Potion", level = 47 }

local campTips = {
    [1] = {
        {},
        {},
        {},
        {},
        {},
        {},
        {},
        {},
    },
    [5] = {
        { "Miners halve your armor for a while. Don't fight several at once." },
        {},
        { "Skinnable." },
        { "Dark Sprites lower your chance to hit. Kill them first." },
        {},
    },
    [7] = {
        { "Runts run for help at low health." },
        { "Foragers drink a healing potion when they get low." },
        { "Bonesnappers knock you down. All of them run for help at low health." },
        { "Shamans heal. Kill or interrupt them first." },
        {},
        { "Preachers heal the others. Kill them first.", "Pillagers stun you for 2 seconds." },
    },
    [10] = {
        { "Trappers hold you in place with a net.", "Diggers halve your armor for a while." },
        { "Scouts shoot. Pull them around a corner to bring them to you." },
        { "Geomancers cast fire spells and burn melee attackers. Kill them first.", "Scouts shoot, Foragers poison you." },
        { "Scouts throw from range. All of them run for help at low health." },
        { "Their curse lowers your chance to hit.", "Immune to bleeds." },
        { "Shield Bash stops your casting for 8 seconds." },
    },
    [13] = {
        { "Mongrels cast Spirit Decay, a disease: less Spirit for 20 minutes, so you regenerate slower. Paladins and Priests can cure it.", "Herbalists drink healing potions. Kill them quickly." },
        { "Mongrels cast Spirit Decay, a disease: less Spirit for 20 minutes, so you regenerate slower. Paladins and Priests can cure it.", "Herbalists drink healing potions. Kill them quickly." },
        { "Stay out of the tunnels to the Deadmines. The Defias in there are elite.", "Pillagers hit hard with Fireball. Kill them first.", "Looters disarm you." },
        { "No special attacks." },
        { "Shamans heal. Kill or interrupt them first.", "Skullthumpers stun you." },
        { "Sirens heal for a lot. Kill or interrupt them first.", "Wave Riders knock you back." },
    },
    [17] = {
        { bring = POISON_CLEANSING, why = "the poison of the Bandits slows your attacks and movement", "Mystics heal. Kill or interrupt them first.", "Bandits hit harder from behind, so face them while you pull." },
        { "Tidecallers heal and freeze you in place. Kill them first.", "All of them run for help at low health." },
        { "Sorceresses slow you with Frostbolt.", "Myrmidons knock you down." },
        { "Condors stun you for 2 seconds.", "Whelps cast Fireball.", "Spread out, but a relaxed place to grind." },
    },
    [20] = {
        { bring = JUNGLE_REMEDY, why = "cures Spirit Decay from the Mongrels, which lowers your Spirit for 20 minutes", "Mistweavers slow you with Frostbolt." },
        { bring = JUNGLE_REMEDY, why = "cures Spirit Decay from the Mongrels, which lowers your Spirit for 20 minutes", "Mistweavers slow you with Frostbolt." },
        { "Mystics heal and slow your attacks. Kill or interrupt them first.", "Trappers hold you in place with a net." },
        { bring = POISON_CLEANSING, why = "the Foragers poison you", "Muckdwellers stun you, Warriors slow you." },
        { "Mystics heal. Kill or interrupt them first.", "Bashers knock you down.", "All of them run for help at low health." },
        { bring = JUNGLE_REMEDY, why = "cures Rabies from the Rabid gnolls, which halves your health regeneration for 10 minutes", "Darkweavers cast Shadow Bolt. Kill them first.", "They resist Shadow." },
        { bring = JUNGLE_REMEDY, why = "cures the spider poison and Rabies, which halves your health regeneration for 10 minutes", "Venom Web Spiders hold you in place.", "Follow the river west for more of them." },
        { "Stay away from Tarren Mill in the north. The Horde guards there can flag you for PvP.", "Forest Moss Creepers poison you.", "The bears and mountain lions can be skinned." },
        { bring = JUNGLE_REMEDY, why = "cures Fevered Fatigue, a disease that lowers your Intellect and Spirit", "Geomancers slow you with Frostbolt. Kill them first." },
        { "Stalkers are stealthed. Don't rest inside the camp.", "Seers place a healing totem. Kill them first." },
    },
    [24] = {
        { "They resist Fire. Lost Whelps are immune to Shadow.", "Crimson Whelps burn melee attackers.", "Skinnable." },
        { "They resist Fire. Lost Whelps are immune to Shadow.", "Crimson Whelps burn melee attackers.", "Skinnable." },
        { bring = JUNGLE_REMEDY, why = "cures the disease of the Plague Spreaders and the poison of the Raiders", "Skeletal Horrors fear you. Fight them away from other packs.", "Rotted Ones release worms when they die." },
        { "Mystics heal and slow your attacks. Kill or interrupt them first.", "Trappers hold you in place with a net." },
        { "Assassins are stealthed. Don't rest inside the camp.", "Darkweavers cast Shadow Bolt. Kill them first.", "They resist Shadow." },
        { "Windcallers stun you for 10 seconds. Kill or interrupt them first.", "Avoid the elite Bloodfury Ripper and the Blackened Ancients.", "They respawn very fast." },
        { "Shamans heal. Kill or interrupt them first.", "They burn melee attackers.", "Most of them run for help at low health." },
        { "They resist Fire, Frost, Nature and Shadow, but not Arcane.", "They run for help at low health." },
        { "Windchasers stun you for 10 seconds and heal. Kill or interrupt them first.", "Wranglers hold you in place with a net.", "They run for help at low health." },
    },
    [28] = {
        { bring = JUNGLE_REMEDY, why = "cures the disease of the Plague Spreaders and the poison of the Raiders", "Skeletal Healers heal. Kill them first.", "Rotted Ones release worms when they die." },
        { bring = JUNGLE_REMEDY, why = "cures the disease of the Vile Fangs, which makes you take more damage", "Shadow Weavers cast from range. Kill them first.", "There are no casters around Roland's Doom in the east.", "Skinnable." },
        { bring = POISON_CLEANSING, why = "the Swamprunners poison you", "Raiders hold you in place with a net.", "Bonewarders summon a skeleton. Kill them first." },
        { "They put a curse on you that slows your casting. Mages and Druids can remove it.", "They respawn very fast, so there is room for several players." },
        { "Hellcallers rain fire on you or summon demons. Kill them first.", "Shadowstalkers are stealthed and stun you.", "Don't rest inside the camp." },
        { "Searing Infernals are immune to Fire and burn melee attackers.", "Felguards knock you down.", "Lashers cast Shadow Bolt." },
    },
    [30] = {
        { "Skinnable.", "Elder Tigers make you bleed." },
        { "Skinnable.", "No special attacks." },
        { "Below 30% health they hit much harder but move slowly. Finish them fast or back off." },
        { "Highwaymen are stealthed. Don't rest inside the camp.", "Pathstalkers shoot." },
        { "Ferocious Yetis enrage and hit hard. Fight them one at a time.", "Skinnable." },
        { "Thieves disarm you.", "The Syndicate hit harder from behind, so face them while you pull.", "The mountain lions can be skinned." },
        { "They enrage at low health. Finish them quickly.", "Rogues are stealthed. Don't rest inside the camp.", "Hellcallers cast fire spells. Kill them first." },
    },
    [34] = {
        { "Dreaming Whelps put you to sleep. Fight them one at a time.", "They resist Shadow, and Dreaming Whelps also resist Nature.", "Skinnable." },
        { "Witch Doctors drop healing and fire totems. Kill the totems.", "Shadow Hunters silence you.", "Headhunters hold you in place with a net." },
        { "Shadowmaw Panthers are stealthed. Don't rest inside the camp.", "Skinnable." },
        { "Oracles heal for a lot. Kill or interrupt them first.", "Muckdwellers give you a disease that hurts over time. Jungle Remedy only works up to level 35 here." },
        { "Grunts enrage and hit harder.", "Peons have no special attacks." },
        { "No special attacks." },
        { "No special attacks." },
        {},
        {},
        { "Feral ones can attack twice at once.", "Skinnable." },
    },
    [38] = {
        {},
        { "Mystics heal. Kill or interrupt them first.", "Warriors interrupt your casting." },
        { "Immune to Nature damage and bleeds, so a Rogue's damage poisons, Rupture and Garrote do nothing." },
        { "Shamans drop healing and fire totems. Kill the totems.", "Bonesnappers interrupt your casting." },
        { "Immune to Nature damage, so a Rogue's damage poisons do nothing." },
        { "They enrage at low health. Finish them quickly." },
        { bring = POISON_CLEANSING, why = "they poison you", "Fatal Bite drains your health." },
        { bring = POISON_CLEANSING, why = "they all poison you", "Silkspinners hold you in place.", "Look for ore veins and chests in the cave." },
        { "Chanters put you to sleep, heal and shield. Kill or interrupt them first.", "All of them run for help at low health.", "Ambassador Infernus inside is a level 42 elite." },
    },
    [41] = {
        { "Hatchlings resist Fire, Searing Whelps resist Nature.", "Skinnable." },
        { "Hatchlings resist Fire, Searing Whelps resist Nature.", "Skinnable." },
        { "Rogues are stealthed. Don't rest inside the camp.", "Shadow Mages summon a Voidwalker and cast hard. Kill them first." },
        { "Oracles heal. Kill or interrupt them first.", "Inkspewers halve your chance to hit.", "Flesheaters enrage and hit harder." },
        {},
        { "Watch for the elites Ghostmaw, Chogg'Zac and Mad Marrius, level 41 to 42.", "A big camp that respawns fast enough to keep pulling." },
    },
    [44] = {
        { "Swashbucklers and Kidnappers disarm you.", "Freebooters shoot. Kill them first." },
        { "Broodguards release spiderlings when they die.", "Callers summon a Felhunter. Kill them first." },
        { "Shamans heal for a lot. Kill or interrupt them first.", "Mage-Lords cast hard.", "Brutes knock you back." },
        { bring = PURIFICATION, why = "cures the disease of the Jade Oozes, which slows your attacks and movement", "They resist Nature, so a Rogue's damage poisons do very little." },
        { "Bombardiers stop to throw dynamite." },
        { "Brutes knock you back.", "Ogre Mages slow you and make the others attack faster. Kill them first." },
        { "They stun you and hit hard, so it gets easier from level 45.", "Look for ore veins in the cave.", "Skinnable." },
    },
    [48] = {
        { "Windcallers stun you for up to 10 seconds. Kill or interrupt them first." },
        { bring = DEMON_SLAYING, why = "180 attack power against demons for 5 minutes", "While Jadefire burns, every melee hit costs you 50 health. It lasts 8 seconds.", "Satyrs resist Arcane." },
        { bring = PURIFICATION, why = "removes their curse, which halves all healing on you for 2 minutes", "Mages and Druids can remove it too.", "Gives Timbermaw Hold reputation.", "Gardeners heal. Kill them first." },
        { bring = POISON_CLEANSING, why = "the poison of the Ghouls hurts and drains mana", "Sorcerers cast Fire Nova. Don't stand next to several." },
        { "They make you bleed, and Runners can attack twice at once.", "Skinnable." },
        { bring = POISON_CLEANSING, why = "the Venomhide Ravasaurs poison you", "Hunters slow you and make you bleed.", "Skinnable." },
        { "No special attacks.", "Skinnable." },
        { bring = JUNGLE_REMEDY, why = "cures Rabies from the hyenas and poison from the scorpids", "The basilisks stun you.", "The hyenas and basilisks can be skinned.", "Spread out, best with a mount." },
        { "Corealis lost Timbermaw Hold reputation here, but guides say these give it. Check after your first kill.", "Shamans heal each other. Don't pull three of them." },
    },
    [52] = {
        { "Moss Flayers hold you in place with roots." },
        { bring = DEMON_SLAYING, why = "180 attack power against demons for 5 minutes", "Tricksters can take control of you. Fight them one at a time.", "While Jadefire burns, every melee hit costs you 50 health. It lasts 8 seconds." },
        { bring = DEMON_SLAYING, why = "180 attack power against demons for 5 minutes", "They resist Arcane, and Satyrs burn your mana.", "Hellcallers rain fire. Keep moving." },
        { "Skeletal Terrors fear you. Kill them alone, away from other packs.", "Rotting Cadavers release worms when they die." },
        { "Oracles heal. Kill or interrupt them first.", "Pincers make you bleed.", "Lord Arkkoroc is a level 60 elite." },
        { bring = PURIFICATION, why = "removes their Curse of Agony", "Look for herbs and ore around the lake.", "The numbers are from half an hour of grinding." },
    },
    [55] = {
        { "Take the quests Kindling, Kinda and Leaves to Ligatures first. Both count here." },
        { "Take the quests Kindling, Kinda and Leaves to Ligatures first. Both count here." },
        { "Gives Timbermaw Hold reputation.", "They drink Firewater and hit harder.", "Shamans heal. Kill or interrupt them first." },
        { bring = PURIFICATION, why = "removes their curse, which halves all healing on you for 2 minutes", "Mages and Druids can remove it too.", "Gives Timbermaw Hold reputation.", "Avengers enrage at 30% health." },
        { "Knights stun you for 2 seconds and disarm you.", "Mages freeze you in place. Kill them first." },
        { "They run for help at low health, and the help is elite. Kill them fast.", "They lower your armor." },
        { "Stay near the edge. The Skeletal Warlords and Flesh Golems further in are elite.", "Acolytes heal and cast Shadow Bolt. Kill them first.", "Ghouls give the most XP." },
    },
    [58] = {
        { "They cast from range. Pull them around a corner to bring them to you." },
        { "Crazed Owlbeasts enrage at 50% health, Berserk ones at 30%.", "Moontouched ones heal." },
        { "They stun and slow you, so pull one at a time.", "They resist Frost.", "Skinnable." },
        { "They freeze you in place and slow you. Interrupt Frostbolt and Slow." },
        { "Crushers stun you for 2 seconds.", "Pincers poison and slow you.", "Stay away from the hives. The silithids there are elite." },
    },
}

for _, bracket in ipairs(ns.brackets) do
    for index, camp in ipairs(bracket.camps) do
        camp.tips = campTips[bracket.min][index]
    end
end
