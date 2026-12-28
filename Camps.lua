local _, ns = ...

-- Camps are tried in order: the first is the default, clicking the arrow moves to the next.
-- map = uiMapID, x/y = map coordinates, radius = yards from the centre to the furthest edge of its outline (Outlines.lua).
-- gold = estimated gold per hour (left out where nobody has published one), drops = item IDs from Items.lua.
ns.brackets = {
    { min = 1, max = 4, camps = {
        { map = 1429, x = 48.9, y = 35.2, radius = 270, levels = "1-3", mobs = "Kobold vermin and workers", place = "Echo Ridge Mine" },
        { map = 1429, x = 53.8, y = 48.8, radius = 260, levels = "3-4", mobs = "Defias thugs", place = "Northshire Vineyards" },
        { map = 1426, x = 28.8, y = 75, radius = 300, levels = "1-2", mobs = "Rockjaw troggs", place = "Coldridge Valley" },
        { map = 1426, x = 27.4, y = 80.2, radius = 310, levels = "3-4", mobs = "Frostmane trolls", place = "Coldridge Valley, south" },
        { map = 1438, x = 55.2, y = 42.4, radius = 190, levels = "2-4", mobs = "Grells and grellkin", place = "Shadowglen" },
        { map = 1438, x = 56.7, y = 28, radius = 260, levels = "3-4", mobs = "Webwood spiders", place = "Shadowthread Cave" },
        { map = 2521, x = 39.7, y = 27.9, radius = 210, levels = "3-4", mobs = "Scrawny ursera", place = "West Zephras Isle" },
        { map = 2521, x = 36.9, y = 32.8, radius = 130, levels = "4-4", mobs = "Al'Aketh neophytes and brutes", place = "West Zephras Isle" },
    } },
    { min = 5, max = 6, camps = {
        { map = 1429, x = 39.7, y = 80.9, radius = 200, levels = "5-7", mobs = "Kobolds", place = "Fargodeep Mine" },
        { map = 1429, x = 54.1, y = 66.5, radius = 200, levels = "6-7", mobs = "Murlocs", place = "Crystal Lake" },
        { map = 1426, x = 41.7, y = 50.3, radius = 220, levels = "5-7", mobs = "Wendigos", place = "The Grizzled Den" },
        { map = 1438, x = 52.8, y = 50.6, radius = 160, levels = "5-7", mobs = "Grells and sprites", place = "Fel Rock" },
        { map = 2521, x = 42.3, y = 41.2, radius = 310, levels = "5-6", mobs = "Galestriders and prideclaws", place = "Central Zephras Isle" },
    } },
    { min = 7, max = 9, camps = {
        { map = 1429, x = 68.1, y = 41.8, radius = 210, levels = "8-10", mobs = "Riverpaw gnolls", place = "North-east Elwynn", drops = { 2589 } },
        { map = 1429, x = 78.9, y = 50.8, radius = 260, levels = "9-10", mobs = "Murlocs", place = "Stone Cairn Lake" },
        { map = 1426, x = 71.5, y = 54.2, radius = 310, levels = "8-10", mobs = "Rockjaw troggs", place = "Gol'Bolar Quarry", note = "Respawns were slowed on 6 November." },
        { map = 1438, x = 44.6, y = 58.8, radius = 300, levels = "6-9", mobs = "Gnarlpine furbolgs", place = "Ban'ethil Hollow" },
        { map = 2521, x = 48.2, y = 76.5, radius = 280, levels = "8-9", mobs = "Bandits", place = "South Zephras Isle" },
        { map = 2521, x = 63.1, y = 64.2, radius = 270, levels = "8-9", mobs = "Al'Aketh pillagers and preachers", place = "East Zephras Isle" },
    } },
    { min = 10, max = 12, camps = {
        { map = 1436, x = 46, y = 22.1, radius = 210, levels = "11-13", mobs = "Defias and kobolds", place = "Jangolode Mine" },
        { map = 1436, x = 55, y = 13.8, radius = 160, levels = "11-13", mobs = "Riverpaw gnolls", place = "North Westfall", drops = { 2589 } },
        { map = 1432, x = 36.7, y = 20.6, radius = 270, levels = "10-14", mobs = "Tunnel Rat kobolds", place = "Silver Stream Mine" },
        { map = 1432, x = 32.5, y = 74.9, radius = 160, levels = "11-12", mobs = "Stonesplinter troggs", place = "Stonesplinter Valley" },
        { map = 1439, x = 42.7, y = 60.4, radius = 190, levels = "10-13", mobs = "Highborne ghosts", place = "South of Auberdine" },
        { map = 2521, x = 62, y = 50.4, radius = 270, levels = "10-11", mobs = "Al'Aketh guardians", place = "East Zephras Isle" },
    } },
    { min = 13, max = 16, camps = {
        { map = 1436, x = 30.2, y = 52, radius = 220, levels = "13-16", mobs = "Riverpaw gnolls", place = "Alexston Farmstead", drops = { 2589 } },
        { map = 1436, x = 31.4, y = 68.1, radius = 180, levels = "13-16", mobs = "Riverpaw gnolls", place = "Demont's Place", drops = { 2589 } },
        { map = 1436, x = 43.1, y = 72.4, radius = 310, levels = "13-16", mobs = "Defias", place = "Moonbrook" },
        { map = 1436, x = 45.2, y = 11.2, radius = 240, levels = "13-14", mobs = "Sand crawlers", place = "Longshore" },
        { map = 1432, x = 35.4, y = 89.8, radius = 300, levels = "13-16", mobs = "Stonesplinter troggs", place = "Stonesplinter Valley, south" },
        { map = 1439, x = 55.6, y = 34.9, radius = 150, levels = "15-17", mobs = "Stormscale naga", place = "Cliffspring River" },
    } },
    { min = 17, max = 19, camps = {
        { map = 1436, x = 61.2, y = 73.7, radius = 260, levels = "16-19", mobs = "Riverpaw gnolls", place = "The Dust Plains", drops = { 2589 } },
        { map = 1433, x = 51.2, y = 59.5, radius = 300, levels = "16-20", mobs = "Murlocs", place = "Lake Everstill" },
        { map = 1439, x = 59, y = 20.8, radius = 290, levels = "18-20", mobs = "Stormscale naga", place = "North-east Darkshore" },
    } },
    { min = 20, max = 23, camps = {
        { map = 1437, x = 60.3, y = 71.7, radius = 300, levels = "20-23", mobs = "Mosshide gnolls", place = "Mosshide Fen, south", gold = "1.6g", drops = { 4306, 2592 } },
        { map = 1437, x = 62.5, y = 59.9, radius = 230, levels = "20-23", mobs = "Mosshide gnolls", place = "Mosshide Fen, north", gold = "1.6g", drops = { 4306, 2592 } },
        { map = 1437, x = 42.1, y = 32.2, radius = 270, levels = "22-26", mobs = "Mosshide gnolls", place = "North Wetlands", gold = "1.6g", drops = { 4306, 2592 } },
        { map = 1437, x = 15, y = 37, radius = 310, levels = "20-24", mobs = "Bluegill murlocs", place = "Bluegill Marsh" },
    } },
    { min = 24, max = 27, camps = {
        { map = 1437, x = 66.4, y = 48, radius = 260, levels = "23-27", mobs = "Red whelps", place = "South of Grim Batol", gold = "2.4-8g", drops = { 8499, 4402 } },
        { map = 1437, x = 62.5, y = 38, radius = 290, levels = "23-27", mobs = "Red whelps", place = "West of Grim Batol", gold = "2.4-8g", drops = { 8499, 4402 } },
        { map = 1431, x = 20.6, y = 36, radius = 310, levels = "24-28", mobs = "Undead", place = "Raven Hill Cemetery", drops = { 4306, 2592 } },
        { map = 1437, x = 35.2, y = 30.9, radius = 310, levels = "22-27", mobs = "Mosshide gnolls", place = "North Wetlands, west", gold = "1.6g", drops = { 4306, 2592 } },
    } },
    { min = 28, max = 29, camps = {
        { map = 1431, x = 18, y = 34.7, radius = 280, levels = "26-29", mobs = "Undead", place = "Raven Hill Cemetery", drops = { 4306, 2592 } },
        { map = 1431, x = 66.2, y = 73.5, radius = 280, levels = "26-31", mobs = "Nightbane worgen", place = "The Rotting Orchard" },
        { map = 1437, x = 46.8, y = 45.7, radius = 290, levels = "26-28", mobs = "Dragonmaw orcs", place = "Angerfang Encampment" },
    } },
    { min = 30, max = 33, camps = {
        { map = 1434, x = 32.7, y = 13.8, radius = 310, levels = "30-35", mobs = "Tigers and panthers", place = "North-west Stranglethorn", gold = "7g", drops = { 1688, 1686, 12202 } },
        { map = 1434, x = 42.6, y = 13.5, radius = 400, levels = "30-33", mobs = "Panthers and tigers", place = "Near Kurzen's Compound", gold = "7g", drops = { 1688, 1686, 12202 } },
        { map = 1417, x = 33.6, y = 44.9, radius = 190, levels = "32-34", mobs = "Boulderfist ogres", place = "Central Arathi", note = "Avoid the elite ogres to the south-west." },
        { map = 1417, x = 32.3, y = 28.7, radius = 170, levels = "30-33", mobs = "Syndicate", place = "Northfold Manor", gold = "3.3g", drops = { 4306, 251386, 4495 } },
    } },
    { min = 34, max = 37, camps = {
        { map = 1435, x = 14, y = 61.7, radius = 150, levels = "34-36", mobs = "Dreaming whelps", place = "West Swamp of Sorrows", drops = { 8498, 4402 }, note = "Only about 13 spawns. Move on if someone is here." },
        { map = 1417, x = 67.6, y = 76.8, radius = 300, levels = "32-36", mobs = "Witherbark trolls", place = "Witherbark Village", gold = "3g", drops = { 4306, 4338, 11166 } },
        { map = 1434, x = 38.7, y = 37.2, radius = 300, levels = "37-38", mobs = "Panthers and tigresses", place = "East of Grom'gol", gold = "7g", drops = { 1688, 1686, 12202 } },
        { map = 1445, x = 57.3, y = 14, radius = 270, levels = "35-38", mobs = "Mirefin murlocs", place = "Dreadmurk Shore", note = "Some Dustwallow murlocs were slowed on 5 November." },
    } },
    { min = 38, max = 40, camps = {
        { map = 2548, x = 30, y = 73, radius = 170, levels = "39-42", mobs = "Cinderscale whelps", place = "Cinderscale cave", gold = "35g with Skinning", drops = { 4402, 281650 }, note = "Entrance near 30, 70. Watch for Scaldaron, a level 43 rare elite." },
        { map = 1434, x = 45.2, y = 33.4, radius = 310, levels = "39-40", mobs = "Skullsplitter trolls", place = "East Stranglethorn" },
        { map = 1418, x = 18.8, y = 43, radius = 200, levels = "37-39", mobs = "Lesser rock elementals", place = "West Badlands", gold = "9-12g", drops = { 7067 } },
    } },
    { min = 41, max = 43, camps = {
        { map = 1445, x = 44.7, y = 78.2, radius = 300, levels = "41-43", mobs = "Searing whelps", place = "Wyrmbog, south", gold = "19g", drops = { 10822, 4402 } },
        { map = 1445, x = 47.9, y = 69, radius = 300, levels = "41-43", mobs = "Searing whelps", place = "Wyrmbog, north", gold = "19g", drops = { 10822, 4402 } },
        { map = 1446, x = 64.3, y = 38.3, radius = 350, levels = "40-45", mobs = "Wastewander bandits", place = "North-east Tanaris", drops = { 4306, 4338 } },
    } },
    { min = 44, max = 47, camps = {
        { map = 1446, x = 73.7, y = 46.5, radius = 310, levels = "44-45", mobs = "Southsea pirates", place = "Lost Rigger Cove", gold = "7-12g", drops = { 4338, 9249 } },
        { map = 1425, x = 33.8, y = 70.3, radius = 310, levels = "44-46", mobs = "Witherbark trolls", place = "South Hinterlands" },
        { map = 1444, x = 60.1, y = 69.1, radius = 310, levels = "42-47", mobs = "Gordunni ogres", place = "South Feralas", gold = "4.3g", drops = { 4338, 251464 } },
        { map = 1425, x = 57.7, y = 42.5, radius = 150, levels = "46-48", mobs = "Oozes", place = "Agol'watha" },
    } },
    { min = 48, max = 51, camps = {
        { map = 1444, x = 39.3, y = 13.5, radius = 240, levels = "48-50", mobs = "Northspring harpies", place = "Ruins of Ravenwind", gold = "10-11g", drops = { 5117 }, note = "Hold the plumes: they may sell for more during the Darkmoon Faire." },
        { map = 1448, x = 41.2, y = 85.2, radius = 300, levels = "49-51", mobs = "Jadefire satyrs", place = "South Felwood", drops = { 14256, 14047, 12662 } },
        { map = 1448, x = 48.1, y = 90.9, radius = 190, levels = "48-50", mobs = "Deadwood furbolgs", place = "Deadwood Village" },
        { map = 1422, x = 51.5, y = 79.5, radius = 270, levels = "50-52", mobs = "Undead", place = "Sorrow Hill", drops = { 14047 } },
    } },
    { min = 52, max = 54, camps = {
        { map = 1448, x = 56.1, y = 18.6, radius = 270, levels = "52-54", mobs = "Warpwood shredders", place = "Irontree Cavern", gold = "30-52g", drops = { 12803 } },
        { map = 1448, x = 42, y = 18, radius = 280, levels = "52-54", mobs = "Jadefire satyrs", place = "North-west Felwood", gold = "16g", drops = { 13486, 14256, 14047, 12662 } },
        { map = 1447, x = 66.3, y = 17.7, radius = 160, levels = "51-53", mobs = "Legashi satyrs", place = "North Azshara", gold = "17g", drops = { 14256, 14047 } },
        { map = 1422, x = 46.6, y = 51.6, radius = 180, levels = "52-54", mobs = "Undead", place = "Dalson's Tears", gold = "17g", drops = { 14047 } },
    } },
    { min = 55, max = 57, camps = {
        { map = 2482, x = 57.8, y = 76.5, radius = 250, levels = "55-56", mobs = "Tainted shrubbery", place = "Tainted Foothills", gold = "30g or more", drops = { 12803 } },
        { map = 2482, x = 60.8, y = 68.5, radius = 310, levels = "55-56", mobs = "Tainted shrubbery", place = "North of the Tainted Foothills", gold = "30g or more", drops = { 12803 } },
        { map = 1452, x = 67.2, y = 36.8, radius = 190, levels = "55-58", mobs = "Winterfall furbolgs", place = "Winterfall Village", gold = "25g", drops = { 12431, 12820, 14047 } },
        { map = 1448, x = 62.1, y = 8.9, radius = 210, levels = "53-55", mobs = "Deadwood furbolgs", place = "Felpaw Village" },
    } },
    { min = 58, max = 60, camps = {
        { map = 1430, x = 63.6, y = 76.5, radius = 110, levels = "57-58", mobs = "Deadwind warlocks", place = "Caves near Karazhan", gold = "4g plus the formula", drops = { 16246, 14047 }, note = "Few spawns. The formula drops about once per 110 kills." },
        { map = 1452, x = 65.1, y = 21.2, radius = 300, levels = "56-59", mobs = "Owlbeasts", place = "The Hidden Grove", gold = "14g", drops = { 12207, 11419 } },
        { map = 1452, x = 68.1, y = 41.7, radius = 310, levels = "55-58", mobs = "Ice Thistle yetis", place = "East Winterspring", gold = "26g", drops = { 8170, 10620, 12363 } },
        { map = 1422, x = 55, y = 23.3, radius = 60, levels = "57-58", mobs = "Scarlet spellbinders", place = "Hearthglen", gold = "7-10g plus the formula", drops = { 16252, 14047 }, note = "Few spawns, expect elites nearby. The Crusader formula is a very rare drop." },
    } },
}
