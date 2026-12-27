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

  // 8 popular tracks with verified Apple Music/iTunes 600x600 artwork
  const tracks = [
    {
      title: "Blinding Lights",
      artist: "The Weeknd",
      album: "After Hours (Deluxe)",
      total: 200,
      start: 84,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music125/v4/03/e1/67/03e167d6-ee05-eb32-55e9-c5040f55a8bf/20UMGIM21166.rgb.jpg/600x600bb.jpg"
    },
    {
      title: "Espresso",
      artist: "Sabrina Carpenter",
      album: "Short n' Sweet",
      total: 175,
      start: 0,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music221/v4/a1/1c/ca/a11ccab6-7d4c-e041-d028-998bcebeb709/24UMGIM61704.rgb.jpg/600x600bb.jpg"
    },
    {
      title: "BIRDS OF A FEATHER",
      artist: "Billie Eilish",
      album: "HIT ME HARD AND SOFT",
      total: 210,
      start: 0,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music211/v4/92/9f/69/929f69f1-9977-3a44-d674-11f70c852d1b/24UMGIM36186.rgb.jpg/600x600bb.jpg"
    },
    {
      title: "Levitating",
      artist: "Dua Lipa",
      album: "Future Nostalgia",
      total: 204,
      start: 0,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music116/v4/6c/11/d6/6c11d681-aa3a-d59e-4c2e-f77e181026ab/190295092665.jpg/600x600bb.jpg"
    },
    {
      title: "As It Was",
      artist: "Harry Styles",
      album: "Harry's House",
      total: 167,
      start: 0,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music126/v4/2a/19/fb/2a19fb85-2f70-9e44-f2a9-82abe679b88e/886449990061.jpg/600x600bb.jpg"
    },
    {
      title: "Starboy (feat. Daft Punk)",
      artist: "The Weeknd",
      album: "Starboy",
      total: 230,
      start: 0,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music115/v4/b5/92/bb/b592bb72-52e3-e756-9b26-9f56d08f47ab/16UMGIM67864.rgb.jpg/600x600bb.jpg"
    },
    {
      title: "Good Luck, Babe!",
      artist: "Chappell Roan",
      album: "Good Luck, Babe! - Single",
      total: 218,
      start: 0,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music221/v4/29/a7/c4/29a7c478-351d-25eb-a116-3e68118cdab8/24UMGIM31246.rgb.jpg/600x600bb.jpg"
    },
    {
      title: "Sunflower",
      artist: "Post Malone & Swae Lee",
      album: "Spider-Man: Into the Spider-Verse",
      total: 158,
      start: 0,
      artwork: "https://is1-ssl.mzstatic.com/image/thumb/Music125/v4/4b/30/2c/4b302cb6-7a14-5464-4e97-0577e9d0be49/18UMGIM82277.rgb.jpg/600x600bb.jpg"
    }
  ];

  // Preload all album artworks so transitions feel instant
  tracks.forEach((t) => {
    const img = new Image();
    img.src = t.artwork;
  });

  let trackIndex = 0;
  let mode = "artist";
  let elapsed = tracks[0].start;
  let swapping = false;
  let secondsOnTrack = 0;
  const AUTO_SWITCH_SECONDS = 5;

  const cardMain = document.getElementById("card-main");
  const miniCards = document.querySelectorAll(".dc-mini");
  const nextTrackBtn = document.getElementById("next-track");
  const albumArt = document.getElementById("album-art");
  const dmArt = document.getElementById("dm-art");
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
    const m = Math.floor(s / 60);
    const r = s % 60;
    return `${String(m).padStart(2, "0")}:${String(r).padStart(2, "0")}`;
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
    albumArt.src = t.artwork;
    albumArt.alt = `${t.album} cover art`;
    dmArt.src = t.artwork;
    dmArt.alt = `${t.album} cover art`;
    trackTitle.textContent = t.title;
    trackArtist.textContent = t.artist;
    trackAlbum.textContent = t.album;
    previewHeader.textContent = label;
    previewMember.textContent = label;
    previewDm.textContent = label;
    renderProgress();
  }

  function goToNextTrack(spinIcon) {
    if (swapping) return;
    swapping = true;
    if (spinIcon) {
      nextTrackBtn.classList.remove("spinning");
      void nextTrackBtn.offsetWidth;
      nextTrackBtn.classList.add("spinning");
    }
    cardMain.classList.add("swapping");
    miniCards.forEach((c) => c.classList.add("swapping"));

    setTimeout(() => {
      trackIndex = (trackIndex + 1) % tracks.length;
      const next = tracks[trackIndex];
      elapsed = next.start > 0 ? next.start : Math.floor(next.total * 0.28);
      secondsOnTrack = 0;
      renderTrack();
      cardMain.classList.remove("swapping");
      miniCards.forEach((c) => c.classList.remove("swapping"));
      swapping = false;
    }, 220);
  }

  // Tick every second; smoothly switch to the next song after 5 seconds or when it ends
  setInterval(() => {
    if (swapping) return;
    const t = tracks[trackIndex];
    secondsOnTrack += 1;
    if (elapsed + 1 >= t.total || secondsOnTrack >= AUTO_SWITCH_SECONDS) {
      goToNextTrack(false);
    } else {
      elapsed += 1;
      renderProgress();
    }
  }, 1000);

  nextTrackBtn.addEventListener("click", () => goToNextTrack(true));

  segButtons.forEach((btn) => {
    btn.addEventListener("click", () => {
      mode = btn.dataset.mode;
      segButtons.forEach((b) => b.classList.remove("active"));
      btn.classList.add("active");
      renderTrack();
    });
  });

  renderTrack();

  // Staggered scroll reveal animations
  const revealEls = document.querySelectorAll(".reveal");
  const observer = new IntersectionObserver(
    (entries) => {
      entries.forEach((entry, idx) => {
        if (entry.isIntersecting) {
          const el = entry.target;
          if (el.classList.contains("feat-row")) {
            el.style.transitionDelay = `${Math.min(idx * 45, 220)}ms`;
          }
          el.classList.add("visible");
          observer.unobserve(el);
        }
      });
    },
    { threshold: 0.1 }
  );
  revealEls.forEach((el) => observer.observe(el));

  // Smooth FAQ accordion
  const faqItems = document.querySelectorAll(".faq-item");
  faqItems.forEach((item) => {
    const trigger = item.querySelector(".faq-trigger");
    trigger.addEventListener("click", () => {
      const isOpen = item.classList.contains("open");
      item.classList.toggle("open", !isOpen);
      trigger.setAttribute("aria-expanded", String(!isOpen));
    });
  });

  // Install tabs with smooth swap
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
      tabContent.classList.add("swapping");
      setTimeout(() => {
        tabContent.innerHTML = `<ol class="steps">${steps.map((s) => `<li>${s}</li>`).join("")}</ol>`;
        tabContent.classList.remove("swapping");
      }, 150);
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