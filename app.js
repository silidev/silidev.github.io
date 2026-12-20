const CATEGORY_LABELS = {
  antigravity: "Antigravity",
  windows: "Windows",
  dev: "Dev & Git",
  obsidian: "Obsidian",
  web: "Web Apps"
};

let allTools = [];
let activeCategory = "all";
let searchQuery = "";

const gridEl = document.getElementById("tools-grid");
const countEl = document.getElementById("result-count");
const searchEl = document.getElementById("search-input");
const tabEls = Array.from(document.querySelectorAll(".tab"));
const themeToggleEl = document.getElementById("theme-toggle");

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
  const foot = document.createElement("div");
  foot.append(tags, actions);

  card.append(body, foot);
  return card;
}

function render() {
  const q = searchQuery.trim().toLowerCase();
  const filtered = allTools.filter((tool) => {
    if (activeCategory !== "all" && tool.category !== activeCategory) return false;
    if (!q) return true;
    const haystack = [tool.name, tool.description, tool.category, ...(tool.tags || [])].join(" ").toLowerCase();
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

async function init() {
  initTheme();
  tabEls.forEach((tab) => tab.addEventListener("click", () => setCategory(tab.dataset.category)));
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
