/* ===========================================================
   site.js — 导航收缩 / 滚动入场 / Banner 视差 / 复制 / 阅读进度
   原生 JS，无依赖。
   =========================================================== */
(function () {
  "use strict";

  var reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  /* ---------- 1. 导航滚动收缩 ---------- */
  var header = document.querySelector(".header");
  var ticking = false;

  function onScroll() {
    if (ticking) return;
    ticking = true;
    requestAnimationFrame(function () {
      if (header) {
        header.classList.toggle("is-stuck", window.scrollY > 24);
      }
      updateProgress();
      ticking = false;
    });
  }

  window.addEventListener("scroll", onScroll, { passive: true });

  /* ---------- 2. 滚动入场 ---------- */
  var revealEls = Array.prototype.slice.call(document.querySelectorAll(".reveal"));

  if (!("IntersectionObserver" in window) || reduceMotion) {
    revealEls.forEach(function (el) {
      el.classList.add("is-in");
    });
  } else {
    document.documentElement.classList.add("reveal-on");
    var io = new IntersectionObserver(
      function (entries) {
        entries.forEach(function (entry) {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-in");
            io.unobserve(entry.target);
          }
        });
      },
      { rootMargin: "0px 0px -8% 0px", threshold: 0.08 }
    );
    revealEls.forEach(function (el, i) {
      el.style.transitionDelay = Math.min(i, 5) * 60 + "ms";
      io.observe(el);
    });
  }

  /* ---------- 3. Banner 轻微视差 ---------- */
  var heroCard = document.querySelector(".hero-card");
  if (heroCard && !reduceMotion && window.matchMedia("(pointer: fine)").matches) {
    var raf = null;
    heroCard.addEventListener("pointermove", function (e) {
      if (raf) return;
      raf = requestAnimationFrame(function () {
        var rect = heroCard.getBoundingClientRect();
        var x = (e.clientX - rect.left) / rect.width - 0.5;
        var y = (e.clientY - rect.top) / rect.height - 0.5;
        heroCard.style.setProperty("--px", (x * -14).toFixed(2) + "px");
        heroCard.style.setProperty("--py", (y * -10).toFixed(2) + "px");
        raf = null;
      });
    });
    heroCard.addEventListener("pointerleave", function () {
      heroCard.style.setProperty("--px", "0px");
      heroCard.style.setProperty("--py", "0px");
    });
  }

  /* ---------- 4. 复制按钮 ---------- */
  document.querySelectorAll("[data-copy]").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var sel = btn.getAttribute("data-copy");
      var target = document.querySelector(sel);
      if (!target) return;
      var text = target.textContent.replace(/\s+$/, "");
      var done = function () {
        var old = btn.textContent;
        btn.textContent = "已复制 ✓";
        btn.classList.add("is-copied");
        setTimeout(function () {
          btn.textContent = old;
          btn.classList.remove("is-copied");
        }, 1800);
      };

      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(done, done);
      } else {
        var ta = document.createElement("textarea");
        ta.value = text;
        ta.style.position = "fixed";
        ta.style.opacity = "0";
        document.body.appendChild(ta);
        ta.select();
        try {
          document.execCommand("copy");
        } catch (err) {
          /* 忽略：老浏览器不支持就算了 */
        }
        document.body.removeChild(ta);
        done();
      }
    });
  });

  /* ---------- 5. 阅读进度（仅文章页） ---------- */
  var bar = null;
  var article = document.querySelector(".post-single");

  if (article && document.querySelector(".post-content")) {
    bar = document.createElement("div");
    bar.className = "read-progress";
    bar.setAttribute("aria-hidden", "true");
    document.body.appendChild(bar);
  }

  function updateProgress() {
    if (!bar) return;
    var rect = article.getBoundingClientRect();
    var total = rect.height - window.innerHeight;
    var passed = -rect.top;
    var ratio = total > 0 ? passed / total : 0;
    ratio = Math.max(0, Math.min(1, ratio));
    bar.style.transform = "scaleX(" + ratio + ")";
  }

  /* ---------- 6. 键盘快捷键：/ 聚焦搜索（不在搜索页则跳转） ---------- */
  document.addEventListener("keydown", function (e) {
    if (e.key === "/" && !/^(INPUT|TEXTAREA|SELECT)$/.test(document.activeElement.tagName)) {
      var input = document.getElementById("searchInput");
      if (input) {
        e.preventDefault();
        input.focus();
      } else if (!/\/search\/?$/.test(window.location.pathname)) {
        e.preventDefault();
        window.location.href = "/search/";
      }
    }
  });

  /* ---------- 7. 搜索页：空状态与建议词 ---------- */
  var searchResults = document.getElementById("searchResults");
  if (searchResults) {
    var searchInput = document.getElementById("searchInput");
    var searchHint = document.getElementById("searchHint");
    var searchEmpty = document.getElementById("searchEmpty");

    var syncSearchState = function () {
      var hasText = !!(searchInput && searchInput.value.trim());
      var hasHits = searchResults.children.length > 0;
      if (searchHint) searchHint.hidden = hasText || hasHits;
      if (searchEmpty) searchEmpty.hidden = !(hasText && !hasHits && searchInput && !searchInput.disabled);
    };

    new MutationObserver(syncSearchState).observe(searchResults, { childList: true });
    if (searchInput) searchInput.addEventListener("input", function () { setTimeout(syncSearchState, 260); });

    document.querySelectorAll(".search-try").forEach(function (btn) {
      btn.addEventListener("click", function () {
        if (!searchInput) return;
        searchInput.value = btn.getAttribute("data-q") || "";
        searchInput.focus();
        searchInput.dispatchEvent(new Event("input", { bubbles: true }));
      });
    });

    syncSearchState();
  }

  /* ---------- 8. 首屏直接显示（避免 JS 失效时空白） ---------- */
  window.addEventListener("load", function () {
    document.querySelectorAll(".reveal:not(.is-in)").forEach(function (el) {
      var top = el.getBoundingClientRect().top;
      if (top < window.innerHeight) el.classList.add("is-in");
    });
    updateProgress();
  });
})();
