# GrindArrow

World of Warcraft: Forever addon that points to the nearest grinding camp for your level (1-60). Made for Alliance: Horde can use it too, but has no camps of its own for the first levels.

- Arrow to the nearest camp, click it for the next one in the same zone
- Fastest way to the camp with walks, flights and boats, on the map and minimap with numbered pins, which the arrow follows (needs Polestar)
- Map pins and outlines for the camps, with mobs, gold per hour and world drops
- Hides camps whose mobs are friendly to your faction, and marks the ones in enemy territory
- Stars on the top spots, with the XP and gold per hour someone really got there
- Tips per camp: what to bring and which abilities to look out for
- Grind timer with XP per hour compared to questing
- Buffs window with the best (or budget) consumables for your level
- Gear window with the best upgrades from your Auctionator scans, up to the price you set and for the stats you pick

Uses Auctionator, Auctioneer, Questie, Polestar and OpenMap when they are installed. None of them are required.

## Install

In the `World of Warcraft/_forever_/Interface/AddOns` folder:

```
git clone https://github.com/ulrichWessmann/GrindArrow.git
```

Run `git pull` in the `GrindArrow` folder to update, then restart the game.

## Commands

| Command | |
| --- | --- |
| `/garrow` | Turn the arrow on or off |
| `/garrow next` | Next camp in the zone |
| `/garrow timer` | Grind timer |
| `/garrow buffs` | Buffs window |
| `/garrow gear` | Gear upgrades |
| `/garrow settings` | Settings |
| `/garrow reset` | Reset the arrow position |

## Credits

- The camp outlines (`Outlines.lua`) and mob IDs (`Mobs.lua`) are built from [QuestieDB](https://github.com/Questie/QuestieDB) by the Questie team and contributors.
- Mob abilities in `Tips.lua` were looked up in the [CMaNGOS Classic database](https://github.com/cmangos/classic-db).
- The camp list started from [this grinding zones video](https://www.youtube.com/watch?v=ju0eX7sOCiE), with more camps and tips from [Treymanblok's AOE leveling guide](https://www.youtube.com/watch?v=xXbuaMev_dk).
- The stars are the best spots of [Corealis](https://www.youtube.com/@Corealis73), who grinded to 60 as a Retribution Paladin with buffs. The numbers are his, partly collected by [NOHITJEROME](https://www.youtube.com/watch?v=tpdWCh2w6T8).
- The routes are calculated by the travel planner and pathfinder of [Polestar](https://github.com/Polestar-Guides/polestar), which started from [Shortest Path Forever](https://github.com/cjber/shortest-path-forever) by Cillian Berragan.
- Consumable levels and strengths are from [Wowhead](https://www.wowhead.com/forever/items/consumables/elixirs).

This addon is not affiliated with Questie, Polestar or Blizzard Entertainment.

## License

[GPLv3](LICENSE)
