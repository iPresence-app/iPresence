(function () {
  // Subtle nav divider on scroll
  const navWrap = document.querySelector(".nav-wrap");
  const onScroll = () => navWrap.classList.toggle("scrolled", window.scrollY > 8);
  window.addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  // Light-first theme toggle
  const themeToggle = document.getElementById("theme-toggle");
  if (localStorage.getItem("ipresence-theme") === "dark") {
    document.documentElement.setAttribute("data-theme", "dark");
  }
  themeToggle.addEventListener("click", () => {
    const isDark = document.documentElement.getAttribute("data-theme") === "dark";
    if (isDark) {
      document.documentElement.removeAttribute("data-theme");
      localStorage.setItem("ipresence-theme", "light");
    } else {
      document.documentElement.setAttribute("data-theme", "dark");
      localStorage.setItem("ipresence-theme", "dark");
    }
  });

  // Graphic album-sleeve SVGs (no generic gradient + music note placeholder)
  const tracks = [
    {
      title: "Blinding Lights",
      artist: "The Weeknd",
      album: "After Hours",
      total: 200,
      elapsed: 84,
      art: `<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><rect width="120" height="120" fill="#141114"/><circle cx="60" cy="54" r="34" fill="#9f1d28"/><rect y="84" width="120" height="36" fill="#1c0d10"/><circle cx="60" cy="54" r="14" fill="#141114"/></svg>`
    },
    {
      title: "Nights",
      artist: "Frank Ocean",
      album: "Blonde",
      total: 307,
      elapsed: 146,
      art: `<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><rect width="120" height="120" fill="#f2f3f0"/><rect x="18" y="18" width="84" height="84" fill="#1a1d1f"/><circle cx="60" cy="60" r="24" fill="#7cb587"/><rect x="58" y="18" width="4" height="84" fill="#f2f3f0"/></svg>`
    },
    {
      title: "Still Rollin",
      artist: "Shubh",
      album: "Still Rollin",
      total: 175,
      elapsed: 52,
      art: `<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><rect width="120" height="120" fill="#1e242b"/><path d="M0 78 L120 42 L120 120 L0 120 Z" fill="#2f3944"/><circle cx="34" cy="36" r="11" fill="#d9dfe6"/></svg>`
    },
    {
      title: "RATHER LIE",
      artist: "Playboi Carti",
      album: "MUSIC",
      total: 209,
      elapsed: 112,
      art: `<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><rect width="120" height="120" fill="#f6f6f6"/><rect x="16" y="48" width="88" height="24" fill="#111111"/><text x="60" y="65" text-anchor="middle" font-family="Helvetica,Arial,sans-serif" font-weight="800" font-size="14" letter-spacing="2" fill="#ffffff">MUSIC</text></svg>`
    }
  ];

  let trackIndex = 0;
  let mode = "artist";
  let elapsed = tracks[0].elapsed;

  const cardMain = document.getElementById("card-main");
  const nextTrackBtn = document.getElementById("next-track");
  const albumArt = document.getElementById("album-art");
  const syncArts = document.querySelectorAll(".sync-art");
  const trackTitle = document.getElementById("track-title");
  const trackArtist = document.getElementById("track-artist");
  const trackAlbum = document.getElementById("track-album");
  const timeElapsed = document.getElementById("time-elapsed");
  const timeTotal = document.getElementById("time-total");
  const progressFill = document.getElementById("progress-fill");
  const previewHeader = document.getElementById("preview-header");
  const previewMember = document.getElementById("preview-member");
  const previewDm = document.getElementById("preview-dm");
  const segButtons = document.querySelectorAll(".seg-btn");

  function fmt(sec) {
    const s = Math.max(0, Math.floor(sec));
    return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
  }

  function displayLabel(track) {
    if (mode === "title") return track.title;
    if (mode === "apple") return "Apple Music";
    return track.artist;
  }

  function renderProgress() {
    const t = tracks[trackIndex];
    const pct = Math.min(100, (elapsed / t.total) * 100);
    timeElapsed.textContent = fmt(elapsed);
    timeTotal.textContent = fmt(t.total);
    progressFill.style.width = `${pct}%`;
  }

  function renderTrack() {
    const t = tracks[trackIndex];
    const label = displayLabel(t);
    albumArt.innerHTML = t.art;
    syncArts.forEach((el) => { el.innerHTML = t.art; });
    trackTitle.textContent = t.title;
    trackArtist.textContent = t.artist;
    trackAlbum.textContent = t.album;
    previewHeader.textContent = label;
    previewMember.textContent = label;
    previewDm.textContent = label;
    renderProgress();
  }

  setInterval(() => {
    const t = tracks[trackIndex];
    elapsed = elapsed + 1 >= t.total ? 0 : elapsed + 1;
    renderProgress();
  }, 1000);

  nextTrackBtn.addEventListener("click", () => {
    nextTrackBtn.classList.remove("spinning");
    void nextTrackBtn.offsetWidth;
    nextTrackBtn.classList.add("spinning");
    cardMain.classList.add("swapping");
    setTimeout(() => {
      trackIndex = (trackIndex + 1) % tracks.length;
      elapsed = tracks[trackIndex].elapsed;
      renderTrack();
      cardMain.classList.remove("swapping");
    }, 160);
  });

  segButtons.forEach((btn) => {
    btn.addEventListener("click", () => {
      mode = btn.dataset.mode;
      segButtons.forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      renderTrack();
    });
  });

  renderTrack();

  // Gentle scroll reveals
  const observer = new IntersectionObserver(
    (entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add("visible");
          observer.unobserve(entry.target);
        }
      });
    },
    { threshold: 0.12 }
  );
  document.querySelectorAll(".reveal").forEach((el) => observer.observe(el));

  // Install tabs
  const tabs = document.querySelectorAll(".tab");
  const tabContent = document.getElementById("tab-content");
  const installSteps = {
    sidestore: [
      'Download <code>iPresence.ipa</code> from <a href="https://github.com/iPresence-app/iPresence/releases/latest" target="_blank" rel="noopener">GitHub Releases</a>.',
      "Open SideStore or AltStore, go to My Apps, and tap <strong>+</strong>.",
      "Choose <code>iPresence.ipa</code> to install it.",
      "Open iPresence and walk through the setup screens (Apple Music, Discord, optional scrobbling)."
    ],
    sideloadly: [
      'Download <code>iPresence.ipa</code> from <a href="https://github.com/iPresence-app/iPresence/releases/latest" target="_blank" rel="noopener">GitHub Releases</a> on your Mac or PC.',
      "Plug in your iPhone or iPad and open Sideloadly.",
      "Drop <code>iPresence.ipa</code> in, enter your Apple ID, and click <strong>Start</strong>.",
      "Trust the profile in Settings &rarr; General &rarr; VPN &amp; Device Management, then open iPresence."
    ],
    trollstore: [
      'Download <code>iPresence.ipa</code> from <a href="https://github.com/iPresence-app/iPresence/releases/latest" target="_blank" rel="noopener">GitHub Releases</a>.',
      "Import <code>iPresence.ipa</code> into TrollStore or LiveContainer.",
      "Wait for the install to finish (no 7-day refresh needed on TrollStore).",
      "Open iPresence and complete the setup screens."
    ]
  };

  tabs.forEach((tab) => {
    tab.addEventListener("click", () => {
      const steps = installSteps[tab.dataset.tab];
      if (!steps) return;
      tabs.forEach((t) => {
        t.classList.remove("active");
        t.setAttribute("aria-selected", "false");
      });
      tab.classList.add("active");
      tab.setAttribute("aria-selected", "true");
      tabContent.innerHTML = `<ol class="steps">${steps.map((s) => `<li>${s}</li>`).join("")}</ol>`;
    });
  });

  // Live GitHub Releases download link
  const downloadBtn = document.getElementById("download-btn");
  const navDownload = document.getElementById("nav-download");
  const releaseMeta = document.getElementById("release-meta");

  fetch("https://api.github.com/repos/iPresence-app/iPresence/releases/latest", {
    headers: { Accept: "application/vnd.github+json" }
  })
    .then((res) => (res.ok ? res.json() : null))
    .then((data) => {
      if (!data || !data.tag_name) return;
      const ipaAsset = Array.isArray(data.assets)
        ? data.assets.find((a) => a.name && a.name.toLowerCase().endsWith(".ipa"))
        : null;
      const url = ipaAsset?.browser_download_url || data.html_url;
      if (url) {
        downloadBtn.href = url;
        navDownload.href = url;
      }
      downloadBtn.textContent = `Download ${data.tag_name}`;
      if (ipaAsset) {
        const sizeMB = (ipaAsset.size / (1024 * 1024)).toFixed(1);
        releaseMeta.textContent = `${data.tag_name} (${sizeMB} MB) · iOS & iPadOS 15+ · Open source`;
      }
    })
    .catch(() => {});
})();