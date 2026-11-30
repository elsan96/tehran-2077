# nc_diag (temporary)

A diagnostic resource for the "camera doesn't turn with the mouse after the character creator" problem. It **only reads**; it changes nothing.

- After the creator closes (`open77_creator:visibility(false)`), it logs 15 samples, once a second, to the client log: `Open77.input.blocks`, `isCaptured`, the camera direction (`camera.view` forward), `camera.cameras` and `thirdPersonState`.
- Manual run: the `/ncdiag` command.
- If `fwd` stays the same while the mouse moves, the game camera isn't responding. `blocks` and `cam.holder` show who is holding it.
- Remove it from `resources.load` once the problem is fixed.
