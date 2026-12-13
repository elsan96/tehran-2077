// nc_register: منطق فرم. فقط نمایش و پیام زودهنگام؛ سرور rp_identity همه‌چیز را دوباره چک می‌کند.
(function () {
  "use strict";
  const $ = (id) => document.getElementById(id);
  const bridge = window.Open77;
  const emit = (name, value) => { if (bridge) bridge.emit(name, value || {}); };
  // جدول Lua ممکن است به‌صورت شیء برسد، نه آرایه
  const arr = (v) => Array.isArray(v) ? v : (v && typeof v === "object" ? Object.values(v) : []);

  let ui = {}, cfg = null, sex = "", origin = "", sendTimer = null;
  const SEND_TIMEOUT_MS = 10000; // اگر سرور جواب نداد دکمه دوباره فعال شود

  const t = (key, ...args) => {
    let text = typeof ui[key] === "string" ? ui[key] : key;
    for (const a of args) text = text.replace(/%[sd]/, String(a));
    return text;
  };

  function guard(fn) {
    return function () {
      try { return fn.apply(this, arguments); }
      catch (err) { emit("rg:error", { message: String(err && err.stack || err) }); }
    };
  }

  function el(tag, text, cls) {
    const n = document.createElement(tag);
    if (text !== undefined && text !== null) n.textContent = String(text);
    if (cls) n.className = cls;
    return n;
  }

  function option(value, text) {
    const o = el("option", text);
    o.value = value;
    return o;
  }

  function setError(field, text) {
    const box = $("f_" + field);
    if (!box) return;
    box.classList.toggle("bad", !!text);
    box.querySelector(".err").textContent = text || "";
  }

  // حرف (هر زبانی)، فاصله، خط تیره و نیم‌فاصله؛ همان قانون سرور
  function nameOk(raw, min, max) {
    const s = raw.trim().replace(/\s+/g, " ");
    if (!/^[\p{L}\p{M}‌ \-]+$/u.test(s)) return false;
    if (/^-|-$/.test(s)) return false;
    const n = Array.from(s).length;
    return n >= min && n <= max;
  }

  const pad = (n) => String(n).padStart(2, "0");
  const daysIn = (y, m) => new Date(y, m, 0).getDate();

  function ageOf(y, m, d) {
    const now = new Date();
    let age = now.getFullYear() - y;
    const nm = now.getMonth() + 1, nd = now.getDate();
    if (nm < m || (nm === m && nd < d)) age -= 1;
    return age;
  }

  function fillDate() {
    const now = new Date().getFullYear();
    const day = $("day"), month = $("month"), year = $("year");
    day.replaceChildren(option("", t("day")));
    for (let d = 1; d <= 31; d++) day.appendChild(option(d, d));
    month.replaceChildren(option("", t("month")));
    arr(ui.months).forEach((name, i) => month.appendChild(option(i + 1, name)));
    year.replaceChildren(option("", t("year")));
    for (let y = now - cfg.age.min; y >= now - cfg.age.max; y--) year.appendChild(option(y, y));
  }

  function birthValue() {
    const d = +$("day").value, m = +$("month").value, y = +$("year").value;
    if (!d || !m || !y || d > daysIn(y, m)) return null;
    return { text: `${y}-${pad(m)}-${pad(d)}`, age: ageOf(y, m, d) };
  }

  function onDate() {
    const b = birthValue();
    $("ageNow").textContent = b ? t("age_now", b.age) : "";
  }

  function renderSex(auto) {
    sex = auto || "";
    const pick = $("sexPick");
    pick.replaceChildren();
    if (auto) {
      $("sexAuto").textContent = t("sex_from_body", t("sex_" + auto));
      $("sexAuto").hidden = false;
      pick.hidden = true;
      return;
    }
    $("sexAuto").hidden = true;
    pick.hidden = false;
    for (const code of arr(cfg.sexChoices)) {
      const b = el("button", t("sex_" + code));
      b.type = "button";
      b.addEventListener("click", guard(() => {
        sex = code;
        for (const c of pick.children) c.classList.toggle("on", c === b);
        setError("sex", "");
      }));
      pick.appendChild(b);
    }
  }

  function renderPaths() {
    const box = $("paths");
    box.replaceChildren();
    origin = "";
    for (const id of arr(cfg.lifePaths)) {
      const b = el("button", null, "path");
      b.type = "button";
      b.appendChild(el("b", t("lp_" + id)));
      b.appendChild(el("span", t("lp_" + id + "_desc")));
      b.addEventListener("click", guard(() => {
        origin = id;
        for (const c of box.children) c.classList.toggle("on", c === b);
        setError("origin", "");
      }));
      box.appendChild(b);
    }
  }

  function setSending(on) {
    $("submit").disabled = on;
    $("submit").textContent = on ? t("sending") : t("submit");
    clearTimeout(sendTimer);
    if (on) sendTimer = setTimeout(() => setSending(false), SEND_TIMEOUT_MS);
  }

  function validate() {
    const n = cfg.name, a = cfg.age;
    let ok = true;
    const first = $("firstName").value, last = $("lastName").value;
    const firstOk = nameOk(first, n.min, n.max);
    setError("firstName", firstOk ? "" : t("err_first_name", n.min, n.max));
    const lastOk = last.trim() === "" || nameOk(last, n.min, n.max);
    setError("lastName", lastOk ? "" : t("err_last_name", n.min, n.max));
    const b = birthValue();
    const birthOk = !!b && b.age >= a.min && b.age <= a.max;
    setError("birth", birthOk ? "" : t("err_birth", a.min, a.max));
    setError("sex", sex ? "" : t("err_sex"));
    setError("origin", origin ? "" : t("err_origin"));
    ok = firstOk && lastOk && birthOk && !!sex && !!origin;
    return ok ? {
      firstName: first.trim().replace(/\s+/g, " "),
      lastName: last.trim().replace(/\s+/g, " "),
      birth: b.text, sex, origin,
    } : null;
  }

  const open = guard((data) => {
    ui = (data && data.ui) || {};
    cfg = data;
    document.documentElement.dir = ui.dir || "rtl";
    for (const n of document.querySelectorAll("[data-ui]")) n.textContent = t(n.dataset.ui);
    $("firstName").value = "";
    $("lastName").value = "";
    $("banner").hidden = true;
    ["firstName", "lastName", "birth", "sex", "origin"].forEach((f) => setError(f, ""));
    fillDate();
    onDate();
    renderSex(data.sex || "");
    renderPaths();
    setSending(false);
    document.body.classList.add("open");
    $("card").hidden = false;
    $("firstName").focus();
  });

  const close = guard(() => {
    clearTimeout(sendTimer);
    $("card").hidden = true;
    document.body.classList.remove("open");
  });

  const refused = guard((data) => {
    setSending(false);
    const fields = arr(data && data.fields);
    $("banner").textContent = t("refused");
    $("banner").hidden = false;
    const msg = {
      firstName: t("err_first_name", cfg.name.min, cfg.name.max),
      lastName: t("err_last_name", cfg.name.min, cfg.name.max),
      birth: t("err_birth", cfg.age.min, cfg.age.max),
      sex: t("err_sex"),
      origin: t("err_origin"),
    };
    for (const f of fields) {
      if (f === "sex") renderSex(""); // نوع بدن خوانده نشد یا رد شد: انتخاب دستی
      setError(f, msg[f] || "");
    }
  });

  $("form").addEventListener("submit", guard((e) => {
    e.preventDefault();
    if ($("submit").disabled) return;
    const value = validate();
    if (!value) return;
    setSending(true);
    emit("rg:submit", value);
  }));
  $("later").addEventListener("click", guard(() => { close(); emit("rg:later"); }));
  document.addEventListener("keydown", guard((e) => {
    if (e.key === "Escape" && !$("card").hidden) { close(); emit("rg:later"); }
  }));
  ["day", "month", "year"].forEach((id) => $(id).addEventListener("change", guard(onDate)));

  if (!bridge) return;
  bridge.on("rg:open", open);
  bridge.on("rg:close", close);
  bridge.on("rg:refused", refused);
  emit("rg:ready");
})();
