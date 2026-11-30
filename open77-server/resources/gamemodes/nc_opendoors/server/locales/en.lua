-- English texts for nc_opendoors (console log only)
NcOpenDoorsLocales = NcOpenDoorsLocales or {}
NcOpenDoorsLocales.en = {
    disabled = "[nc_opendoors] disabled (Enabled = false).",
    started = "[nc_opendoors] ready: %d doors opened.",
    status = "[nc_opendoors] %d doors held, %d released, %d refused.",
    claim_failed = "[nc_opendoors] could not claim door %s: %s",
    configure_failed = "[nc_opendoors] could not open door %s: %s",
    cap_reached = "[nc_opendoors] reached the cap of %d doors; new doors stay as they are.",
    rescan = "[nc_opendoors] door journal fell behind; rescanning.",
}
