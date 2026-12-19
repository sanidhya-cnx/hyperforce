# HyperForce

Open project.godot in Godot 4.8 and press F5. The arena uses the Compatibility renderer. Click the game canvas to focus it in a browser.

## Controls

Move with WASD, hold Shift to walk and press Space to jump. Left-click once per strike. Three follow-ups can be buffered. Jump and left-click for an aerial kick. Ground combos cycle in this order, advancing on completion or after 0.95 seconds of inactivity.

1. Jab → cross → roundhouse
2. Hook → knee → side kick
3. Front kick → cross → uppercut
4. Jab → hook → spinning kick
5. Punch → front kick → cross → heavy kick

Finishers deal 30 damage instead of 20 and push harder. Q and R can be buffered between strikes.

- **Q** fires a 45-damage burst after 0.12 seconds. Cooldown is two seconds.
- **Hold E** to track a visible enemy. Without a target, steer with WASD. The beam follows the visor, slows movement and deals 8 damage every 0.2 seconds to each opponent along its path. Release to recharge. After depletion, release before starting again.
- **Keyboard R** charges for 0.54 seconds and fires a wide 85-damage blast. A radial shockwave interrupts nearby enemies without a second damage hit. Cooldown is 10 seconds.

Q and R aim at visible mobile enemies within 16 units. Face the training dummy manually. Walls block beam damage. The HUD counts successful hits, including individual beam ticks, with a 1.6-second inactivity reset.

Cyclops raises his guard within five units of a living enemy and relaxes two seconds after the last one leaves. Enemies wait 0.8–1.5 seconds on entering melee range, then draw back their fist. Step away or stun them during the windup to cancel the hit.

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
