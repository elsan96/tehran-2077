// nc_vehicles: منطق پنل کاردیلر و گاراژ. فقط نمایش؛ سرور همه‌چیز را دوباره چک می‌کند.
(function () {
  "use strict";
  const $ = (id) => document.getElementById(id);
  const bridge = window.Open77;
  const emit = (name, value) => { if (bridge) bridge.emit(name, value || {}); };
  const action = (payload) => emit("veh:action", payload);
  // جدول خالی Lua به‌صورت {} می‌رسد، نه []
  const arr = (v) => Array.isArray(v) ? v : (v && typeof v === "object" ? Object.values(v) : []);

  let data = null, ui = {}, selected = null, confirmFn = null;

  const t = (key, ...args) => {
    let text = ui[key] || key;
    for (const a of args) text = text.replace(/%[sd]/, String(a));
    return text;
  };

  function el(tag, text, cls) {
    const n = document.createElement(tag);
    if (text !== undefined && text !== null) n.textContent = String(text);
    if (cls) n.className = cls;
    return n;
  }

  function button(text, onClick, cls) {
    const b = el("button", text, cls);
    b.type = "button";
    b.addEventListener("click", onClick);
    return b;
  }

  function option(value, text) {
    const o = el("option", text);
    o.value = value;
    return o;
  }

  function ask(text, fn) {
    $("confirmText").textContent = text;
    confirmFn = fn;
    $("confirm").hidden = false;
  }

  function renderPayers() {
    const target = $("target").value;
    const payer = $("payer");
    const keep = payer.value;
    payer.textContent = "";
    payer.appendChild(option("bank", t("pay_bank")));
    payer.appendChild(option("cash", t("pay_cash")));
    if (target && target !== "self") {
      const tg = arr(data.targets).find((x) => x.id === target);
      payer.appendChild(option("org", t("pay_org", tg ? tg.label : target)));
    }
    if ([...payer.options].some((o) => o.value === keep)) payer.value = keep;
  }

  function renderDealer() {
    $("title").textContent = t("dealer_title");
    const list = $("catalog");
    list.textContent = "";
    for (const item of arr(data.catalog)) {
      const li = el("li", null, "pick" + (selected === item.index ? " selected" : ""));
      li.appendChild(el("span", item.label, "grow"));
      li.appendChild(el("span", item.class, "tag"));
      li.appendChild(el("span", item.priceText));
      li.addEventListener("click", () => { selected = item.index; renderDealer(); });
      list.appendChild(li);
    }
    const target = $("target");
    const keep = target.value;
    target.textContent = "";
    for (const tg of arr(data.targets)) target.appendChild(option(tg.id, tg.label));
    if ([...target.options].some((o) => o.value === keep)) target.value = keep;
    renderPayers();
    $("buyBtn").disabled = selected === null;
  }

  function renderGarage() {
    $("title").textContent = t("garage_title");
    const list = $("vehicles");
    list.textContent = "";
    const vehicles = arr(data.vehicles);
    if (vehicles.length === 0) list.appendChild(el("li", t("no_vehicles"), "muted"));
    for (const v of vehicles) {
      const li = el("li");
      li.appendChild(el("span", v.label, "grow"));
      li.appendChild(el("span", v.plate, "plate"));
      li.appendChild(el("span", v.stateLabel, "tag" + (v.state === "stored" ? " on" : "")));
      if (v.canTakeOut) li.appendChild(button(t("take_out"), () => action({ action: "takeOut", plate: v.plate }), "primary"));
      list.appendChild(li);
    }
    $("storeBtn").disabled = !data.canStore;
  }

  // گاراژ سازمان
  let designFor = null;   // پلاکی که پنل طراحی‌اش باز است

  function renderOrg() {
    $("title").textContent = t("org_garage_title", data.orgLabel || "");
    const list = $("orgVehicles");
    list.textContent = "";
    const vehicles = arr(data.vehicles);
    if (vehicles.length === 0) list.appendChild(el("li", t("no_org_vehicles"), "muted"));
    for (const v of vehicles) {
      const li = el("li");
      if (data.designer) {
        const name = el("input", null, "name");
        name.type = "text"; name.value = v.label; name.maxLength = 32;
        li.appendChild(name);
        li.appendChild(button(t("rename"), () => action({ action: "rename", plate: v.plate, label: name.value })));
        const rank = el("select");
        for (const r of arr(data.ranks)) rank.appendChild(option(String(r.rank), r.label));
        rank.value = String(v.minRank);
        rank.title = t("min_rank");
        rank.addEventListener("change", () => action({ action: "setMinRank", plate: v.plate, rank: Number(rank.value) }));
        li.appendChild(rank);
      } else {
        li.appendChild(el("span", v.label, "grow"));
        li.appendChild(el("span", v.minRankLabel, "tag"));
      }
      li.appendChild(el("span", v.plate, "plate"));
      li.appendChild(el("span", v.stateLabel, "tag" + (v.state === "stored" ? " on" : "")));
      if (v.canTakeOut) li.appendChild(button(t("take_out"), () => action({ action: "takeOut", plate: v.plate }), "primary"));
      list.appendChild(li);
    }
    $("designBox").hidden = !data.designer;
    const dlist = $("designable");
    dlist.textContent = "";
    for (const d of arr(data.designable)) {
      const li = el("li");
      li.appendChild(el("span", d.label, "grow"));
      li.appendChild(el("span", d.plate, "plate"));
      li.appendChild(button(t("design"), () => action({ action: "designOpen", plate: d.plate }), "primary"));
      dlist.appendChild(li);
    }
    $("orgStoreBtn").disabled = !data.canStore;
  }

  function renderDesign() {
    const d = data.design;
    $("title").textContent = t("design_title", data.designLabel || "");
    $("dPrimary").value = d.primary;
    $("dSecondary").value = d.secondary;
    const prof = $("dProfile");
    prof.textContent = "";
    prof.appendChild(option("", t("livery_none")));
    for (const p of arr(d.profiles)) prof.appendChild(option(p.id, p.label));
    prof.value = d.profile || "";
    $("dNeonOn").checked = !!d.neonOn;
    $("dNeonColor").value = d.neonColor;
    const tint = $("dTint");
    tint.textContent = "";
    for (let i = 0; i <= 3; i++) tint.appendChild(option(String(i), t("tint_" + i)));
    tint.value = String(d.tint || 0);
    $("dPlate").value = d.plateText || "";
  }

  function showToast(text, ok) {
    const box = $("toast");
    if (!text) { box.hidden = true; return; }
    box.textContent = text;
    box.className = ok === false ? "bad" : "";
    box.hidden = false;
  }

  function render(payload) {
    if (!data || data.mode !== payload.mode) selected = null;
    data = payload;
    ui = payload.ui || ui;
    $("panel").hidden = false;
    const parts = [
      () => document.querySelectorAll("[data-ui]").forEach((n) => { n.textContent = t(n.dataset.ui); }),
      () => {
        if (payload.mode !== "orggarage") designFor = null;
        else if (payload.design && payload.designPlate) designFor = payload.designPlate;
        const inDesign = payload.mode === "orggarage" && designFor !== null && !!payload.design;
        $("view-dealer").hidden = payload.mode !== "dealer";
        $("view-garage").hidden = payload.mode !== "garage";
        $("view-org").hidden = payload.mode !== "orggarage" || inDesign;
        $("view-design").hidden = !inDesign;
      },
      () => {
        if (payload.mode === "dealer") renderDealer();
        else if (payload.mode === "garage") renderGarage();
        else if (designFor !== null && payload.design) renderDesign();
        else renderOrg();
      },
      () => showToast(payload.toast, payload.toastOk),
    ];
    for (const part of parts) {
      try { part(); } catch (err) { emit("veh:error", { message: String(err && err.stack || err) }); }
    }
  }

  function close() {
    $("panel").hidden = true;
    $("confirm").hidden = true;
    data = null;
  }

  $("close").addEventListener("click", () => { close(); emit("veh:close"); });
  $("target").addEventListener("change", renderPayers);
  $("buyBtn").addEventListener("click", () => {
    const item = arr(data && data.catalog).find((x) => x.index === selected);
    if (!item) return;
    const payload = { action: "buy", index: item.index, target: $("target").value, payer: $("payer").value };
    ask(t("confirm_buy", item.label, item.priceText), () => action(payload));
  });
  $("storeBtn").addEventListener("click", () => action({ action: "store" }));
  $("orgStoreBtn").addEventListener("click", () => action({ action: "store" }));
  $("dSave").addEventListener("click", () => action({
    action: "design", plate: designFor,
    primary: $("dPrimary").value, secondary: $("dSecondary").value, profile: $("dProfile").value,
    neonOn: $("dNeonOn").checked, neonColor: $("dNeonColor").value,
    tint: Number($("dTint").value), plateText: $("dPlate").value,
  }));
  $("dBack").addEventListener("click", () => {
    designFor = null;
    if (data) { data.design = null; render(data); }
  });
  $("confirmYes").addEventListener("click", () => { $("confirm").hidden = true; if (confirmFn) confirmFn(); confirmFn = null; });
  $("confirmNo").addEventListener("click", () => { $("confirm").hidden = true; confirmFn = null; });
  document.addEventListener("keydown", (e) => { if (e.key === "Escape" && data) { close(); emit("veh:close"); } });

  window.ncVehRender = render;   // برای پیش‌نمایش در مرورگر
  if (!bridge) return;
  bridge.on("veh:data", render);
  bridge.on("veh:close", close);
  emit("veh:ready");
  if (typeof bridge.ready === "function") bridge.ready();
})();
