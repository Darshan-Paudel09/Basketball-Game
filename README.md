# Shot Timer

A small basketball shooting game made with [LÖVE](https://love2d.org/) (Lua). Hold the shot button to fill
the meter and release inside the green window to make the shot.

![Title screen](darshan%20paudel%20game/title%20screen.jpg)

## Modes
- **Unlimited Practice:** shoot as long as you want; tracks makes, attempts and percentage.
- **Until I Miss:** the green window starts wide and shrinks after every make. One miss ends the run.
  Your best streak is saved between sessions.

## Controls
| Input | Action |
|---|---|
| Space / W / Up (hold, release) | Shoot |
| Mouse click or Enter | Pick a mode on the title screen |
| Enter / Space after a miss | Play again |
| Esc | Back to the menu |

## Run it
1. Install LÖVE 11.x from [love2d.org](https://love2d.org/).
2. From this folder: `love "darshan paudel game"` (or drag the folder onto `love.exe`).

## How it works
`main.lua` is a single-file state machine (menu → game → game over). The release window is randomized each
shot within the right part of the meter; in *Until I Miss* its width shrinks by 10% of the meter per make,
down to a minimum. The ball's arc is animated with an eased path toward the hoop, and the high score is
saved with `love.filesystem`.
