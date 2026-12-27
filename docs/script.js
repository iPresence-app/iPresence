(function () {
  // Interactive presence mode preview
  const previewHeader = document.getElementById("preview-header");
  const previewMember = document.getElementById("preview-member");
  const chips = document.querySelectorAll(".chip");
  const modes = {
    artist: { header: "LISTENING TO THE WEEKND", member: "The Weeknd" },
    title: { header: "LISTENING TO BLINDING LIGHTS", member: "Blinding Lights" },
    apple: { header: "LISTENING TO APPLE MUSIC", member: "Apple Music" }
  };

  chips.forEach((chip) => {
    chip.addEventListener("click", () => {
      const mode = modes[chip.dataset.mode];
      if (!mode) return;
      chips.forEach((c) => c.classList.remove("active"));
      chip.classList.add("active");
      previewHeader.textContent = mode.header;
      previewMember.textContent = mode.member;
    });
  });

  // Install guide tabs
  const tabs = document.querySelectorAll(".tab");
  const tabContent = document.getElementById("tab-content");
  const installSteps = {
    sidestore: [
      'Download the latest <code>iPresence.ipa</code> from <a href="https://github.com/iPresence-app/iPresence/releases/latest" target="_blank" rel="noopener">GitHub Releases</a>.',
      "Open <strong>SideStore</strong> or <strong>AltStore</strong>, go to <strong>My Apps</strong>, and tap <strong>+</strong>.",
      "Select <code>iPresence.ipa</code> and wait for it to install.",
      "Open <strong>iPresence</strong> and follow the guided onboarding (Apple Music → Discord → optional scrobbling)."
    ],
    sideloadly: [
      'Download <code>iPresence.ipa</code> from <a href="https://github.com/iPresence-app/iPresence/releases/latest" target="_blank" rel="noopener">GitHub Releases</a> onto your Mac or PC.',
      "Connect your iPhone or iPad via USB and open <strong>Sideloadly</strong>.",
      "Drag <code>iPresence.ipa</code> into Sideloadly, enter your Apple ID, and click <strong>Start</strong>.",
      "Trust the developer profile in <strong>Settings → General → VPN &amp; Device Management</strong>, then open <strong>iPresence</strong>."
    ],
    trollstore: [
      'Download the latest <code>iPresence.ipa</code> from <a href="https://github.com/iPresence-app/iPresence/releases/latest" target="_blank" rel="noopener">GitHub Releases</a>.',
      "Share or import <code>iPresence.ipa</code> into <strong>TrollStore</strong> or <strong>LiveContainer</strong>.",
      "Wait a moment for installation to finish (no 7-day refresh needed on TrollStore).",
      "Open <strong>iPresence</strong> and follow the quick first-boot onboarding."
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

  // Fetch latest GitHub Release so Download IPA always stays up to date
  const downloadBtn = document.getElementById("download-btn");
  const versionBadge = document.getElementById("version-badge");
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

      versionBadge.textContent = `${data.tag_name} · iOS & iPadOS 15+ · Free & Open Source`;
      downloadBtn.textContent = `Download IPA (${data.tag_name})`;
      if (ipaAsset && ipaAsset.browser_download_url) {
        downloadBtn.href = ipaAsset.browser_download_url;
        const sizeMB = (ipaAsset.size / (1024 * 1024)).toFixed(1);
        releaseMeta.textContent = `Latest release: ${ipaAsset.name} (${sizeMB} MB) · Universal iOS & iPadOS 15+`;
      } else if (data.html_url) {
        downloadBtn.href = data.html_url;
      }
    })
    .catch(() => {
      // Keep fallback link to releases/latest silently
    });
})();