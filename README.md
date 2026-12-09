# The Last One: Jeet's Story

A 2D pixel-art zombie survival game, made solo in 8 days with Godot 4 and GDScript.

**[Play it free in your browser](https://numbww.itch.io/the-last-one)**

![Gameplay screenshot](docs/screenshot.png)

## The game

The city went quiet three days ago, and Jeet thinks he's the last one left. Survive five waves of zombies, find the notes hidden around the map, and work out why they keep coming for him.

## Controls

| Key | Action |
|---|---|
| W A S D | Move |
| Shift | Run |
| Mouse | Aim |
| Left click | Shoot |
| R | Reload |
| Esc or P | Pause |

## Features

- 3 zombie types: walkers, fast runners and slow, heavy brutes
- 5 waves that get harder, with loot after each one
- Pickups for ammo, health and food, plus hidden weapon upgrades
- Story told through phone messages and notes found around the map
- Night lighting, fog, hit effects and a low-health warning
- Main menu, intro, pause menu, volume settings, game over and ending screens
- Runs in the browser (web export)

## Built with

- Godot 4.7, GDScript, Compatibility renderer
- Pixel art and sound effects made for this project
- [Press Start 2P](https://fonts.google.com/specimen/Press+Start+2P) font (SIL Open Font License, see `fonts/OFL.txt`)

## Run it yourself

1. Install [Godot 4.7](https://godotengine.org/download) (the standard version, not .NET).
2. Clone or download this repository.
3. Open Godot, click **Import**, and pick the `project.godot` file.
4. Press **F5**.

## How the code is organised

```
art/        sprites, tiles and menu background
audio/      sound effects and music
fonts/      pixel font
scenes/     menu, intro, main game, player, zombie
scripts/    all game logic
  components/health_component.gd   reusable health, used by Jeet and the zombies
  player.gd, weapon.gd             movement, aiming, hitscan shooting
  zombie.gd                        zombie AI (idle, chase, attack) and the 3 types
  wave_manager.gd                  spawns the waves and makes sure each one ends
  hud.gd, story.gd, pause_menu.gd  interface, phone messages, pause
  sfx.gd, ui_theme.gd              sound system and menu look
shaders/    hit flash
```

## What I learned

This is my first Godot project. I come from Java, so the parts that helped most were signals (like listeners), reusable components, and testing each piece before adding the next. The hardest bugs were the small ones: zombies stuck behind walls, a wave that never ended, and loot placed in the wrong node.

## Author

Jeet Thakare
