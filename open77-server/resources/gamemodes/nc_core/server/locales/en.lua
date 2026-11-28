-- English strings
NcLocales = NcLocales or {}
NcLocales.en = {
    started = "nc_core ready (locale: %s)",
    db_ready = "nc_logs table ready",
    db_failed = "could not create nc_logs: %s",
    console_needs_id = "From the console give a player id: %s <playerId>",
    player_not_found = "Player not found.",
    position_unavailable = "Your position is not available yet. Try again in a few seconds.",
    rate_limited = "Too fast! Wait a few seconds.",
    coords_result = "Position: x=%s  y=%s  z=%s  yaw=%s",
    addbiz_usage = "Usage: /addbiz <type> \"<label>\" [district]",
    addbiz_bad_type = "Invalid type. Allowed: %s",
    addbiz_bad_label = "Label must be 1 to %d characters.",
    addbiz_bad_district = "District is at most %d characters.",
    addbiz_saved = "Saved: %s (%s). The JSON line was printed to the server console.",
    addbiz_write_failed = "Could not write the file (%s). The JSON line was printed to the server console.",
}
