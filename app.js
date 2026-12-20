const CATEGORY_LABELS = {
  antigravity: "Antigravity",
  windows: "Windows",
  dev: "Dev & Git",
  obsidian: "Obsidian",
  web: "Web Apps"
};

const USAGE_LABELS = {
  daily: "Daily driver",
  regular: "Regularly used",
  occasional: "Occasional",
  new: "New / early"
};

const USAGE_TITLES = {
  daily: "Actively used daily by the author — well tested in real workflows",
  regular: "Used regularly by the author",
  occasional: "Used occasionally or on demand",
  new: "Recently published — early testing stage"
};

let allTools = [];
let activeCategory = "all";
let searchQuery = "";
let dailyOnly = false;

const gridEl = document.getElementById("tools-grid");
const countEl = document.getElementById("result-count");
const searchEl = document.getElementById("search-input");
const tabEls = Array.from(document.querySelectorAll(".tab[data-category]"));
const dailyToggleEl = document.getElementById("daily-only-toggle");
const themeToggleEl = document.getElementById("theme-toggle");

function formatSince(isoDate) {
  if (!isoDate) return "";
  const parts = isoDate.split("-");
  if (parts.length < 2) return isoDate;
  const date = new Date(Date.UTC(Number(parts[0]), Number(parts[1]) - 1, 1));
  if (Number.isNaN(date.getTime())) return isoDate;
  return `Since ${date.toLocaleDateString("en-US", { month: "short", year: "numeric", timeZone: "UTC" })}`;
}

function initTheme() {
  const saved = localStorage.getItem("silidev-theme");
  if (saved === "light" || saved === "dark") {
    document.documentElement.setAttribute("data-theme", saved);
  }
  themeToggleEl.addEventListener("click", () => {
    const current = document.documentElement.getAttribute("data-theme");
    const prefersLight = window.matchMedia("(prefers-color-scheme: light)").matches;
    const next = current ? (current === "dark" ? "light" : "dark") : (prefersLight ? "dark" : "light");
    document.documentElement.setAttribute("data-theme", next);
    localStorage.setItem("silidev-theme", next);
  });
}

function setCategory(category, updateHash = true) {
  activeCategory = CATEGORY_LABELS[category] ? category : "all";
  tabEls.forEach((tab) => {
    const isMatch = tab.dataset.category === activeCategory;
    tab.classList.toggle("active", isMatch);
    tab.setAttribute("aria-selected", String(isMatch));
  });
  if (updateHash) {
    history.replaceState(null, "", activeCategory === "all" ? "#" : `#${activeCategory}`);
  }
  render();
}

function createCardMeta(tool) {
  const meta = document.createElement("div");
  meta.className = "card-meta";

  if (tool.usage && USAGE_LABELS[tool.usage]) {
    const usageBadge = document.createElement("span");
    usageBadge.className = `usage-badge usage-${tool.usage}`;
    usageBadge.textContent = USAGE_LABELS[tool.usage];
    usageBadge.title = USAGE_TITLES[tool.usage] || "";
    meta.appendChild(usageBadge);
  }

  if (tool.since) {
    const sinceEl = document.createElement("span");
    sinceEl.className = "meta-since";
    sinceEl.textContent = formatSince(tool.since);
    sinceEl.title = `First published ${tool.since}`;
    meta.appendChild(sinceEl);
  }

  if (typeof tool.activeDays === "number" && tool.activeDays >= 1) {
    const daysEl = document.createElement("span");
    daysEl.className = "meta-days";
    daysEl.textContent = `· ${tool.activeDays}d logged`;
    daysEl.title = `Active on ${tool.activeDays} logged day(s) on the author's PC`;
    meta.appendChild(daysEl);
  }

  return meta;
}

