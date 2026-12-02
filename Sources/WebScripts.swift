import Foundation

/// JavaScript that is injected into the YouTube web page (`WKUserScript`).
enum WebScripts {

    /// Keeps the page believing it is visible so audio/video playback is not
    /// paused when the app goes to the background. Requires the `audio`
    /// background mode (see `Info.plist`) and an active playback audio session
    /// (see `AppDelegate`).
    static let keepAlive = #"""
    (function () {
      try {
        Object.defineProperty(document, "hidden", {
          configurable: true,
          get: function () { return false; }
        });
        Object.defineProperty(document, "visibilityState", {
          configurable: true,
          get: function () { return "visible"; }
        });
        var swallow = function (event) { event.stopImmediatePropagation(); };
        document.addEventListener("visibilitychange", swallow, true);
        document.addEventListener("webkitvisibilitychange", swallow, true);
        window.addEventListener("pagehide", swallow, true);
        window.addEventListener("blur", swallow, true);
      } catch (e) {}
    })();
    """#

    /// Hides YouTube ad slots (banners, promoted items) and tries to skip
    /// in-stream ads. Best effort only: YouTube changes its markup often.
    static let adBlock = #"""
    (function () {
      if (window.__ytlAdCleanupInstalled) { return; }
      window.__ytlAdCleanupInstalled = true;
      try {
        var style = document.createElement("style");
        style.textContent = [
          "ytm-promoted-sparkles-web-renderer, ytm-promoted-video-renderer,",
          "ytm-companion-slot, #masthead-ad, .ytp-ad-overlay-container,",
          ".ytp-ad-progress-list, .ytp-ad-image-overlay,",
          ".ytp-ad-text-overlay { display: none !important; }"
        ].join(" ");
        (document.head || document.documentElement).appendChild(style);
      } catch (e) {}
      var skip = function () {
        try {
          var player = document.querySelector(".html5-video-player");
          var video = document.querySelector("video");
          if (!player || !video) { return; }
          var isAd = player.classList.contains("ad-showing") ||
                     player.classList.contains("ad-interrupting");
          if (!isAd) { return; }
          var buttons = player.querySelectorAll(
            ".ytp-ad-skip-button, .ytp-ad-skip-button-modern, .ytp-skip-ad-button"
          );
          for (var i = 0; i < buttons.length; i += 1) {
            try { buttons[i].click(); } catch (e) {}
          }
          if (isFinite(video.duration) && video.duration > 0 &&
              video.currentTime < video.duration - 0.5) {
            try { video.currentTime = video.duration; } catch (e) {}
          }
        } catch (e) {}
      };
      setInterval(skip, 750);
      skip();
    })();
    """#

    /// Dismisses the "Before you continue" / cookie consent dialog when it
    /// appears. Harmless when the page shows no such dialog.
    static let consentDismiss = #"""
    (function () {
      var attempts = 0;
      var selectors = [
        "button[aria-label*='Принять']",
        "button[aria-label*='Accept']",
        "button[aria-label*='Agree']",
        "button[aria-label*='I agree']",
        "tp-yt-paper-button[aria-label*='Accept']",
        "ytd-button-renderer button[aria-label*='Accept']"
      ];
      var timer = setInterval(function () {
        attempts += 1;
        try {
          for (var i = 0; i < selectors.length; i += 1) {
            var button = document.querySelector(selectors[i]);
            if (button) {
              try { button.click(); } catch (e) {}
              clearInterval(timer);
              return;
            }
          }
        } catch (e) {}
        if (attempts >= 8) { clearInterval(timer); }
      }, 1000);
    })();
    """#
}
