A Commodore 64 port of Atari's Chopper Command
Download: [Latest Release](https://github.com/tonysavon/Chopper-Command-C64/releases/latest)

Coded in 6510 Asm using KickAssembler.
http://theweb.dk/KickAssembler/Main.html

## Screenshots

![Loading screen](screenshots/loading.png)
![In-game](screenshots/ingame.png)

## Build and run

Open this repository folder in VS Code with the Kick Assembler extension enabled.
Open `src/game.asm` and press **F6** to build and launch in VICE. Use **F5**
from any source file to build and run the configured startup file. The build
writes `build/game.prg`.

With KickAssembler configured, you can also assemble and launch from a terminal:

```sh
java -jar "/path/to/KickAss.jar" src/game.asm -odir "$PWD/build" -vicesymbols
x64sc -ntsc -autostartprgmode 1 -autostart build/game.prg
```

Use `-pal` or `-ntscold` to test the other VIC-II timings with the same PRG.

## Version 1.1

- **PAL / NTSC / Old-NTSC support**: Automatic VIC-II timing detection paces gameplay, beam updates, and title music consistently across PAL and NTSC machines.
- **Atari-faithful enemy AI**: Separate jet and helicopter horizontal speed tables across Waves 1–10, steady 1 px/frame vertical random-walk bobbing, instant turning with asymmetric Zone 2 / Zone 7 reversal, and periodic off-screen convoy attacks.
- **Overhauled enemy missiles**: Faster relaunch cadence, vertical convoy bomb drops and stationary flares, Wave 1–3 multiplexed vs. Wave 4+ horizontal Stage-1 flight, and ±2 px/frame Stage-2 splits.
- **Atari-matched convoy drift**: Convoy trucks and enemy patrol anchors advance in lockstep at 2.40 px/frame (`0.375` screen-widths/sec).
- **Controls & collision**: Refined helicopter turn-braking and look-ahead camera, plus frame-latched sprite-to-sprite collision handling.
- **Respawn & scoring parity**: `GET READY` waits for joystick input with zero post-spawn invincibility, surviving enemies redeploy while preserving surviving trucks, max reserve choppers increased to 6 (7 total), and wave-clear truck bonuses are awarded before life loss when ramming the last enemy.
