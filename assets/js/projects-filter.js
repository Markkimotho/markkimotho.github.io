(() => {
  const filters = [...document.querySelectorAll("[data-project-filter]")];
  const groups = [...document.querySelectorAll("[data-project-category]")];
  if (!filters.length || !groups.length) return;

  const categories = new Set(groups.map((group) => group.dataset.projectCategory));
  const selectedCategory = () => {
    const hash = window.location.hash.slice(1);
    return categories.has(hash) ? hash : "all";
  };

  function applyFilter() {
    const selected = selectedCategory();
    for (const group of groups) {
      group.hidden = selected !== "all" && group.dataset.projectCategory !== selected;
    }
    for (const filter of filters) {
      const active = filter.dataset.projectFilter === selected;
      filter.classList.toggle("is-active", active);
      if (active) filter.setAttribute("aria-current", "true");
      else filter.removeAttribute("aria-current");
    }
  }

  for (const filter of filters) {
    filter.addEventListener("click", (event) => {
      if (event.ctrlKey || event.metaKey || event.altKey || event.shiftKey) return;
      event.preventDefault();
      if (selectedCategory() === filter.dataset.projectFilter) return;
      window.history.pushState(null, "", filter.href);
      applyFilter();
    });
  }

  window.addEventListener("popstate", applyFilter);
  window.addEventListener("hashchange", applyFilter);
  applyFilter();
})();
