// nc_clothing: منطق پنل لباس‌فروشی و کمد. فقط نمایش؛ سرور قیمت، مالکیت و پرداخت را دوباره چک می‌کند.
(function () {
  "use strict";
  const $ = (id) => document.getElementById(id);
  const bridge = window.Open77;
  const emit = (name, value) => { if (bridge) bridge.emit(name, value || {}); };
  const action = (payload) => emit("cl:action", payload);
  // جدول خالی Lua به‌صورت {} می‌رسد، نه []
  const arr = (v) => Array.isArray(v) ? v : (v && typeof v === "object" ? Object.values(v) : []);

  let data = null, ui = {}, tab = null, confirmFn = null;
  let items = {};            // [slot] = [{ r, n }]
  let done = {};             // [slot] = true وقتی کامل رسید
  let owned = [], ownedNext = [];
  const invalid = new Set();   // لباس‌هایی که سرور رد کرد (ناجور با بدن یا کاتالوگ)
  const byName = (a, b) => a.n.localeCompare(b.n);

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

  function guard(fn) {
    try { fn(); } catch (err) { emit("cl:error", { message: String(err && err.stack || err) }); }
  }

  const categories = () => arr(data && data.categories);
  const catBySlot = (slot) => categories().find((c) => c.slot === slot);
  const catById = (id) => categories().find((c) => c.id === id);
  const previewOf = (slot) => arr(data && data.preview).find((p) => p.slot === slot);
  const ownedSet = () => new Set(owned.map((o) => o.r));

  function priceText(record, cat) {
    const special = data && data.prices && data.prices[record];
    return special ? special.text : cat.priceText;
  }

  function selectTab(id) {
    tab = id;
    $("search").value = "";
    const cat = catById(id);
    if (cat && !done[cat.slot]) emit("cl:category", { slot: cat.slot });
    renderTabs();
    renderItems();
  }

  function renderTabs() {
    const nav = $("tabs");
    nav.textContent = "";
    for (const c of categories()) {
      const b = button(c.label, () => selectTab(c.id), tab === c.id ? "active" : "");
      nav.appendChild(b);
    }
    nav.appendChild(button(t("closet"), () => selectTab("closet"), "closet" + (tab === "closet" ? " active" : "")));
  }

  function renderItems() {
    const list = $("items");
    list.textContent = "";
    const query = $("search").value.trim().toLowerCase();
    const mine = ownedSet();
    const status = $("status");
    status.textContent = "";

    if (tab === "closet") {
      $("takeOff").hidden = true;
      const rows = owned.filter((o) => !query || o.n.toLowerCase().includes(query));
      if (data.importing) status.textContent = t("closet_loading");
      else if (owned.length === 0) status.textContent = t("closet_empty");
      else if (rows.length === 0) status.textContent = t("empty");
      for (const o of rows) {
        const cat = catBySlot(o.s);
        if (!cat) continue;
        const p = previewOf(o.s);
        const li = el("li", null, "pick" + (p && p.record === o.r ? " selected" : ""));
        li.appendChild(el("span", o.n, "grow"));
        li.appendChild(el("span", cat.label, "tag"));
        li.addEventListener("click", () => action({ action: "try", slot: o.s, record: o.r }));
        list.appendChild(li);
      }
      return;
    }

    const cat = catById(tab);
    if (!cat) return;
    const take = $("takeOff");
    take.hidden = false;
    take.textContent = t("take_off", cat.label);
    const all = items[cat.slot] || [];
    const rows = all.filter((x) => !invalid.has(x.r) && (!query || x.n.toLowerCase().includes(query)));
    if (!done[cat.slot]) status.textContent = t("loading");
    else if (rows.length === 0) status.textContent = t("empty");
    const p = previewOf(cat.slot);
    for (const x of rows) {
      const li = el("li", null, "pick" + (p && p.record === x.r ? " selected" : ""));
      li.appendChild(el("span", x.n, "grow"));
      if (mine.has(x.r)) li.appendChild(el("span", t("owned"), "tag on"));
      else li.appendChild(el("span", priceText(x.r, cat), "tag"));
      li.addEventListener("click", () => action({ action: "try", slot: cat.slot, record: x.r }));
      list.appendChild(li);
    }
  }

  function renderCart() {
    const list = $("preview");
    list.textContent = "";
    const rows = arr(data.preview);
    if (rows.length === 0) list.appendChild(el("li", t("preview_empty"), "muted small"));
    for (const p of rows) {
      const cat = catBySlot(p.slot);
      if (!cat) continue;
      const li = el("li");
      const text = el("span", null, "grow");
      text.appendChild(el("span", cat.label, "cat"));
      text.appendChild(el("span", p.record ? (p.name || p.record) : t("removed")));
      li.appendChild(text);
      if (p.record) li.appendChild(el("span", p.owned ? t("owned") : p.priceText, p.owned ? "tag on" : "tag"));
      li.appendChild(button(t("undo"), () => action({ action: "try", slot: p.slot, record: "" }), "mini"));
      list.appendChild(li);
    }
    $("total").textContent = data.totalText;
    const paying = Number(data.total) > 0;
    $("payerRow").hidden = !paying;
    const payer = $("payer");
    const keep = payer.value;
    payer.textContent = "";
    for (const p of arr(data.payers)) payer.appendChild(option(p.id, p.label));
    if ([...payer.options].some((o) => o.value === keep)) payer.value = keep;
    const checkout = $("checkout");
    checkout.textContent = paying ? t("checkout_buy") : t("checkout_wear");
    checkout.disabled = rows.length === 0 || data.busy === true || data.importing === true;
    $("reset").disabled = rows.length === 0;
  }

  function showToast(text, ok) {
    const toast = $("toast");
    if (!text) { toast.hidden = true; return; }
    toast.textContent = text;
    toast.className = ok === false ? "bad" : "";
    toast.hidden = false;
  }

  function render(payload) {
    const first = !data;
    data = payload;
    ui = payload.ui || {};
    if (payload.invalid) invalid.add(payload.invalid);
    guard(() => {
      $("panel").hidden = false;
      $("camBar").hidden = false;
      $("title").textContent = payload.shop || t("title");
      $("search").placeholder = t("search");
      for (const n of document.querySelectorAll("[data-ui]")) n.textContent = t(n.dataset.ui);
    });
    if (first || !tab) {
      const c = categories()[0];
      guard(() => selectTab(c ? c.id : "closet"));
    } else {
      guard(renderTabs);
      guard(renderItems);
    }
    guard(renderCart);
    guard(() => showToast(payload.toast, payload.toastOk));
  }

  function onItems(payload) {
    const slot = payload.slot;
    if (payload.first) items[slot] = [];
    items[slot] = (items[slot] || []).concat(arr(payload.items));
    if (payload.done) { done[slot] = true; items[slot].sort(byName); }
    const cat = catById(tab);
    if (cat && cat.slot === slot && (payload.done || payload.first)) guard(renderItems);
  }

  function onOwned(payload) {
    if (payload.first) ownedNext = [];
    ownedNext = ownedNext.concat(arr(payload.items));
    if (payload.done) {
      owned = ownedNext.sort(byName);
      if (data) guard(renderItems);
    }
  }

  function close() {
    $("panel").hidden = true;
    $("camBar").hidden = true;
    $("confirm").hidden = true;
    dragging = false;
    document.body.classList.remove("dragging");
    data = null;
    tab = null;
  }

  // ---- اتاق پرو: دوربین ----
  const cam = (payload) => emit("cl:cam", payload);
  let dragging = false, lastX = 0, pendingYaw = 0;
  const outside = (el) => !el.closest("#panel, #camBar, #confirm");
  for (const b of document.querySelectorAll("#camBar [data-focus]")) {
    b.addEventListener("click", () => {
      for (const o of document.querySelectorAll("#camBar [data-focus]")) o.classList.toggle("active", o === b);
      cam({ focus: b.dataset.focus });
    });
  }
  $("rotL").addEventListener("click", () => cam({ yaw: -30 }));
  $("rotR").addEventListener("click", () => cam({ yaw: 30 }));
  $("zoomIn").addEventListener("click", () => cam({ zoom: 1 }));
  $("zoomOut").addEventListener("click", () => cam({ zoom: -1 }));
  document.addEventListener("mousedown", (e) => {
    if (!data || e.button !== 0 || !outside(e.target)) return;
    dragging = true; lastX = e.clientX;
    document.body.classList.add("dragging");
  });
  document.addEventListener("mousemove", (e) => {
    if (!dragging) return;
    pendingYaw += (e.clientX - lastX) * 0.35;
    lastX = e.clientX;
  });
  document.addEventListener("mouseup", () => { dragging = false; document.body.classList.remove("dragging"); });
  document.addEventListener("wheel", (e) => {
    if (!data || !outside(e.target) || e.deltaY === 0) return;
    cam({ zoom: e.deltaY < 0 ? 1 : -1 });
  }, { passive: true });
  // کشیدن موس با فاصله‌ی 40 میلی‌ثانیه فرستاده می‌شود (نه هر حرکت)
  setInterval(() => {
    if (Math.abs(pendingYaw) < 0.5) return;
    const yaw = Math.max(-90, Math.min(90, pendingYaw));
    pendingYaw = 0;
    cam({ yaw });
  }, 40);

  $("close").addEventListener("click", () => { close(); emit("cl:close"); });
  $("search").addEventListener("input", () => guard(renderItems));
  $("takeOff").addEventListener("click", () => {
    const cat = catById(tab);
    if (cat) action({ action: "try", slot: cat.slot, record: false });
  });
  $("reset").addEventListener("click", () => action({ action: "reset" }));
  $("checkout").addEventListener("click", () => {
    if (!data) return;
    const payload = { action: "checkout", payer: $("payer").value };
    if (Number(data.total) > 0) ask(t("confirm_buy", data.totalText), () => action(payload));
    else action(payload);
  });
  $("confirmYes").addEventListener("click", () => { $("confirm").hidden = true; if (confirmFn) confirmFn(); confirmFn = null; });
  $("confirmNo").addEventListener("click", () => { $("confirm").hidden = true; confirmFn = null; });
  document.addEventListener("keydown", (e) => { if (e.key === "Escape" && data) { close(); emit("cl:close"); } });

  // برای پیش‌نمایش در مرورگر
  window.ncCloth = { render, onItems, onOwned };
  if (!bridge) return;
  bridge.on("cl:data", render);
  bridge.on("cl:items", onItems);
  bridge.on("cl:owned", onOwned);
  bridge.on("cl:close", close);
  emit("cl:ready");
  if (typeof bridge.ready === "function") bridge.ready();
})();
