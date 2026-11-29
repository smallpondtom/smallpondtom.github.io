/* Small, dependency-free helpers for the site:
   1. light/dark toggle (remembers your choice)
   2. mobile menu
   3. copy-to-clipboard buttons (email, BibTeX)
   4. language button (remembers English / 日本語)                            */
(function () {
  "use strict";

  var root = document.documentElement;

  /* 1. Theme toggle -------------------------------------------------------- */
  function currentTheme() {
    var set = root.getAttribute("data-theme");
    if (set) return set;
    return window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
  }
  document.querySelectorAll(".theme-toggle").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var next = currentTheme() === "dark" ? "light" : "dark";
      root.setAttribute("data-theme", next);
      try { localStorage.setItem("theme", next); } catch (e) {}
    });
  });

  /* 2. Mobile menu --------------------------------------------------------- */
  var toggle = document.querySelector(".nav-toggle");
  var menu = document.getElementById("nav-menu");
  if (toggle && menu) {
    function setOpen(open) {
      toggle.setAttribute("aria-expanded", String(open));
      toggle.setAttribute("aria-label", open ? toggle.dataset.labelClose : toggle.dataset.labelOpen);
      menu.classList.toggle("is-open", open);
    }
    toggle.addEventListener("click", function () {
      setOpen(toggle.getAttribute("aria-expanded") !== "true");
    });
    menu.querySelectorAll("a").forEach(function (a) {
      a.addEventListener("click", function () { setOpen(false); });
    });
    document.addEventListener("keydown", function (e) {
      if (e.key === "Escape") setOpen(false);
    });
  }

  /* 3. Copy buttons -------------------------------------------------------- *
   *   <button class="copy-btn" data-copy="text to copy">
   *   <button class="copy-btn" data-copy-target="#element-id">               */
  var status = document.getElementById("copy-status");
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolve, reject) {
      var ta = document.createElement("textarea");
      ta.value = text; ta.setAttribute("readonly", "");
      ta.style.position = "fixed"; ta.style.opacity = "0";
      document.body.appendChild(ta); ta.select();
      try { document.execCommand("copy") ? resolve() : reject(); } catch (e) { reject(e); }
      document.body.removeChild(ta);
    });
  }
  document.querySelectorAll(".copy-btn").forEach(function (btn) {
    btn.addEventListener("click", function () {
      var text = btn.getAttribute("data-copy");
      var target = btn.getAttribute("data-copy-target");
      if (!text && target) {
        var el = document.querySelector(target);
        text = el ? el.innerText : "";
      }
      if (!text) return;
      copyText(text).then(function () {
        btn.classList.add("is-copied");
        if (status) status.textContent = status.dataset.copied || "Copied";
        setTimeout(function () {
          btn.classList.remove("is-copied");
          if (status) status.textContent = "";
        }, 1800);
      });
    });
  });

  /* 4. Language button ----------------------------------------------------- *
   *   Remember the choice so the site opens in that language next time
   *   (see the small script in _includes/head.html).                          */
  document.querySelectorAll(".lang-toggle").forEach(function (a) {
    a.addEventListener("click", function () {
      try { localStorage.setItem("lang", a.getAttribute("data-lang")); } catch (e) {}
    });
  });
})();
