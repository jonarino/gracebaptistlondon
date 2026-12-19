(function () {
  const searchInputs = document.querySelectorAll("[data-luke-search]");
  const resultsRoot = document.querySelector("[data-luke-results]");
  const drawerToggle = document.querySelector("[data-luke-drawer]");
  const chapterNav = document.querySelector(".luke-chapter-nav");

  if (drawerToggle && chapterNav) {
    drawerToggle.addEventListener("click", function () {
      chapterNav.classList.toggle("is-open");
    });
  }

  function renderResults(items, query) {
    if (!resultsRoot) return;
    if (!query) {
      resultsRoot.hidden = true;
      resultsRoot.innerHTML = "";
      return;
    }
    resultsRoot.hidden = false;
    if (!items.length) {
      resultsRoot.innerHTML = "<p>No sermons matched that search.</p>";
      return;
    }
    function escapeHtml(value) {
      return String(value || "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;");
    }

    const list = items
      .slice(0, 40)
      .map(function (item) {
        return (
          '<li><a href="' +
          escapeHtml(item.url) +
          '"><span class="luke-list__date">' +
          escapeHtml(item.dateLabel) +
          '</span><span class="luke-list__title">' +
          escapeHtml(item.title) +
          '</span><span class="luke-meta">' +
          escapeHtml(item.passage || "Luke") +
          "</span></a></li>"
        );
      })
      .join("");
    resultsRoot.innerHTML =
      "<h2>Search results</h2><ul class=\"luke-list\">" + list + "</ul>";
  }

  function matches(item, query) {
    const hay = [
      item.title,
      item.dateLabel,
      item.passage,
      item.chapter ? "Luke " + item.chapter : "",
      item.searchText || "",
    ]
      .join(" ")
      .toLowerCase();
    return query
      .toLowerCase()
      .split(/\s+/)
      .filter(Boolean)
      .every(function (part) {
        return hay.indexOf(part) !== -1;
      });
  }

  if (searchInputs.length) {
    fetch("/data/luke-series.json")
      .then(function (res) {
        return res.json();
      })
      .then(function (data) {
        const sermons = data.sermons || [];
        function applyQuery(query) {
          const found = query
            ? sermons.filter(function (item) {
                return matches(item, query);
              })
            : [];
          renderResults(found, query);
          const browse = document.querySelector("[data-luke-browse]");
          if (browse) browse.hidden = Boolean(query);
          if (query) {
            const tip = document.getElementById("luke-heat-tip");
            if (tip) {
              tip.classList.remove("is-visible");
              tip.innerHTML = "";
            }
          }
        }

        const params = new URLSearchParams(window.location.search);
        const initialQuery = (params.get("q") || "").trim();
        searchInputs.forEach(function (input) {
          if (initialQuery) input.value = initialQuery;
          input.addEventListener("input", function () {
            applyQuery(input.value.trim());
          });
        });
        if (initialQuery) applyQuery(initialQuery);
      })
      .catch(function () {
        if (resultsRoot) {
          resultsRoot.hidden = false;
          resultsRoot.innerHTML =
            "<p>Search is unavailable until the catalog loads.</p>";
        }
      });
  }
})();
