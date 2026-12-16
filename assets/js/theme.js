// The inline head script has already applied the saved palette before first paint.
const determineComputedTheme = () => document.documentElement.dataset.theme || "light";

const isThemeSetting = (setting) => ["light", "dark", "system"].includes(setting);

function setThemeSetting(setting) {
  if (!isThemeSetting(setting)) return;
  // Only save an explicit choice. The cookie works even when local storage is read-only.
  try {
    const secure = location.protocol === "https:" ? "; Secure" : "";
    document.cookie = `mt_theme=${setting}; Path=/; Max-Age=31536000; SameSite=Lax${secure}`;
  } catch {
    // Local storage is also used by existing visitors and for cross-tab updates.
  }
  try {
    localStorage.setItem("theme", setting);
  } catch {
    // Keep the control usable even when the browser blocks storage.
  }
  applyTheme(setting);
}

function updateToggle(theme) {
  const button = document.getElementById("light-toggle");
  if (!button) return;
  button.setAttribute("aria-checked", String(theme === "dark"));
  button.title = theme === "dark" ? "Switch to light mode" : "Switch to dark mode";
}

let restoreTransitions;
function applyTheme(setting) {
  const previous = determineComputedTheme();
  renderTheme(setting);
  const theme = determineComputedTheme();
  if (previous === theme) return;

  // Skip inherited fades for one paint, even when the switch is tapped repeatedly.
  const root = document.documentElement;
  root.classList.add("changing-theme");
  cancelAnimationFrame(restoreTransitions);
  restoreTransitions = requestAnimationFrame(() => {
    restoreTransitions = requestAnimationFrame(() => root.classList.remove("changing-theme"));
  });
  updateToggle(theme);
  setHighlight(theme);
  setGiscusTheme(theme);
  setSearchTheme(theme);

  // if mermaid is not defined, do nothing
  if (typeof mermaid !== "undefined") {
    setMermaidTheme(theme);
  }

  // if diff2html is not defined, do nothing
  if (typeof Diff2HtmlUI !== "undefined") {
    setDiff2htmlTheme(theme);
  }

  // if echarts is not defined, do nothing
  if (typeof echarts !== "undefined") {
    setEchartsTheme(theme);
  }

  // if vegaEmbed is not defined, do nothing
  if (typeof vegaEmbed !== "undefined") {
    setVegaLiteTheme(theme);
  }

  // Add class to tables.
  let tables = document.querySelectorAll("table:not(.table-cv)");
  for (let i = 0; i < tables.length; i++) {
    if (theme == "dark") {
      tables[i].classList.add("table-dark");
    } else {
      tables[i].classList.remove("table-dark");
    }
  }

  // Set jupyter notebooks themes.
  let jupyterNotebooks = document.getElementsByClassName("jupyter-notebook-iframe-container");
  for (let i = 0; i < jupyterNotebooks.length; i++) {
    let bodyElement = jupyterNotebooks[i].getElementsByTagName("iframe")[0].contentWindow.document.body;
    if (theme == "dark") {
      bodyElement.setAttribute("data-jp-theme-light", "false");
      bodyElement.setAttribute("data-jp-theme-name", "JupyterLab Dark");
    } else {
      bodyElement.setAttribute("data-jp-theme-light", "true");
      bodyElement.setAttribute("data-jp-theme-name", "JupyterLab Light");
    }
  }

  // Updates the background of medium-zoom overlay.
  if (typeof medium_zoom !== "undefined") {
    medium_zoom.update({
      background: getComputedStyle(document.documentElement).getPropertyValue("--global-bg-color") + "ee", // + 'ee' for trasparency.
    });
  }
}

let setHighlight = (theme) => {
  if (theme == "dark") {
    document.getElementById("highlight_theme_light").media = "none";
    document.getElementById("highlight_theme_dark").media = "";
  } else {
    document.getElementById("highlight_theme_dark").media = "none";
    document.getElementById("highlight_theme_light").media = "";
  }
};

let setGiscusTheme = (theme) => {
  function sendMessage(message) {
    const iframe = document.querySelector("iframe.giscus-frame");
    if (!iframe) return;
    iframe.contentWindow.postMessage({ giscus: message }, "https://giscus.app");
  }

  sendMessage({
    setConfig: {
      theme: theme,
    },
  });
};

