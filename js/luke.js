(function () {
  const searchInputs = document.querySelectorAll("[data-luke-search]");
  const resultsRoot = document.querySelector("[data-luke-results]");
  const drawerToggle = document.querySelector("[data-luke-drawer]");
  const chapterNav = document.querySelector(".luke-chapter-nav");
  const archive = document.querySelector("[data-luke-archive]");
  const cards = archive ? Array.from(archive.querySelectorAll("[data-luke-card]")) : [];
  const chips = document.querySelectorAll("[data-luke-chip]");
  const pathButtons = document.querySelectorAll("[data-luke-path]");
  const countEl = document.querySelector("[data-luke-archive-count]");
  const emptyEl = document.querySelector("[data-luke-empty]");
  const resetButtons = document.querySelectorAll("[data-luke-reset]");
  const beginButtons = document.querySelectorAll("[data-luke-begin]");

  let activeChapters = null;
  let searchQuery = "";

  if (drawerToggle && chapterNav) {
    drawerToggle.addEventListener("click", function () {
      chapterNav.classList.toggle("is-open");
    });
  }

  function escapeHtml(value) {
    return String(value || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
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

  function matchesText(haystack, query) {
    const hay = String(haystack || "").toLowerCase();
    return query
      .toLowerCase()
      .split(/\s+/)
      .filter(Boolean)
      .every(function (part) {
        return hay.indexOf(part) !== -1;
      });
  }

  function matches(item, query) {
    return matchesText(
      [
        item.title,
        item.dateLabel,
        item.passage,
        item.chapter ? "Luke " + item.chapter : "",
        item.searchText || "",
      ].join(" "),
      query
    );
  }

  function setChipState() {
    chips.forEach(function (chip) {
      const value = chip.getAttribute("data-luke-chip");
      const isActive =
        (!activeChapters && value === "all") ||
        (activeChapters &&
          activeChapters.length === 1 &&
          String(activeChapters[0]) === value);
      chip.setAttribute("aria-pressed", isActive ? "true" : "false");
    });
    pathButtons.forEach(function (button) {
      const chapters = (button.getAttribute("data-luke-path") || "")
        .split(",")
        .map(Number)
        .filter(Boolean);
      const isActive =
        activeChapters &&
        chapters.length === activeChapters.length &&
        chapters.every(function (chapter, index) {
          return chapter === activeChapters[index];
        });
      button.classList.toggle("is-active", Boolean(isActive));
    });
  }

  function applyHubFilters() {
    if (!archive) return;
    let visible = 0;
    cards.forEach(function (card) {
      const chapter = Number(card.getAttribute("data-chapter"));
      const hay = card.getAttribute("data-search") || card.textContent;
      const chapterOk = !activeChapters || activeChapters.indexOf(chapter) !== -1;
      const queryOk = !searchQuery || matchesText(hay, searchQuery);
      const show = chapterOk && queryOk;
      card.hidden = !show;
      if (show) visible += 1;
    });
    if (countEl) {
      countEl.textContent =
        visible === cards.length
          ? "Showing all " + cards.length + " messages"
          : "Showing " + visible + " matching messages";
    }
    if (emptyEl) emptyEl.hidden = visible !== 0;
    archive.hidden = visible === 0;
    resetButtons.forEach(function (button) {
      button.hidden = !(activeChapters || searchQuery);
    });
    setChipState();
  }

  function setChapterFilter(chapters) {
    activeChapters = chapters;
    applyHubFilters();
  }

  function resetFilters() {
    activeChapters = null;
    searchQuery = "";
    searchInputs.forEach(function (input) {
      input.value = "";
    });
    applyHubFilters();
  }

  chips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      const value = chip.getAttribute("data-luke-chip");
      setChapterFilter(value === "all" ? null : [Number(value)]);
    });
  });

  function firstCardForChapter(chapter) {
    return (
      cards.find(function (card) {
        return Number(card.getAttribute("data-chapter")) === chapter && !card.hidden;
      }) ||
      cards.find(function (card) {
        return Number(card.getAttribute("data-chapter")) === chapter;
      }) ||
      null
    );
  }

  function scrollToChapterStart(chapter) {
    const target = firstCardForChapter(chapter) || document.getElementById("luke-archive");
    if (target) target.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  pathButtons.forEach(function (button) {
    button.addEventListener("click", function (event) {
      const chapters = (button.getAttribute("data-luke-path") || "")
        .split(",")
        .map(Number)
        .filter(Boolean);
      if (!chapters.length) return;
      event.preventDefault();
      setChapterFilter(chapters);
      scrollToChapterStart(chapters[0]);
      if (window.history && window.history.replaceState) {
        window.history.replaceState(null, "", "#luke-chapter-" + chapters[0]);
      }
    });
  });

  if (archive && window.location.hash) {
    const hashMatch = window.location.hash.match(/^#luke-chapter-(\d+)$/);
    if (hashMatch) {
      window.requestAnimationFrame(function () {
        scrollToChapterStart(Number(hashMatch[1]));
      });
    }
  }

  beginButtons.forEach(function (button) {
    button.addEventListener("click", function () {
      setChapterFilter([1]);
      const archiveSection = document.getElementById("luke-archive");
      if (archiveSection) archiveSection.scrollIntoView({ behavior: "smooth" });
    });
  });

  resetButtons.forEach(function (button) {
    button.addEventListener("click", resetFilters);
  });

  if (archive) applyHubFilters();

  if (searchInputs.length) {
    fetch("/data/luke-series.json")
      .then(function (res) {
        return res.json();
      })
      .then(function (data) {
        const sermons = data.sermons || [];
        function applyQuery(query) {
          searchQuery = query;
          if (archive) {
            applyHubFilters();
            if (resultsRoot) {
              resultsRoot.hidden = true;
              resultsRoot.innerHTML = "";
            }
            const browse = document.querySelector("[data-luke-browse]");
            if (browse) browse.hidden = false;
          } else {
            const found = query
              ? sermons.filter(function (item) {
                  return matches(item, query);
                })
              : [];
            renderResults(found, query);
            const browse = document.querySelector("[data-luke-browse]");
            if (browse) browse.hidden = Boolean(query);
          }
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
