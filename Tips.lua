local _, ns = ...

-- What to bring and what to look out for, in the same order as the camps in Camps.lua.
-- Mob abilities are from the CMaNGOS Classic database, so Forever may have changed some of them.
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
        { bring = POISON_CLEANSING, why = "the poison of the Bandits slows your attacks and movement", "Mystics heal. Kill or interrupt them first." },
        { "Tidecallers heal and freeze you in place. Kill them first.", "All of them run for help at low health." },
        { "Sorceresses slow you with Frostbolt.", "Myrmidons knock you down." },
    },
    [20] = {
        { bring = JUNGLE_REMEDY, why = "cures Spirit Decay from the Mongrels, which lowers your Spirit for 20 minutes", "Mistweavers slow you with Frostbolt." },
        { bring = JUNGLE_REMEDY, why = "cures Spirit Decay from the Mongrels, which lowers your Spirit for 20 minutes", "Mistweavers slow you with Frostbolt." },
        { "Mystics heal and slow your attacks. Kill or interrupt them first.", "Trappers hold you in place with a net." },
        { bring = POISON_CLEANSING, why = "the Foragers poison you", "Muckdwellers stun you, Warriors slow you." },
    },
    [24] = {
        { "They resist Fire. Lost Whelps are immune to Shadow.", "Crimson Whelps burn melee attackers.", "Skinnable." },
        { "They resist Fire. Lost Whelps are immune to Shadow.", "Crimson Whelps burn melee attackers.", "Skinnable." },
        { bring = JUNGLE_REMEDY, why = "cures the disease of the Plague Spreaders and the poison of the Raiders", "Skeletal Horrors fear you. Fight them away from other packs.", "Rotted Ones release worms when they die." },
        { "Mystics heal and slow your attacks. Kill or interrupt them first.", "Trappers hold you in place with a net." },
    },
    [28] = {
        { bring = JUNGLE_REMEDY, why = "cures the disease of the Plague Spreaders and the poison of the Raiders", "Skeletal Healers heal. Kill them first.", "Rotted Ones release worms when they die." },
        { bring = JUNGLE_REMEDY, why = "cures the disease of the Vile Fangs, which makes you take more damage", "Shadow Weavers cast from range. Kill them first.", "Skinnable." },
        { bring = POISON_CLEANSING, why = "the Swamprunners poison you", "Raiders hold you in place with a net.", "Bonewarders summon a skeleton. Kill them first." },
    },
    [30] = {
        { "Skinnable.", "Elder Tigers make you bleed." },
        { "Skinnable.", "No special attacks." },
        { "Below 30% health they hit much harder but move slowly. Finish them fast or back off." },
        { "Highwaymen are stealthed. Don't rest inside the camp.", "Pathstalkers shoot." },
    },
    [34] = {
        { "Dreaming Whelps put you to sleep. Fight them one at a time.", "They resist Shadow, and Dreaming Whelps also resist Nature.", "Skinnable." },
        { "Witch Doctors drop healing and fire totems. Kill the totems.", "Shadow Hunters silence you.", "Headhunters hold you in place with a net." },
        { "Shadowmaw Panthers are stealthed. Don't rest inside the camp.", "Skinnable." },
        { "Oracles heal for a lot. Kill or interrupt them first.", "Muckdwellers give you a disease that hurts over time. Jungle Remedy only works up to level 35 here." },
    },
    [38] = {
        {},
        { "Mystics heal. Kill or interrupt them first.", "Warriors interrupt your casting." },
        { "Immune to Nature damage and bleeds, so a Rogue's damage poisons, Rupture and Garrote do nothing." },
    },
    [41] = {
        { "Hatchlings resist Fire, Searing Whelps resist Nature.", "Skinnable." },
        { "Hatchlings resist Fire, Searing Whelps resist Nature.", "Skinnable." },
        { "Rogues are stealthed. Don't rest inside the camp.", "Shadow Mages summon a Voidwalker and cast hard. Kill them first." },
    },
    [44] = {
        { "Swashbucklers and Kidnappers disarm you.", "Freebooters shoot. Kill them first." },
        { "Broodguards release spiderlings when they die.", "Callers summon a Felhunter. Kill them first." },
        { "Shamans heal for a lot. Kill or interrupt them first.", "Mage-Lords cast hard.", "Brutes knock you back." },
        { bring = PURIFICATION, why = "cures the disease of the Jade Oozes, which slows your attacks and movement", "They resist Nature, so a Rogue's damage poisons do very little." },
    },
    [48] = {
        { "Windcallers stun you for up to 10 seconds. Kill or interrupt them first." },
        { bring = DEMON_SLAYING, why = "180 attack power against demons for 5 minutes", "While Jadefire burns, every melee hit costs you 50 health. It lasts 8 seconds.", "Satyrs resist Arcane." },
        { bring = PURIFICATION, why = "removes their curse, which halves all healing on you for 2 minutes", "Mages and Druids can remove it too.", "Gardeners heal. Kill them first." },
        { bring = POISON_CLEANSING, why = "the poison of the Ghouls hurts and drains mana", "Sorcerers cast Fire Nova. Don't stand next to several." },
    },
    [52] = {
        { "Moss Flayers hold you in place with roots." },
        { bring = DEMON_SLAYING, why = "180 attack power against demons for 5 minutes", "Tricksters can take control of you. Fight them one at a time.", "While Jadefire burns, every melee hit costs you 50 health. It lasts 8 seconds." },
        { bring = DEMON_SLAYING, why = "180 attack power against demons for 5 minutes", "They resist Arcane, and Satyrs burn your mana.", "Hellcallers rain fire. Keep moving." },
        { "Skeletal Terrors fear you. Kill them alone, away from other packs.", "Rotting Cadavers release worms when they die." },
    },
    [55] = {
        { "Take the quests Kindling, Kinda and Leaves to Ligatures first. Both count here." },
        { "Take the quests Kindling, Kinda and Leaves to Ligatures first. Both count here." },
        { "They drink Firewater and hit harder.", "Shamans heal. Kill or interrupt them first." },
        { bring = PURIFICATION, why = "removes their curse, which halves all healing on you for 2 minutes", "Mages and Druids can remove it too.", "Avengers enrage at 30% health." },
    },
    [58] = {
        { "They cast from range. Pull them around a corner to bring them to you." },
        { "Crazed Owlbeasts enrage at 50% health, Berserk ones at 30%.", "Moontouched ones heal." },
        { "They stun and slow you, so pull one at a time.", "They resist Frost.", "Skinnable." },
        { "They freeze you in place and slow you. Interrupt Frostbolt and Slow." },
    },
}

for _, bracket in ipairs(ns.brackets) do
    for index, camp in ipairs(bracket.camps) do
        camp.tips = campTips[bracket.min][index]
    end
end