let addMermaidZoom = (records, observer) => {
  var svgs = d3.selectAll(".mermaid svg");
  svgs.each(function () {
    var svg = d3.select(this);
    svg.html("<g>" + svg.html() + "</g>");
    var inner = svg.select("g");
    var zoom = d3.zoom().on("zoom", function (event) {
      inner.attr("transform", event.transform);
    });
    svg.call(zoom);
  });
  observer.disconnect();
};

let setMermaidTheme = (theme) => {
  if (theme == "light") {
    // light theme name in mermaid is 'default'
    // https://mermaid.js.org/config/theming.html#available-themes
    theme = "default";
  }

  /* Re-render the SVG, based on https://github.com/cotes2020/jekyll-theme-chirpy/blob/master/_includes/mermaid.html */
  document.querySelectorAll(".mermaid").forEach((elem) => {
    // Get the code block content from previous element, since it is the mermaid code itself as defined in Markdown, but it is hidden
    let svgCode = elem.previousSibling.childNodes[0].innerHTML;
    elem.removeAttribute("data-processed");
    elem.innerHTML = svgCode;
  });

  mermaid.initialize({ theme: theme });
  window.mermaid.init(undefined, document.querySelectorAll(".mermaid"));

  const observable = document.querySelector(".mermaid svg");
  if (observable !== null) {
    var observer = new MutationObserver(addMermaidZoom);
    const observerOptions = { childList: true };
    observer.observe(observable, observerOptions);
  }
};

let setDiff2htmlTheme = (theme) => {
  document.querySelectorAll(".diff2html").forEach((elem) => {
    // Get the code block content from previous element, since it is the diff code itself as defined in Markdown, but it is hidden
    let textData = elem.previousSibling.childNodes[0].innerHTML;
    elem.innerHTML = "";
    const configuration = { colorScheme: theme, drawFileList: true, highlight: true, matching: "lines" };
    const diff2htmlUi = new Diff2HtmlUI(elem, textData, configuration);
    diff2htmlUi.draw();
  });
};

let setEchartsTheme = (theme) => {
  document.querySelectorAll(".echarts").forEach((elem) => {
    // Get the code block content from previous element, since it is the echarts code itself as defined in Markdown, but it is hidden
    let jsonData = elem.previousSibling.childNodes[0].innerHTML;
    echarts.dispose(elem);

    if (theme === "dark") {
      var chart = echarts.init(elem, "dark-fresh-cut");
    } else {
      var chart = echarts.init(elem);
    }

    chart.setOption(JSON.parse(jsonData));
  });
};

let setVegaLiteTheme = (theme) => {
  document.querySelectorAll(".vega-lite").forEach((elem) => {
    // Get the code block content from previous element, since it is the vega lite code itself as defined in Markdown, but it is hidden
    let jsonData = elem.previousSibling.childNodes[0].innerHTML;
    elem.innerHTML = "";
    if (theme === "dark") {
      vegaEmbed(elem, JSON.parse(jsonData), { theme: "dark" });
    } else {
      vegaEmbed(elem, JSON.parse(jsonData));
    }
  });
};

let setSearchTheme = (theme) => {
  const ninjaKeys = document.querySelector("ninja-keys");
  if (!ninjaKeys) return;

  if (theme === "dark") {
    ninjaKeys.classList.add("dark");
  } else {
    ninjaKeys.classList.remove("dark");
  }
};

function initTheme() {
  setHighlight(determineComputedTheme());
  document.addEventListener("DOMContentLoaded", () => updateToggle(determineComputedTheme()));
  document.addEventListener("click", (event) => {
    if (event.target.closest("#light-toggle")) {
      setThemeSetting(determineComputedTheme() === "dark" ? "light" : "dark");
    }
  });

  function syncTheme() {
    const setting = readThemeSetting();
    if (setting !== document.documentElement.dataset.themeSetting || setting === "system") applyTheme(setting);
  }

  systemTheme.addEventListener("change", syncTheme);
  window.addEventListener("storage", (event) => {
    // A storage event can reach another tab before its cookie has updated.
    if (event.key === "theme" && isThemeSetting(event.newValue)) {
      applyTheme(event.newValue);
    } else if (event.key === null || event.key === "theme") {
      syncTheme();
    }
  });
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) syncTheme();
  });
  window.addEventListener("pageshow", (event) => {
    if (event.persisted) syncTheme();
  });
}
