// nc_chat: منطق صفحه. پیام‌ها فقط با textContent نوشته می‌شوند (بدون HTML)، هر پیام dir="auto" دارد.
(function () {
  "use strict";
  const $ = (id) => document.getElementById(id);
  const chat = $("chat"), list = $("messages"), input = $("input"), sgBox = $("suggestions");
  const bridge = window.Open77;
  const emit = (name, value) => { if (bridge) bridge.emit(name, value || {}); };

  let cfg = { feedSeconds: 12, feedMax: 6, maxInput: 256, ui: {} };
  let isOpen = false, ignoreUntil = 0;
  let suggestions = [], visible = [], selected = 0;
  const sentHistory = []; let historyIndex = -1;

  // --------------------------------------------------------------- پیام‌ها
  const PERSIAN = /[؀-ۿݐ-ݿﭐ-﷿ﹰ-﻿]/;
  const rgb = (c) => Array.isArray(c) && c.length >= 3 ? `rgb(${c[0] | 0}, ${c[1] | 0}, ${c[2] | 0})` : null;
  const str = (v) => (v === undefined || v === null) ? "" : String(v);

  // همان شکل‌هایی که open77_chat می‌پذیرد: رشته، author/text، args، template، segments
  function normalize(raw) {
    if (typeof raw === "string") raw = { text: raw };
    if (!raw || typeof raw !== "object") return null;
    const args = Array.isArray(raw.args) ? raw.args.map(str) : [];
    let author = str(raw.author || (args.length > 1 ? args[0] : ""));
    let text = raw.text !== undefined ? str(raw.text) : (raw.message !== undefined ? str(raw.message) : null);
    if (text === null) text = args.length > 1 ? args.slice(1).join(" ") : (args[0] || "");
    if (raw.template) text = str(raw.template).replace(/\{(\d+)\}/g, (_, i) => args[+i + 1] !== undefined ? args[+i + 1] : "");
    if (!text && Array.isArray(raw.segments)) text = raw.segments.map((s) => s && s.text ? str(s.text) : "").join("");
    if (!text && !author) return null;
    return { author, text, type: str(raw.type), color: rgb(raw.color) };
  }

  function hhmm(d) {
    return String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0");
  }

  function addMessage(raw) {
    const m = normalize(raw);
    if (!m) return;
    // هر پیامی که حرف فارسی دارد کامل راست‌به‌چپ است (حتی اگر با یک کلمه‌ی لاتین شروع شود)
    const rtl = PERSIAN.test(m.text);
    const row = document.createElement("div");
    row.className = "msg" + (m.type === "error" ? " error" : "");
    row.dir = rtl ? "rtl" : "ltr";
    row.dataset.at = String(Date.now());
    if (m.color) row.style.borderInlineStartColor = m.color;
    const time = document.createElement("span");
    time.className = "time"; time.textContent = hhmm(new Date());
    row.appendChild(time);
    if (m.author) {
      const a = document.createElement("span");
      a.className = "author"; a.dir = "auto"; a.textContent = m.author;
      if (m.color) a.style.color = m.color;
      row.appendChild(a);
    }
    const t = document.createElement("span");
    t.className = "text"; t.dir = rtl ? "rtl" : "ltr"; t.textContent = m.text;
    row.appendChild(t);
    const stick = list.scrollHeight - list.scrollTop - list.clientHeight < 40;
    list.appendChild(row);
    while (list.children.length > 200) list.removeChild(list.firstChild);
    $("count").textContent = String(list.children.length);
    if (stick || !isOpen) list.scrollTop = list.scrollHeight;
    updateFeed();
  }

  // وقتی چت بسته است فقط چند پیام تازه دیده می‌شوند و بعد محو می‌شوند
  function updateFeed() {
    const rows = list.children, now = Date.now(), life = cfg.feedSeconds * 1000;
    for (let i = 0; i < rows.length; i++) {
      const age = now - Number(rows[i].dataset.at || 0);
      const recent = i >= rows.length - cfg.feedMax && age < life;
      rows[i].classList.toggle("old", !recent);
      rows[i].classList.toggle("fading", !isOpen && recent && age > life - 600);
    }
  }
  setInterval(() => { if (!isOpen) updateFeed(); }, 300);

  // --------------------------------------------------------------- پیشنهاد دستورها
  // لیست دستورها: با باز شدن چت همه‌ی دستورهای مجاز؛ با تایپ فقط آن‌هایی که با همان حروف شروع می‌شوند
  // (با یا بدون /). وقتی بعد از نام دستور فاصله آمد، فقط همان دستور (راهنمای پارامترها) می‌ماند.
  let lastFilter = null;
  function filterSuggestions() {
    const raw = input.value.replace(/^\s+/, "");
    const slash = raw.startsWith("/");
    const body = slash ? raw.slice(1) : raw;
    const space = body.search(/\s/);
    const word = (space >= 0 ? body.slice(0, space) : body).toLowerCase();
    if (space >= 0) {
      return slash ? suggestions.filter((s) => s.command.slice(1).toLowerCase() === word) : [];
    }
    return suggestions.filter((s) => s.command.slice(1).toLowerCase().startsWith(word));
  }

  function renderSuggestions() {
    const filter = input.value;
    if (filter !== lastFilter) { selected = -1; lastFilter = filter; }
    visible = isOpen ? filterSuggestions() : [];
    sgBox.textContent = "";
    if (!visible.length) { sgBox.classList.remove("on"); return; }
    if (selected >= visible.length) selected = visible.length - 1;
    const head = document.createElement("div");
    head.className = "sg-head";
    head.textContent = ((cfg.ui && cfg.ui.commands) || "COMMANDS") + " (" + visible.length + ")";
    sgBox.appendChild(head);
    visible.forEach((s, i) => {
      const row = document.createElement("div");
      row.className = "sg" + (i === selected ? " sel" : "");
      const line = document.createElement("div"); line.className = "sg-line";
      const c = document.createElement("span"); c.className = "cmd"; c.textContent = s.command; line.appendChild(c);
      // پارامترها به ترتیب تایپ (چپ به راست)؛ هر پارامتر جدا تا متن فارسی ترتیب را به‌هم نزند
      if (s.params) {
        const p = document.createElement("span"); p.className = "params";
        (String(s.params).match(/<[^>]*>|\[[^\]]*\]|\S+/g) || []).forEach((tok) => {
          const t = document.createElement("span"); t.className = "param"; t.textContent = tok; p.appendChild(t);
        });
        line.appendChild(p);
      }
      row.appendChild(line);
      if (s.help) { const h = document.createElement("div"); h.className = "help"; h.dir = "auto"; h.textContent = s.help; row.appendChild(h); }
      row.addEventListener("mousedown", (e) => { e.preventDefault(); selected = i; complete(); });
      sgBox.appendChild(row);
    });
    sgBox.classList.add("on");
    const sel = sgBox.querySelector(".sg.sel");
    if (sel) sel.scrollIntoView({ block: "nearest" });
  }

  // دستور انتخاب‌شده (یا اولی) در کادر نوشته می‌شود
  function complete() {
    const s = visible[selected >= 0 ? selected : 0];
    if (!s) return;
    input.value = s.command + " ";
    onInput();
    input.focus();
    input.setSelectionRange(input.value.length, input.value.length);
  }

  // --------------------------------------------------------------- ورودی
  function onInput() {
    if (input.value.length > cfg.maxInput) input.value = input.value.slice(0, cfg.maxInput);
    $("length").textContent = input.value.length + "/" + cfg.maxInput;
    renderSuggestions();
  }

  input.addEventListener("input", () => {
    // حرف کلید باز کردن (T) که بلافاصله بعد از باز شدن تایپ می‌شود
    if (Date.now() < ignoreUntil && input.value.length === 1) input.value = "";
    onInput();
  });

  input.addEventListener("keydown", (e) => {
    if (e.key === "Enter") {
      e.preventDefault();
      // اگر با جهت‌نما دستوری انتخاب شده، Enter آن را در کادر می‌نویسد
      if (selected >= 0 && visible.length) { complete(); return; }
      const text = input.value.trim();
      if (text) { sentHistory.push(text); if (sentHistory.length > 50) sentHistory.shift(); }
      historyIndex = -1;
      input.value = ""; onInput();
      emit("chat:submit", { text });
    } else if (e.key === "Escape") {
      e.preventDefault(); emit("chat:close");
    } else if (e.key === "Tab") {
      e.preventDefault(); complete();
    } else if (e.key === "ArrowUp" || e.key === "ArrowDown") {
      e.preventDefault();
      const dir = e.key === "ArrowUp" ? -1 : 1;
      if (visible.length) {
        selected = selected < 0 ? (dir > 0 ? 0 : visible.length - 1) : (selected + dir + visible.length) % visible.length;
        lastFilter = input.value;
        renderSuggestions();
      } else if (sentHistory.length) {
        historyIndex = historyIndex < 0 ? sentHistory.length : historyIndex;
        historyIndex = Math.max(0, Math.min(sentHistory.length, historyIndex + dir));
        input.value = sentHistory[historyIndex] || "";
        onInput();
      }
    }
  });

  // Ctrl+C: متن انتخاب‌شده (در پیام‌ها یا در کادر نوشتن) به کلیپ‌بورد ویندوز از طریق Lua
  function selectionText() {
    if (document.activeElement === input && input.selectionStart !== input.selectionEnd) {
      return input.value.substring(input.selectionStart, input.selectionEnd);
    }
    const sel = window.getSelection();
    return sel ? sel.toString() : "";
  }

  document.addEventListener("keydown", (e) => {
    if (!isOpen) return;
    if ((e.ctrlKey || e.metaKey) && (e.key === "c" || e.key === "C" || e.code === "KeyC")) {
      const text = selectionText();
      if (text) emit("chat:copy", { text });
      return;
    }
    if (e.key === "Escape") { e.preventDefault(); emit("chat:close"); return; }
    // تایپ وقتی تمرکز روی پیام‌هاست: برگرد به کادر نوشتن
    if (document.activeElement !== input && !e.ctrlKey && !e.altKey && e.key.length === 1) input.focus();
  });

  function toast(text) {
    const t = $("toast");
    t.textContent = text; t.classList.add("on");
    clearTimeout(toast.timer);
    toast.timer = setTimeout(() => t.classList.remove("on"), 1200);
  }

  // --------------------------------------------------------------- باز و بسته
  function open(p) {
    isOpen = true;
    ignoreUntil = Date.now() + ((p && p.ignoreMs) || 0);
    chat.classList.remove("closed"); chat.classList.add("open");
    updateFeed();
    list.scrollTop = list.scrollHeight;
    input.value = ""; lastFilter = null; onInput();
    setTimeout(() => input.focus(), 0);
  }

  function close() {
    isOpen = false;
    input.blur();
    const sel = window.getSelection(); if (sel) sel.removeAllRanges();
    chat.classList.remove("open"); chat.classList.add("closed");
    sgBox.classList.remove("on");
    list.scrollTop = list.scrollHeight;
    updateFeed();
  }

  function applyConfig(p) {
    cfg = Object.assign(cfg, p || {});
    const ui = cfg.ui || {};
    $("title").textContent = ui.title || "";
    $("channel").textContent = ui.channel || "";
    input.placeholder = ui.placeholder || "";
    $("length").textContent = "0/" + cfg.maxInput;
    const hints = $("hints"); hints.textContent = "";
    [["Enter", ui.hint_send], ["Tab", ui.hint_complete], ["Ctrl+C", ui.hint_copy], ["Esc", ui.hint_close]].forEach(([k, label]) => {
      const span = document.createElement("span");
      const kbd = document.createElement("kbd"); kbd.textContent = k;
      span.appendChild(kbd); span.appendChild(document.createTextNode(label || ""));
      hints.appendChild(span);
    });
    chat.classList.toggle("disabled", cfg.enabled === false);
  }

  if (!bridge) return;
  bridge.on("chat:config", applyConfig);
  bridge.on("chat:message", addMessage);
  bridge.on("chat:clear", () => { list.textContent = ""; $("count").textContent = "0"; });
  bridge.on("chat:open", open);
  bridge.on("chat:close", close);
  bridge.on("chat:suggestions", (p) => { suggestions = (p && Array.isArray(p.list)) ? p.list : []; if (isOpen) renderSuggestions(); });
  bridge.on("chat:state", (p) => chat.classList.toggle("disabled", !(p && p.enabled !== false)));
  bridge.on("chat:copied", (p) => { if (p && p.ok) toast((cfg.ui && cfg.ui.copied) || "Copied"); });

  emit("chat:ready");
  if (typeof bridge.ready === "function") bridge.ready();
})();
