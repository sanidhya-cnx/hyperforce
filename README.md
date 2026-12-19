# HyperForce

Open project.godot in Godot 4.8 and press F5. The arena uses the Compatibility renderer. Click the game canvas to focus it in a browser.

## Controls

Move with WASD, hold Shift to walk and press Space to jump. Left-click is light (L), right-click is heavy (H). Press once per strike. Two more inputs can be queued during a strike. Follow-ups start after 0.30 seconds, before the recovery clip ends.

| Input | Sequence |
| --- | --- |
| L L L | Right jab, cross, uppercut |
| L L H | Right jab, cross, roundhouse |
| L H L | Right jab, side kick, hook |
| H H L | Front kick, spinning kick, left jab |
| L H H | Right jab, knee, heavy kick |
| L L Q | Right jab, cross, optic burst |
| H L Q | Front kick, uppercut, optic burst |
| Jump + H | Aerial kick |

For the knee, buffer the third heavy input **before the second impact**. The shared opening otherwise extends into a side kick. A late heavy still delivers the heavy finisher. Q is also available outside combos and needs to be off cooldown.

- **Q** fires a 45-damage burst after 0.12 seconds. Cooldown is two seconds.
- **Hold E** and steer with WASD. The beam follows facing, slows movement and deals 8 damage every 0.2 seconds to each opponent along its path. Release to recharge. After depletion, release before starting again.
- **Keyboard R** charges for 0.54 seconds and fires a wide 85-damage blast. Cooldown is 30 seconds.

Q and R aim at visible mobile enemies within 16 units. Face the training dummy manually. Walls block beam damage. The HUD counts successful hits, including individual beam ticks, with a 1.6-second inactivity reset.

## Tuning and testing

In player.tscn, inspect Player for the buffer duration, Melee for reach, force and timing, Melee/Combo for paths and timeout, Optics for ability settings and HUD for the hit counter. Enemy recovery settings are on the enemy root. The rig layers procedural bone rotations over AnimationPlayer timing tracks. The GLB remains unchanged.

Run the tests from the project directory with Godot on PATH. Check for a PASS from each file and no script errors.

```sh
godot --headless --import
for test in tests/*.gd; do
  godot --headless --fixed-fps 60 --quit-after 1800 -s "$test"
done
```

For Web, install matching export templates. The existing preset points to a local .godot/webtest/release.zip. On a fresh checkout clear the custom release template in the Web preset to use installed templates, or provide the matching archive there. Export to build/web/index.html and serve with `python3 -m http.server 8060 --directory build/web`. Open http://localhost:8060/.
