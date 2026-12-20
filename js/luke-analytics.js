(function () {
  const heatmapRoot = document.querySelector("[data-luke-heatmap]");
  const analyticsRoot = document.querySelector("[data-luke-analytics]");
  if (!heatmapRoot && !analyticsRoot) return;

  const YEAR_COLORS = {
    2021: "#2e6f6d",
    2022: "#4a7c59",
    2023: "#c88a36",
    2024: "#b1632f",
    2025: "#6e5573",
    2026: "#5a7684",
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

  function barList(items, color) {
    const max = items.reduce(function (highest, item) {
      return Math.max(highest, Number(item.count) || 0);
    }, 1);
    return (
      '<div class="luke-bar-list">' +
      items
        .map(function (item) {
          const pct = Math.round(((Number(item.count) || 0) / max) * 100);
          return (
            '<div class="luke-bar-row"><span class="luke-bar-row__label">' +
            escapeHtml(item.label) +
            '</span><div class="luke-bar-row__track"><div class="luke-bar-row__fill" style="width:' +
            pct +
            "%;background:" +
            color +
            '"></div></div><span class="luke-bar-row__value">' +
            escapeHtml(item.count) +
            "</span></div>"
          );
        })
        .join("") +
      "</div>"
    );
  }

  function renderDashboard(data) {
    const overview = data.overview || {};
    const books = asArray(data.books);
    const writers = asArray(data.writers);
    const headingWords = asArray(data.headingWords);
    const topBooks = books.slice(0, 12).map(function (item) {
      return { label: item.book, count: item.count };
    });
    const topWriters = writers.slice(0, 12).map(function (item) {
      return { label: item.name, count: item.count };
    });
    const topWords = headingWords.slice(0, 12).map(function (item) {
      return { label: item.word, count: item.count };
    });
    const oldCount = Number(data.testamentMix.oldTestament) || 0;
    const newCount = Number(data.testamentMix.newTestament) || 0;
    const mixTotal = oldCount + newCount || 1;
    const oldShare = Math.round((oldCount / mixTotal) * 100);
    const gospel = [
      { label: "Matthew", count: data.gospelParallels.Matthew },
      { label: "Mark", count: data.gospelParallels.Mark },
      { label: "John", count: data.gospelParallels.John },
    ];
    const gospelMax = gospel.reduce(function (highest, item) {
      return Math.max(highest, Number(item.count) || 0);
    }, 1);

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
      '<section class="luke-dash-section"><p class="luke-dash-kicker">Series Shape</p><h2>Chapter Heatmap</h2>' +
      '<div class="luke-dash-panel"><div data-luke-heatmap-large></div></div></section>' +
      '<section class="luke-dash-section"><p class="luke-dash-kicker">Scripture</p><h2>Cross-References &amp; Gospel Parallels</h2>' +
      '<p class="luke-analytics-note">Other Bible books referenced in the notes. The sermon’s own Luke chapter is left out of this list. Other Luke cross-references: ' +
      data.lukeCrossRefs +
      ".</p>" +
      '<div class="luke-dash-grid">' +
      '<div class="luke-dash-panel"><h3>Most Referenced Books</h3>' +
      barList(topBooks, "#266866") +
      "</div>" +
      '<div><div class="luke-dash-panel"><h3>Old Testament &amp; New Testament</h3>' +
      '<div class="luke-mix"><div class="luke-mix__chart" style="--ot-share:' +
      oldShare +
      '%" role="img" aria-label="Old Testament ' +
      oldShare +
      "% vs New Testament " +
      (100 - oldShare) +
      '%"></div><div class="luke-mix__legend"><span>' +
      "Old Testament (" +
      oldShare +
      "%)</span><span>New Testament (" +
      (100 - oldShare) +
      "%)</span></div></div></div>" +
      '<div class="luke-dash-panel" style="margin-top:0.85rem"><h3>Gospel Parallels</h3><div class="luke-split-bars">' +
      gospel
        .map(function (item) {
          const height = Math.max(18, Math.round(((Number(item.count) || 0) / gospelMax) * 96));
          return (
            '<div class="luke-split-bars__item"><span class="luke-bar-row__value">' +
            escapeHtml(item.count) +
            '</span><div class="luke-split-bars__bar" style="height:' +
            height +
            'px"></div><span>' +
            escapeHtml(item.label) +
            "</span></div>"
          );
        })
        .join("") +
      "</div></div></div></div></section>" +
      '<div class="luke-dash-grid"><section class="luke-dash-panel"><p class="luke-dash-kicker">Voices</p><h2>Quoted Writers</h2>' +
      barList(topWriters, "#b1632f") +
      '</section><section class="luke-dash-panel"><p class="luke-dash-kicker">Language</p><h2>Frequent Words in Main Points</h2>' +
      '<p class="luke-analytics-note">Heading-word counts are informal. They come from outline headings after common words are removed.</p>' +
      barList(topWords, "#6e5573") +
      "</section></div>";

    const largeHeatmap = analyticsRoot.querySelector("[data-luke-heatmap-large]");
    if (largeHeatmap) renderHeatmap(largeHeatmap, data.heatmap, true);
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
