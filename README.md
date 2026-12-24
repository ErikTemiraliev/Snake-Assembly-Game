# Pandora Snake

A 16-bit DOS Snake game prototype written in NASM. It builds as a `.COM` program and runs in DOSBox-X.

## Current features

- Centered Pandora-themed title menu with keyboard navigation.
- Cyan game board and green score display.
- Four-segment snake with arrow-key movement and body following.
- Slower vertical movement to account for the DOS text-cell proportions.
- Wall collision ends the round; `Esc` returns to the menu.

Food, growth, and score updates are not implemented yet.

## Build

Install NASM, then run this from the project directory:

```sh
nasm -f bin interface.asm -o interface.com
```

## Run in DOSBox-X

At the DOSBox-X prompt, mount this project directory and launch the program:

```text
mount c "/Users/erik/Desktop/Snake-Assembly-Game"
c:
interface.com
```

Use the up/down arrows to select a menu item and Enter to choose it. During the game, use the arrow keys to steer and Esc to return to the menu. Recompile after changing `interface.asm` so DOSBox-X runs the latest `interface.com`.
