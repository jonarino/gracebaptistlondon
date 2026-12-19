(function () {
  const heatmapRoot = document.querySelector("[data-luke-heatmap]");
  const analyticsRoot = document.querySelector("[data-luke-analytics]");
  if (!heatmapRoot && !analyticsRoot) return;

  const YEAR_COLORS = {
    2021: "#527acc",
    2022: "#3d8b6e",
    2023: "#c9842a",
    2024: "#b85c38",
    2025: "#6b5b95",
    2026: "#7f93ad",
  };

  function escapeHtml(value) {
    return String(value || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function asArray(value) {
    if (!value) return [];
    return Array.isArray(value) ? value : [value];
  }

  function yearColor(year) {
    return YEAR_COLORS[year] || "#5b6573";
  }

  let heatTip = null;
  let heatTipBlock = null;
  let heatTipBound = false;

  function getHeatTip() {
    if (heatTip) return heatTip;
    heatTip = document.createElement("div");
    heatTip.className = "luke-heat-tip";
    heatTip.id = "luke-heat-tip";
    heatTip.setAttribute("role", "tooltip");
    document.body.appendChild(heatTip);
    return heatTip;
  }

  function hideHeatTip() {
    if (heatTipBlock) heatTipBlock.removeAttribute("aria-describedby");
    heatTipBlock = null;
    if (!heatTip) return;
    heatTip.classList.remove("is-visible");
    heatTip.innerHTML = "";
  }

  function positionHeatTip(block) {
    const tip = getHeatTip();
    const rect = block.getBoundingClientRect();
    const tipRect = tip.getBoundingClientRect();
    const margin = 8;
    const gap = 8;
    let top = rect.top - tipRect.height - gap;
    if (top < margin) top = rect.bottom + gap;
    if (top + tipRect.height > window.innerHeight - margin) {
      top = Math.max(margin, window.innerHeight - tipRect.height - margin);
    }
    let left = rect.left + rect.width / 2 - tipRect.width / 2;
    left = Math.max(margin, Math.min(left, window.innerWidth - tipRect.width - margin));
    tip.style.top = Math.round(top) + "px";
    tip.style.left = Math.round(left) + "px";
  }

  function showHeatTip(block) {
    const tip = getHeatTip();
    if (heatTipBlock && heatTipBlock !== block) {
      heatTipBlock.removeAttribute("aria-describedby");
    }
    heatTipBlock = block;
    block.setAttribute("aria-describedby", "luke-heat-tip");
    tip.innerHTML =
      escapeHtml(block.getAttribute("data-date") || "") +
      "<strong>" +
      escapeHtml(block.getAttribute("data-title") || "") +
      "</strong>" +
      escapeHtml(block.getAttribute("data-passage") || "");
    tip.classList.add("is-visible");
    positionHeatTip(block);
  }

  function bindHeatTips() {
    if (heatTipBound) return;
    heatTipBound = true;
    document.addEventListener("pointerover", function (event) {
      const block = event.target.closest && event.target.closest(".luke-heat-block");
      if (block) showHeatTip(block);
    });
    document.addEventListener("pointerout", function (event) {
      const block = event.target.closest && event.target.closest(".luke-heat-block");
      if (!block || heatTipBlock !== block) return;
      const related = event.relatedTarget;
      if (related && block.contains(related)) return;
      hideHeatTip();
    });
    document.addEventListener(
      "focus",
      function (event) {
        const block = event.target.closest && event.target.closest(".luke-heat-block");
        if (block) showHeatTip(block);
      },
      true
    );
    document.addEventListener(
      "blur",
      function (event) {
        const block = event.target.closest && event.target.closest(".luke-heat-block");
        if (block && heatTipBlock === block) hideHeatTip();
      },
      true
    );
    window.addEventListener(
      "scroll",
      function () {
        if (heatTipBlock) positionHeatTip(heatTipBlock);
      },
      true
    );
    window.addEventListener("resize", function () {
      if (heatTipBlock) positionHeatTip(heatTipBlock);
    });
  }

  function renderHeatmap(target, heatmap, large) {
    const columns = asArray(heatmap)
      .map(function (column) {
        const sermons = asArray(column.sermons);
        const blocks = sermons
          .map(function (sermon) {
            const label =
              sermon.dateLabel +
              " · " +
              sermon.title +
              " · " +
              (sermon.passage || "Luke " + column.chapter);
            return (
              '<a class="luke-heat-block" href="' +
              escapeHtml(sermon.url) +
              '" style="background:' +
              yearColor(sermon.year) +
              '" title="' +
              escapeHtml(label) +
              '" data-date="' +
              escapeHtml(sermon.dateLabel) +
              '" data-title="' +
              escapeHtml(sermon.title) +
              '" data-passage="' +
              escapeHtml(sermon.passage || "") +
              '"></a>'
            );
          })
          .join("");
        return (
          '<div class="luke-heat-col">' +
          '<div class="luke-heat-stack">' +
          blocks +
          "</div>" +
          '<a class="luke-heat-label" href="/luke/chapter-' +
          String(column.chapter).padStart(2, "0") +
          '/">' +
          column.chapter +
          "</a>" +
          '<span class="luke-heat-count">' +
          sermons.length +
          "</span>" +
          "</div>"
        );
      })
      .join("");

    const legend = Object.keys(YEAR_COLORS)
      .map(function (year) {
        return (
          '<span class="luke-heat-legend__item"><i style="background:' +
          YEAR_COLORS[year] +
          '"></i>' +
          year +
          "</span>"
        );
      })
      .join("");

    target.innerHTML =
      '<div class="luke-heatmap' +
      (large ? " luke-heatmap--large" : "") +
      '">' +
      columns +
      "</div>" +
      '<div class="luke-heat-legend">' +
      legend +
      "</div>";
  }

  function chartDefaults() {
    if (!window.Chart) return;
    window.Chart.defaults.color = "#c5ced9";
    window.Chart.defaults.borderColor = "rgba(255,255,255,0.08)";
    window.Chart.defaults.font.family = "Metropolis, sans-serif";
  }

  function makeBarChart(canvas, labels, values, color) {
    if (!window.Chart || !canvas) return;
    new window.Chart(canvas, {
      type: "bar",
      data: {
        labels: labels,
        datasets: [
          {
            data: values,
            backgroundColor: color,
            borderRadius: 4,
            maxBarThickness: 28,
          },
        ],
      },
      options: {
        indexAxis: labels.length > 8 ? "y" : "x",
        responsive: true,
        maintainAspectRatio: false,
        plugins: { legend: { display: false } },
        scales: {
          x: { ticks: { precision: 0 } },
          y: { ticks: { precision: 0 } },
        },
      },
    });
  }

  function makeDoughnut(canvas, labels, values, colors) {
    if (!window.Chart || !canvas) return;
    new window.Chart(canvas, {
      type: "doughnut",
      data: {
        labels: labels,
        datasets: [{ data: values, backgroundColor: colors, borderWidth: 0 }],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: { legend: { position: "bottom" } },
      },
    });
  }

  function renderDashboard(data) {
    const overview = data.overview || {};
    const books = asArray(data.books);
    const writers = asArray(data.writers);
    const headingWords = asArray(data.headingWords);
    const topBooks = books.slice(0, 12);
    const topWriters = writers.slice(0, 12);
    const topWords = headingWords.slice(0, 16);

    analyticsRoot.innerHTML =
      '<p class="luke-analytics-note">' +
      escapeHtml(data.note) +
      " " +
      overview.reusedNoteWeeks +
      " weeks reused an earlier outline and are counted as preached weeks.</p>" +
      '<section class="luke-dash-cards">' +
      card(overview.sermonCount, "Sermons") +
      card(overview.startLabel + " – " + overview.endLabel, "Series span") +
      card(overview.chapterCount, "Chapters") +
      card(overview.avgSermonsPerChapter, "Avg. sermons / chapter") +
      "</section>" +
      '<section class="luke-dash-section"><h2>Series shape</h2>' +
      '<div class="luke-dash-panel"><h3>Chapter heatmap</h3><div data-luke-heatmap-large></div></div></section>' +
      '<section class="luke-dash-section"><h2>Scripture</h2>' +
      '<p class="luke-analytics-note">Other Bible books referenced in the notes. The sermon’s own Luke chapter is left out of this list. Other Luke cross-references: ' +
      data.lukeCrossRefs +
      ".</p>" +
      '<div class="luke-dash-grid">' +
      '<div class="luke-dash-panel"><h3>Most referenced books</h3><div class="luke-chart luke-chart--tall"><canvas id="luke-books-chart"></canvas></div></div>' +
      '<div class="luke-dash-panel"><h3>Old Testament and New Testament</h3><div class="luke-chart"><canvas id="luke-testament-chart"></canvas></div>' +
      '<h3>Gospel parallels</h3><div class="luke-chart"><canvas id="luke-gospel-chart"></canvas></div></div>' +
      "</div></section>" +
      '<section class="luke-dash-section"><h2>Voices</h2>' +
      '<div class="luke-dash-panel"><h3>Quoted writers</h3><div class="luke-chart luke-chart--tall"><canvas id="luke-writers-chart"></canvas></div></div></section>' +
      '<section class="luke-dash-section"><h2>Language</h2>' +
      '<p class="luke-analytics-note">Heading-word counts are informal. They come from outline headings after common words are removed.</p>' +
      '<div class="luke-dash-panel"><h3>Frequent words in main points</h3><div class="luke-chart luke-chart--tall"><canvas id="luke-words-chart"></canvas></div></div></section>';

    const largeHeatmap = analyticsRoot.querySelector("[data-luke-heatmap-large]");
    if (largeHeatmap) renderHeatmap(largeHeatmap, data.heatmap, true);

    chartDefaults();
    makeBarChart(
      document.getElementById("luke-books-chart"),
      topBooks.map(function (item) {
        return item.book;
      }),
      topBooks.map(function (item) {
        return item.count;
      }),
      "#58a6ff"
    );
    makeDoughnut(
      document.getElementById("luke-testament-chart"),
      ["Old Testament", "New Testament"],
      [data.testamentMix.oldTestament, data.testamentMix.newTestament],
      ["#e3b341", "#58a6ff"]
    );
    makeBarChart(
      document.getElementById("luke-gospel-chart"),
      ["Matthew", "Mark", "John"],
      [
        data.gospelParallels.Matthew,
        data.gospelParallels.Mark,
        data.gospelParallels.John,
      ],
      "#3fb950"
    );
    makeBarChart(
      document.getElementById("luke-writers-chart"),
      topWriters.map(function (item) {
        return item.name;
      }),
      topWriters.map(function (item) {
        return item.count;
      }),
      "#f0883e"
    );
    makeBarChart(
      document.getElementById("luke-words-chart"),
      topWords.map(function (item) {
        return item.word;
      }),
      topWords.map(function (item) {
        return item.count;
      }),
      "#d2a8ff"
    );
  }

  function card(value, label) {
    return (
      '<article class="luke-dash-card"><div class="luke-dash-card__value">' +
      escapeHtml(value) +
      '</div><div class="luke-dash-card__label">' +
      escapeHtml(label) +
      "</div></article>"
    );
  }

  bindHeatTips();

  fetch("/data/luke-analytics.json")
    .then(function (res) {
      if (!res.ok) throw new Error("Analytics data unavailable");
      return res.json();
    })
    .then(function (data) {
      if (heatmapRoot) renderHeatmap(heatmapRoot, data.heatmap, false);
      if (analyticsRoot) renderDashboard(data);
    })
    .catch(function () {
      if (heatmapRoot) {
        heatmapRoot.innerHTML =
          "<p>The chapter heatmap is unavailable until the analytics data loads.</p>";
      }
      if (analyticsRoot) {
        analyticsRoot.innerHTML =
          "<p>Analytics are unavailable until the data file loads.</p>";
      }
    });
})();
