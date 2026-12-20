/* Lightweight client-side filtering & theme sync for silidev.github.io/blog/ */

(function () {
  function initTheme() {
    const saved = localStorage.getItem("silidev-theme");
    if (saved === "light" || saved === "dark") {
      document.documentElement.setAttribute("data-theme", saved);
    }
    const btn = document.getElementById("theme-toggle");
    if (!btn) return;
    btn.addEventListener("click", () => {
      const current = document.documentElement.getAttribute("data-theme");
      const prefersLight = window.matchMedia("(prefers-color-scheme: light)").matches;
      const next = current ? (current === "dark" ? "light" : "dark") : (prefersLight ? "dark" : "light");
      document.documentElement.setAttribute("data-theme", next);
      localStorage.setItem("silidev-theme", next);
    });
  }

  function initFilters() {
    const listEl = document.getElementById("post-list");
    if (!listEl) return;

    const cards = Array.from(listEl.querySelectorAll(".post-card"));
    const tabEls = Array.from(document.querySelectorAll(".tab[data-view]"));
    const pillEls = Array.from(document.querySelectorAll(".pill[data-tag]"));
    const searchEl = document.getElementById("blog-search");
    const countEl = document.getElementById("post-count");

    const params = new URLSearchParams(window.location.search);
    let view = ["major", "update", "all"].includes(params.get("view")) ? params.get("view") : "major";
    let tag = params.get("tag") || "all";
    let query = params.get("q") || "";
    if (searchEl && query) searchEl.value = query;

    function syncUrl() {
      const next = new URLSearchParams();
      if (view !== "major") next.set("view", view);
      if (tag !== "all") next.set("tag", tag);
      if (query.trim()) next.set("q", query.trim());
      const qs = next.toString();
      const target = qs ? `${window.location.pathname}?${qs}` : window.location.pathname;
      window.history.replaceState(null, "", target);
    }

    function apply() {
      const q = query.trim().toLowerCase();
      let visible = 0;
      cards.forEach((card) => {
        const typeMatch = view === "all" || card.dataset.type === view;
        const tags = (card.dataset.tags || "").split(/\s+/).filter(Boolean);
        const tagMatch = tag === "all" || tags.includes(tag);
        const text = card.textContent.toLowerCase();
        const searchMatch = !q || text.includes(q);
        const show = typeMatch && tagMatch && searchMatch;
        card.hidden = !show;
        if (show) visible += 1;
      });

      tabEls.forEach((t) => {
        const active = t.dataset.view === view;
        t.classList.toggle("active", active);
        t.setAttribute("aria-selected", String(active));
      });
      pillEls.forEach((p) => p.classList.toggle("active", p.dataset.tag === tag));

      if (countEl) {
        const label = view === "major" ? "highlight" : view === "update" ? "update" : "post";
        countEl.textContent = `Showing ${visible} ${label}${visible === 1 ? "" : "s"}`;
      }
      syncUrl();
    }

    tabEls.forEach((tab) => {
      tab.addEventListener("click", () => {
        view = tab.dataset.view;
        apply();
      });
    });
    pillEls.forEach((pill) => {
      pill.addEventListener("click", () => {
        tag = pill.dataset.tag;
        apply();
      });
    });
    if (searchEl) {
      searchEl.addEventListener("input", () => {
        query = searchEl.value;
        apply();
      });
    }

    apply();
  }

  initTheme();
  initFilters();
})();
