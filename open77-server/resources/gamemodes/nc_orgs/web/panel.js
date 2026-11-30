// nc_orgs: منطق پنل بیس. فقط نمایش و فرستادن درخواست؛ سرور همه‌چیز را دوباره چک می‌کند.
(function () {
  "use strict";
  const $ = (id) => document.getElementById(id);
  const bridge = window.Open77;
  const emit = (name, value) => { if (bridge) bridge.emit(name, value || {}); };
  const action = (payload) => emit("panel:action", payload);
  // جدول خالی Lua به‌صورت {} می‌رسد، نه []؛ همه‌ی لیست‌ها از اینجا رد می‌شوند
  const arr = (v) => Array.isArray(v) ? v : (v && typeof v === "object" ? Object.values(v) : []);

  let data = null;
  let tab = "summary";
  let ui = {};
  let confirmFn = null;

  const t = (key, ...args) => {
    let text = ui[key] || key;
    for (const a of args) text = text.replace(/%[sd]/, String(a));
    return text;
  };

  function el(tag, text, cls) {
    const node = document.createElement(tag);
    if (text !== undefined && text !== null) node.textContent = String(text);
    if (cls) node.className = cls;
    return node;
  }

  function button(text, onClick, cls) {
    const b = el("button", text, cls);
    b.type = "button";
    b.addEventListener("click", onClick);
    return b;
  }

  function applyUi() {
    document.querySelectorAll("[data-ui]").forEach((n) => { n.textContent = t(n.dataset.ui); });
    $("amount").placeholder = t("amount");
    $("newLabel").placeholder = t("item");
    $("newPrice").placeholder = t("price");
  }

  function setTab(name) {
    tab = name;
    for (const v of ["summary", "members", "menu"]) $("view-" + v).hidden = v !== name;
    document.querySelectorAll("#tabs button").forEach((b) => b.classList.toggle("active", b.dataset.tab === name));
  }

  function renderTabs() {
    const tabs = $("tabs");
    tabs.textContent = "";
    const list = [["summary", "tab_summary"]];
    if (data.perms.members || data.perms.hire) list.push(["members", "tab_members"]);
    if (data.org.isJob) list.push(["menu", "tab_menu"]);
    for (const [name, key] of list) {
      const b = button(t(key), () => setTab(name));
      b.dataset.tab = name;
      tabs.appendChild(b);
    }
    if (!list.some(([name]) => name === tab)) tab = "summary";
    setTab(tab);
  }

  function renderSummary() {
    const me = data.me;
    $("rank").textContent = me.rankLabel;
    document.querySelectorAll(".job").forEach((n) => { n.hidden = !data.org.isJob; });
    if (data.org.isJob) {
      $("salary").textContent = me.salary + " " + t("every_min", me.payMinutes);
      $("dutyBtn").textContent = me.onDuty ? t("duty_off") : t("duty_on");
      $("dutyBtn").className = me.onDuty ? "primary" : "";
    }
    document.querySelectorAll(".bal").forEach((n) => { n.hidden = !data.perms.balance; });
    $("balance").textContent = data.balance || "";
    $("withdrawBtn").disabled = !data.perms.withdraw;
    $("withdrawNote").hidden = data.perms.withdraw;
    $("stashBtn").hidden = !data.perms.stash;
  }

  function renderMembers() {
    const list = $("members");
    list.textContent = "";
    $("memberCount").textContent = data.members ? t("members_count", data.memberCount) : "";
    for (const m of arr(data.members)) {
      const li = el("li");
      li.appendChild(el("span", m.name + (m.self ? " (" + t("you") + ")" : ""), "grow"));
      li.appendChild(el("span", m.rankLabel));
      const status = m.onDuty ? t("on_duty") : (m.online ? t("online") : t("offline"));
      li.appendChild(el("span", status, "tag" + (m.online ? " on" : "")));
      if (!m.self && m.below) {
        if (data.perms.promote) {
          li.appendChild(button(t("promote"), () => action({ action: "promote", key: m.key })));
          li.appendChild(button(t("demote"), () => action({ action: "demote", key: m.key })));
        }
        if (data.perms.fire) {
          li.appendChild(button(t("fire"), () => ask(t("confirm_fire", m.name), () => action({ action: "fire", key: m.key })), "danger"));
        }
      }
      list.appendChild(li);
    }
    $("hireBox").hidden = !data.perms.hire;
    const near = $("nearby");
    near.textContent = "";
    if (data.perms.hire) {
      const nearby = arr(data.nearby);
      if (nearby.length === 0) near.appendChild(el("li", t("nobody_near"), "muted"));
      for (const p of nearby) {
        const li = el("li");
        li.appendChild(el("span", p.name + " #" + p.id, "grow"));
        li.appendChild(el("span", p.distance + " m", "tag"));
        li.appendChild(button(t("hire"), () => action({ action: "hire", target: p.id }), "primary"));
        near.appendChild(li);
      }
    }
  }

  function renderMenu() {
    const list = $("menu");
    list.textContent = "";
    const items = arr(data.menu);
    const canEdit = data.perms.menu;
    const lim = data.menuLimits || {};
    if (items.length === 0) list.appendChild(el("li", t("menu_empty"), "muted"));
    for (const item of items) {
      const li = el("li");
      if (canEdit) {
        const name = el("input", null, "name");
        name.type = "text"; name.value = item.label; name.maxLength = lim.labelMax || 32;
        const price = el("input");
        price.type = "number"; price.min = "1"; price.step = "1"; price.value = item.price;
        li.appendChild(name);
        li.appendChild(price);
        li.appendChild(button(t("save"), () => action({ action: "menuEdit", id: item.id, label: name.value, price: Number(price.value) })));
        li.appendChild(button(t("delete"), () => action({ action: "menuDel", id: item.id }), "danger"));
      } else {
        li.appendChild(el("span", item.label, "grow"));
        li.appendChild(el("span", item.priceText));
      }
      list.appendChild(li);
    }
    $("menuAdd").hidden = !canEdit;
    $("menuReadonly").hidden = canEdit;
    $("newLabel").maxLength = lim.labelMax || 32;
  }

  function showToast(text, ok) {
    const box = $("toast");
    if (!text) { box.hidden = true; return; }
    box.textContent = text;
    box.className = ok === false ? "bad" : "";
    box.hidden = false;
  }

  function ask(text, fn) {
    $("confirmText").textContent = text;
    confirmFn = fn;
    $("confirm").hidden = false;
  }

  function render(payload) {
    data = payload;
    ui = payload.ui || ui;
    $("panel").hidden = false;
    // هر بخش جدا: خطای یک بخش بقیه‌ی پنل را خالی نمی‌گذارد
    const parts = [applyUi, () => {
      $("kind").textContent = payload.org.kindLabel + " · " + t("title_base");
      $("title").textContent = payload.org.label;
    }, renderTabs, renderSummary, renderMembers, renderMenu, () => showToast(payload.toast, payload.toastOk)];
    for (const part of parts) {
      try { part(); } catch (err) { emit("panel:error", { message: String(err && err.stack || err) }); }
    }
  }

  function close() {
    $("panel").hidden = true;
    $("confirm").hidden = true;
    data = null;
  }

  $("close").addEventListener("click", () => { close(); emit("panel:close"); });
  $("dutyBtn").addEventListener("click", () => action({ action: "duty" }));
  $("depositBtn").addEventListener("click", () => action({ action: "deposit", amount: Number($("amount").value), wallet: $("wallet").value }));
  $("withdrawBtn").addEventListener("click", () => action({ action: "withdraw", amount: Number($("amount").value), wallet: $("wallet").value }));
  $("stashBtn").addEventListener("click", () => action({ action: "stash" }));
  $("addBtn").addEventListener("click", () => {
    action({ action: "menuAdd", label: $("newLabel").value, price: Number($("newPrice").value) });
    $("newLabel").value = ""; $("newPrice").value = "";
  });
  $("confirmYes").addEventListener("click", () => { $("confirm").hidden = true; if (confirmFn) confirmFn(); confirmFn = null; });
  $("confirmNo").addEventListener("click", () => { $("confirm").hidden = true; confirmFn = null; });
  document.addEventListener("keydown", (e) => { if (e.key === "Escape" && data) { close(); emit("panel:close"); } });

  window.ncOrgsRender = render;   // برای پیش‌نمایش در مرورگر
  if (!bridge) return;
  bridge.on("panel:data", render);
  bridge.on("panel:close", close);
  emit("panel:ready");
  if (typeof bridge.ready === "function") bridge.ready();
})();
