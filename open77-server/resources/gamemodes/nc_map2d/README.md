# nc_map2d

Makes the `op77_map3d` city map and minimap 2D (straight top-down view), without editing `op77_map3d` itself.

- On `op77_map3d:ready` it calls `exports.op77_map3d:setConfig` with `map.initialPitch = 0`, `map.maxPitch = 0` (tilting locked) and `minimap.tilt = vehicleTilt = 0`.
- Values live in `client/config.lua`. To allow tilting again, raise `maxPitch` (the map's default is 72).
- Load it after `op77_map3d` in `resources.load`. To go back to 3D, remove it from the list.
