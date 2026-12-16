// Keep the portfolio menu independent of Bootstrap and external scripts.
(() => {
  const nav = document.getElementById("navbar");
  const toggle = nav.querySelector(".navbar-toggler");
  const close = () => toggle.setAttribute("aria-expanded", "false");

  toggle.addEventListener("click", () => {
    toggle.setAttribute("aria-expanded", String(toggle.getAttribute("aria-expanded") !== "true"));
  });
  nav.querySelector("#navbarNav").addEventListener("click", (event) => {
    if (event.target.closest("a, #search-toggle")) close();
  });
  document.addEventListener("click", (event) => {
    if (!nav.contains(event.target)) close();
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && toggle.getAttribute("aria-expanded") === "true") {
      close();
      toggle.focus();
    }
  });
  window.matchMedia("(min-width: 768px)").addEventListener("change", close);
  // The first pageshow may arrive after someone has already opened the menu.
  window.addEventListener("pageshow", (event) => {
    if (event.persisted) close();
  });
})();
