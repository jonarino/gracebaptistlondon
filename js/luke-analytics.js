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
      "</section></div>" +
      renderWordCloudSection(data);

    const largeHeatmap = analyticsRoot.querySelector("[data-luke-heatmap-large]");
    if (largeHeatmap) renderHeatmap(largeHeatmap, data.heatmap, true);
    bindWordCloud(data);
  }

  const CLOUD_YEARS = [2021, 2022, 2023, 2024, 2025, 2026];
  const CLOUD_YEAR_X = {
    2021: 115,
    2022: 295,
    2023: 475,
    2024: 655,
    2025: 835,
    2026: 1005,
  };

  function yearCount(item, year) {
    const rows = asArray(item.byYear);
    for (let i = 0; i < rows.length; i++) {
      if (Number(rows[i].year) === Number(year)) return Number(rows[i].count) || 0;
    }
    return 0;
  }

  function formatChapterList(chapters) {
    const nums = asArray(chapters)
      .map(function (value) {
        return Number(value);
      })
      .filter(function (value) {
        return value > 0;
      })
      .sort(function (a, b) {
        return a - b;
      });
    if (!nums.length) return "no chapter headings";
    const ranges = [];
    let start = nums[0];
    let prev = nums[0];
    for (let i = 1; i <= nums.length; i++) {
      const current = nums[i];
      if (current === prev + 1) {
        prev = current;
        continue;
      }
      ranges.push(start === prev ? String(start) : start + "–" + prev);
      start = current;
      prev = current;
    }
    return "Luke " + ranges.join(", ");
  }

  function yearChapterLabel(heatmap, year) {
    const chapters = [];
    asArray(heatmap).forEach(function (column) {
      asArray(column.sermons).forEach(function (sermon) {
        if (Number(sermon.year) === Number(year) && chapters.indexOf(Number(column.chapter)) === -1) {
          chapters.push(Number(column.chapter));
        }
      });
    });
    chapters.sort(function (a, b) {
      return a - b;
    });
    if (!chapters.length) return "";
    if (chapters.length === 1) return "Lk " + chapters[0];
    return "Lk " + chapters[0] + "–" + chapters[chapters.length - 1];
  }

  const CLOUD_VIEW_HEIGHT = 460;
  const CLOUD_BASE_Y = 400;
  const CLOUD_Y_TOP = 54;
  const CLOUD_Y_BOTTOM = 362;

  function wordFontSize(total, maxTotal) {
    const max = maxTotal || total || 1;
    const ratio = total / max;
    if (ratio >= 0.9) return 26;
    if (ratio >= 0.72) return 21;
    if (ratio >= 0.55) return 18;
    return 15;
  }

  function podMaxRadius(total, maxTotal, fontSize) {
    const max = maxTotal || total || 1;
    const ratio = total / max;
    return Math.max(fontSize * 0.82, 16 + ratio * 16);
  }

  function layoutWordTimeline(timeline) {
    const items = asArray(timeline).map(function (item) {
      const byYear = {};
      CLOUD_YEARS.forEach(function (year) {
        byYear[year] = yearCount(item, year);
      });
      const usedYears = CLOUD_YEARS.filter(function (year) {
        return byYear[year] > 0;
      });
      const firstYear = usedYears[0] || Number(item.peakYear) || 2021;
      const lastYear = usedYears[usedYears.length - 1] || firstYear;
      return {
        word: item.word,
        total: Number(item.count) || 0,
        peak: Number(item.peakYear) || firstYear,
        chapters: item.chapters,
        byYear: byYear,
        firstYear: firstYear,
        lastYear: lastYear,
      };
    });

    const maxTotal = items.reduce(function (highest, item) {
      return Math.max(highest, item.total);
    }, 1);
    const minTotal = items.reduce(function (lowest, item) {
      return Math.min(lowest, item.total);
    }, maxTotal);
    items.forEach(function (item) {
      item.fontSize = wordFontSize(item.total, maxTotal);
      item.maxR = podMaxRadius(item.total, maxTotal, item.fontSize);
      item.targetCy = frequencyY(item.total, minTotal, maxTotal);
    });

    function labelBox(item) {
      const width = Math.max(64, item.word.length * item.fontSize * 0.7);
      return {
        left: item.peakX - width / 2 - 10,
        right: item.peakX + width / 2 + 10,
        top: item.cy - item.fontSize * 0.78 - 6,
        bottom: item.cy + item.fontSize * 0.62 + 6,
      };
    }

    function boxesOverlap(a, b) {
      return a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top;
    }

    function clampCy(item, cy) {
      return Math.max(item.maxR + 10, Math.min(CLOUD_BASE_Y - item.maxR - 12, cy));
    }

    function collides(item, others) {
      return others.some(function (other) {
        return boxesOverlap(labelBox(item), labelBox(other));
      });
    }

    const ordered = items.slice().sort(function (a, b) {
      return b.total - a.total;
    });
    const xNudges = [0, -52, 52, -88, 88, -24, 24, -118, 118];
    const yNudges = [0, 10, -10, 18, -18, 26, -26, 34, -34];
    const placed = [];

    ordered.forEach(function (item) {
      const baseX = CLOUD_YEAR_X[item.peak] || 560;
      let chosen = false;
      for (let y = 0; y < yNudges.length && !chosen; y++) {
        for (let n = 0; n < xNudges.length; n++) {
          item.cy = clampCy(item, item.targetCy + yNudges[y]);
          item.peakX = Math.max(70, Math.min(1030, baseX + xNudges[n]));
          if (!collides(item, placed)) {
            chosen = true;
            break;
          }
        }
      }
      if (!chosen) {
        item.cy = clampCy(item, item.targetCy);
        item.peakX = baseX;
      }
      placed.push(item);
    });

    for (let pass = 0; pass < 16; pass++) {
      let moved = false;
      for (let i = 0; i < ordered.length; i++) {
        for (let j = i + 1; j < ordered.length; j++) {
          const higher = ordered[i];
          const lower = ordered[j];
          if (!boxesOverlap(labelBox(higher), labelBox(lower))) continue;
          const needed = labelBox(higher).bottom + 4 - labelBox(lower).top;
          if (needed > 0) {
            lower.cy = clampCy(lower, lower.cy + needed);
            moved = true;
          }
        }
      }
      if (!moved) break;
    }

    ordered.forEach(function (item) {
      const others = ordered.filter(function (other) {
        return other !== item;
      });
      const currentCy = item.cy;
      item.cy = clampCy(item, item.targetCy);
      if (collides(item, others)) item.cy = currentCy;
    });

    for (let pass = 0; pass < 8; pass++) {
      let moved = false;
      for (let i = 0; i < ordered.length; i++) {
        for (let j = i + 1; j < ordered.length; j++) {
          const higher = ordered[i];
          const lower = ordered[j];
          if (!boxesOverlap(labelBox(higher), labelBox(lower))) continue;
          const needed = labelBox(higher).bottom + 4 - labelBox(lower).top;
          if (needed > 0) {
            lower.cy = clampCy(lower, lower.cy + needed);
            moved = true;
          }
        }
      }
      if (!moved) break;
    }

    return items;
  }

  function frequencyY(total, minTotal, maxTotal) {
    if (maxTotal <= minTotal) return (CLOUD_Y_TOP + CLOUD_Y_BOTTOM) / 2;
    const share = (total - minTotal) / (maxTotal - minTotal);
    return CLOUD_Y_BOTTOM - share * (CLOUD_Y_BOTTOM - CLOUD_Y_TOP);
  }

  function buildMorphingPodPath(item) {
    const peakVal = CLOUD_YEARS.reduce(function (highest, year) {
      return Math.max(highest, item.byYear[year] || 0);
    }, 1);
    const pts = [];
    CLOUD_YEARS.forEach(function (year, index) {
      const val = item.byYear[year] || 0;
      const axisX = CLOUD_YEAR_X[year];
      const x = year === item.peak ? item.peakX : axisX;
      const share = val > 0 ? Math.pow(val / peakVal, 1.25) : 0;
      const radius = val > 0 ? 3.5 + share * item.maxR : 0;
      const waveShift = Math.sin(index * 1.15 + item.cy * 0.05) * 4;
      const prev = index > 0 ? item.byYear[CLOUD_YEARS[index - 1]] || 0 : 0;
      const next = index < CLOUD_YEARS.length - 1 ? item.byYear[CLOUD_YEARS[index + 1]] || 0 : 0;
      if (val > 0 || prev > 0 || next > 0) {
        pts.push({ x: x, cy: item.cy + waveShift, r: radius });
      }
    });
    if (!pts.length) return "";

    const first = pts[0];
    const last = pts[pts.length - 1];
    const knots = [{ x: Math.max(46, first.x - 36), cy: first.cy, r: 0 }]
      .concat(pts)
      .concat([{ x: Math.min(1058, last.x + 36), cy: last.cy, r: 0 }]);

    let d = "M " + knots[0].x + " " + knots[0].cy;
    for (let i = 0; i < knots.length - 1; i++) {
      const p0 = knots[i];
      const p1 = knots[i + 1];
      const mx = (p0.x + p1.x) / 2;
      d +=
        " C " +
        mx +
        " " +
        (p0.cy - p0.r) +
        ", " +
        mx +
        " " +
        (p1.cy - p1.r) +
        ", " +
        p1.x +
        " " +
        (p1.cy - p1.r);
    }
    for (let i = knots.length - 1; i > 0; i--) {
      const p0 = knots[i];
      const p1 = knots[i - 1];
      const mx = (p0.x + p1.x) / 2;
      d +=
        " C " +
        mx +
        " " +
        (p0.cy + p0.r) +
        ", " +
        mx +
        " " +
        (p1.cy + p1.r) +
        ", " +
        p1.x +
        " " +
        (p1.cy + p1.r);
    }
    return d + " Z";
  }

  function renderWordCloudSection(data) {
    const timeline = asArray(data.wordTimeline);
    if (!timeline.length) return "";
    const filters = [
      '<button type="button" class="luke-wordcloud__filter is-active" data-year="all">All Years</button>',
    ]
      .concat(
        CLOUD_YEARS.map(function (year) {
          return (
            '<button type="button" class="luke-wordcloud__filter" data-year="' +
            year +
            '"><i style="background:' +
            yearColor(year) +
            '"></i>' +
            year +
            "</button>"
          );
        })
      )
      .join("");

    return (
      '<section class="luke-dash-section luke-wordcloud" aria-labelledby="wordcloud-title">' +
      '<div class="luke-wordcloud__head">' +
      '<div><p class="luke-dash-kicker">Language Over Time</p>' +
      '<h2 id="wordcloud-title">Theme Arc: Fluid Word Timeline</h2>' +
      '<p class="luke-analytics-note">Words sit near their peak year along the 2021–2026 series timeline. Higher pods were used more often in the full sermon notes. Organic pods show how each theme rises and tapers across the chapters. Click any word to spotlight its arc.</p></div>' +
      '<div class="luke-wordcloud__filters" id="cloud-year-filters" role="group" aria-label="Filter word cloud by year">' +
      filters +
      "</div></div>" +
      '<div class="luke-dash-panel luke-wordcloud__stage">' +
      '<svg id="fluid-word-cloud" class="luke-wordcloud__svg" viewBox="0 0 1100 ' +
      CLOUD_VIEW_HEIGHT +
      '" role="img" aria-label="Organic pod timeline word cloud showing theme frequency and peak years from 2021 to 2026"></svg>' +
      "</div>" +
      '<div class="luke-dash-panel luke-wordcloud__inspector" id="word-inspector"></div>' +
      "</section>"
    );
  }

  function bindWordCloud(data) {
    const svg = analyticsRoot.querySelector("#fluid-word-cloud");
    const inspectorEl = analyticsRoot.querySelector("#word-inspector");
    const filterRoot = analyticsRoot.querySelector("#cloud-year-filters");
    if (!svg || !inspectorEl || !filterRoot) return;

    const items = layoutWordTimeline(data.wordTimeline);
    if (!items.length) return;

    let activeCloudYear = "all";
    let selectedWord = items[0].word;

    function selectedItem() {
      for (let i = 0; i < items.length; i++) {
        if (items[i].word === selectedWord) return items[i];
      }
      return items[0];
    }

    function renderWordCloud() {
      const baseY = CLOUD_BASE_Y;
      const defsHtml = CLOUD_YEARS.map(function (year) {
        return (
          '<radialGradient id="pod-grad-' +
          year +
          '" cx="50%" cy="42%" r="60%">' +
          '<stop offset="0%" stop-color="' +
          yearColor(year) +
          '" stop-opacity="0.52" />' +
          '<stop offset="100%" stop-color="' +
          yearColor(year) +
          '" stop-opacity="0.18" />' +
          "</radialGradient>"
        );
      }).join("");

      const maxTotal = items.reduce(function (highest, item) {
        return Math.max(highest, item.total);
      }, 1);
      const minTotal = items.reduce(function (lowest, item) {
        return Math.min(lowest, item.total);
      }, maxTotal);
      const midTotal = Math.round((minTotal + maxTotal) / 2);
      const guidesHtml = [maxTotal, midTotal, minTotal]
        .map(function (count) {
          const gy = frequencyY(count, minTotal, maxTotal);
          return (
            '<line x1="48" y1="' +
            gy +
            '" x2="1055" y2="' +
            gy +
            '" stroke="#dac2b6" stroke-opacity="0.28" stroke-dasharray="3 4" stroke-width="1" />' +
            '<text x="44" y="' +
            (gy + 4) +
            '" text-anchor="end" font-size="11" font-family="Fragment Mono, monospace" fill="#54433a">' +
            count +
            "</text>"
          );
        })
        .join("");

      const axisHtml =
        '<line x1="48" y1="' +
        (baseY + 8) +
        '" x2="1055" y2="' +
        (baseY + 8) +
        '" stroke="#dac2b6" stroke-width="1.5" />' +
        CLOUD_YEARS.map(function (year) {
          const x = CLOUD_YEAR_X[year];
          return (
            '<g transform="translate(' +
            x +
            ", " +
            (baseY + 8) +
            ')">' +
            '<line x1="0" y1="0" x2="0" y2="6" stroke="#dac2b6" stroke-width="1.5" />' +
            '<circle cx="-18" cy="21" r="4" fill="' +
            yearColor(year) +
            '" />' +
            '<text x="-8" y="25" font-size="13" font-family="Fragment Mono, monospace" fill="#1c1c19">' +
            year +
            "</text>" +
            '<text x="0" y="42" text-anchor="middle" font-size="11" font-family="Fragment Mono, monospace" fill="#54433a">' +
            escapeHtml(yearChapterLabel(data.heatmap, year)) +
            "</text></g>"
          );
        }).join("");

      const sorted = items.slice().sort(function (a, b) {
        if (a.word === selectedWord) return 1;
        if (b.word === selectedWord) return -1;
        return b.total - a.total;
      });

      const podsHtml = sorted
        .map(function (item) {
          const isSelected = item.word === selectedWord;
          const isDimmed = activeCloudYear !== "all" && item.byYear[Number(activeCloudYear)] === 0;
          const fillOpacity = isDimmed ? 0.16 : isSelected ? 0.95 : 0.72;
          const strokeOpacity = isDimmed ? 0.2 : isSelected ? 0.95 : 0.45;
          const labelOpacity = isDimmed ? 0.35 : 1;
          const fs = item.fontSize || wordFontSize(item.total, item.total);
          return (
            '<g data-word="' +
            escapeHtml(item.word) +
            '" class="luke-wordcloud__word" tabindex="0" role="button" aria-pressed="' +
            (isSelected ? "true" : "false") +
            '" aria-label="' +
            escapeHtml(item.word + ", " + item.total + " uses, peaked in " + item.peak) +
            '" style="opacity:' +
            labelOpacity +
            '">' +
            '<path d="' +
            buildMorphingPodPath(item) +
            '" fill="url(#pod-grad-' +
            item.peak +
            ')" fill-opacity="' +
            fillOpacity +
            '" stroke="' +
            yearColor(item.peak) +
            '" stroke-opacity="' +
            strokeOpacity +
            '" stroke-width="' +
            (isSelected ? 2 : 1) +
            '" />' +
            '<text x="' +
            item.peakX +
            '" y="' +
            (item.cy + fs * 0.32) +
            '" text-anchor="middle" font-size="' +
            fs +
            '" font-weight="' +
            (isSelected ? 700 : 600) +
            '" font-family="Fraunces, Georgia, serif" fill="' +
            (isSelected ? "#6c2f00" : "#1c1c19") +
            '">' +
            escapeHtml(item.word) +
            "</text></g>"
          );
        })
        .join("");

      svg.innerHTML = "<defs>" + defsHtml + "</defs>" + guidesHtml + podsHtml + axisHtml;

      svg.querySelectorAll("g[data-word]").forEach(function (group) {
        function selectWord() {
          selectedWord = group.getAttribute("data-word");
          renderWordCloud();
          renderWordInspector();
        }
        group.addEventListener("click", selectWord);
        group.addEventListener("keydown", function (event) {
          if (event.key === "Enter" || event.key === " ") {
            event.preventDefault();
            selectWord();
          }
        });
      });
    }

    function renderWordInspector() {
      const item = selectedItem();
      const maxYearCount = CLOUD_YEARS.reduce(function (highest, year) {
        return Math.max(highest, item.byYear[year] || 0);
      }, 1);
      const barsHtml = CLOUD_YEARS.map(function (year) {
        const val = item.byYear[year] || 0;
        const pct = val > 0 ? Math.max(Math.round((val / maxYearCount) * 100), 14) : 0;
        return (
          '<div class="luke-wordcloud__bar">' +
          '<span class="luke-wordcloud__bar-value">' +
          val +
          "</span>" +
          '<div class="luke-wordcloud__bar-track"><div class="luke-wordcloud__bar-fill" style="height:' +
          pct +
          "%;background:" +
          yearColor(year) +
          '"></div></div>' +
          '<span class="luke-wordcloud__bar-year">' +
          String(year).slice(2) +
          "</span></div>"
        );
      }).join("");

      inspectorEl.innerHTML =
        '<div class="luke-wordcloud__inspector-copy">' +
        '<div class="luke-wordcloud__inspector-title">' +
        '<i style="background:' +
        yearColor(item.peak) +
        '"></i>' +
        "<strong>&ldquo;" +
        escapeHtml(item.word) +
        "&rdquo;</strong>" +
        '<span class="luke-wordcloud__uses">' +
        item.total +
        " uses</span></div>" +
        "<p>Peaked in <strong>" +
        item.peak +
        "</strong> • Appears in <span>" +
        escapeHtml(formatChapterList(item.chapters)) +
        "</span></p></div>" +
        '<div class="luke-wordcloud__bars">' +
        barsHtml +
        "</div>";
    }

    filterRoot.querySelectorAll("button").forEach(function (button) {
      button.addEventListener("click", function () {
        activeCloudYear = button.getAttribute("data-year");
        filterRoot.querySelectorAll("button").forEach(function (other) {
          other.classList.toggle("is-active", other.getAttribute("data-year") === activeCloudYear);
        });
        renderWordCloud();
      });
    });

    renderWordCloud();
    renderWordInspector();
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