function createCard(tool) {
  const card = document.createElement("article");
  card.className = "card";

  const top = document.createElement("div");
  top.className = "card-top";
  const title = document.createElement("h2");
  title.className = "card-title";
  title.textContent = tool.name;
  const badge = document.createElement("span");
  badge.className = `badge badge-${tool.category}`;
  badge.textContent = CATEGORY_LABELS[tool.category] || tool.category;
  top.append(title, badge);

  const desc = document.createElement("p");
  desc.className = "card-desc";
  desc.textContent = tool.description;

  const tags = document.createElement("div");
  tags.className = "tags";
  (tool.tags || []).forEach((tagText) => {
    const tag = document.createElement("span");
    tag.className = "tag";
    tag.textContent = tagText;
    tags.appendChild(tag);
  });

  const actions = document.createElement("div");
  actions.className = "card-actions";
  const repoLink = document.createElement("a");
  repoLink.className = "btn btn-primary";
  repoLink.href = tool.repo;
  repoLink.target = "_blank";
  repoLink.rel = "noopener";
  repoLink.textContent = "GitHub";
  actions.appendChild(repoLink);

  if (tool.demo) {
    const demoLink = document.createElement("a");
    demoLink.className = "btn";
    demoLink.href = tool.demo;
    demoLink.target = "_blank";
    demoLink.rel = "noopener";
    demoLink.textContent = "Live Demo";
    actions.appendChild(demoLink);
  }

  const body = document.createElement("div");
  body.append(top, desc);
  if (tool.screenshot) {
    const shotBtn = document.createElement("button");
    shotBtn.type = "button";
    shotBtn.className = "card-shot";
    shotBtn.title = "Click to enlarge screenshot";
    const altText = tool.screenshotAlt || `${tool.name} screenshot`;
    shotBtn.dataset.shot = tool.screenshot;
    shotBtn.dataset.alt = altText;
    const img = document.createElement("img");
    img.src = tool.screenshot;
    img.alt = altText;
    img.loading = "lazy";
    shotBtn.appendChild(img);
    body.appendChild(shotBtn);
  }
  const foot = document.createElement("div");
  const meta = createCardMeta(tool);
  if (meta.childElementCount > 0) {
    foot.append(meta, tags, actions);
  } else {
    foot.append(tags, actions);
  }

  card.append(body, foot);
  return card;
}

function render() {
  const q = searchQuery.trim().toLowerCase();
  const filtered = allTools.filter((tool) => {
    if (activeCategory !== "all" && tool.category !== activeCategory) return false;
    if (dailyOnly && tool.usage !== "daily") return false;
    if (!q) return true;
    const usageLabel = USAGE_LABELS[tool.usage] || "";
    const haystack = [tool.name, tool.description, tool.category, usageLabel, ...(tool.tags || [])].join(" ").toLowerCase();
    return haystack.includes(q);
  });

  gridEl.innerHTML = "";
  countEl.textContent = `Showing ${filtered.length} of ${allTools.length} tools`;

  if (filtered.length === 0) {
    const empty = document.createElement("p");
    empty.className = "empty";
    empty.textContent = "No matching tools found. Try clearing your filter or search query.";
    gridEl.appendChild(empty);
    return;
  }

  filtered.forEach((tool) => gridEl.appendChild(createCard(tool)));
}

function initLightbox() {
  const lightboxEl = document.getElementById("screenshot-lightbox");
  const lightboxImg = document.getElementById("lightbox-img");
  const lightboxCaption = document.getElementById("lightbox-caption");
  const lightboxClose = document.getElementById("lightbox-close");
  if (!lightboxEl || !lightboxImg || !lightboxCaption || !lightboxClose) return;

  gridEl.addEventListener("click", (e) => {
    const btn = e.target.closest(".card-shot");
    if (!btn) return;
    lightboxImg.src = btn.dataset.shot || "";
    lightboxImg.alt = btn.dataset.alt || "";
    lightboxCaption.textContent = btn.dataset.alt || "";
    lightboxEl.showModal();
  });

  lightboxClose.addEventListener("click", () => lightboxEl.close());
  lightboxEl.addEventListener("click", (e) => {
    if (e.target === lightboxEl) lightboxEl.close();
  });
}

async function init() {
  initTheme();
  initLightbox();
  tabEls.forEach((tab) => tab.addEventListener("click", () => setCategory(tab.dataset.category)));
  if (dailyToggleEl) {
    dailyToggleEl.addEventListener("click", () => {
      dailyOnly = !dailyOnly;
      dailyToggleEl.classList.toggle("active", dailyOnly);
      dailyToggleEl.setAttribute("aria-pressed", String(dailyOnly));
      render();
    });
  }
  searchEl.addEventListener("input", (e) => {
    searchQuery = e.target.value;
    render();
  });

  const hashCat = window.location.hash.replace(/^#/, "");
  if (CATEGORY_LABELS[hashCat]) {
    setCategory(hashCat, false);
  }

  try {
    const res = await fetch("tools.json");
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    allTools = await res.json();
    render();
  } catch (err) {
    gridEl.innerHTML = "";
    const msg = document.createElement("p");
    msg.className = "empty";
    msg.textContent = `Failed to load tools catalog (${err.message}).`;
    gridEl.appendChild(msg);
  }
}

init();
