"use strict";
(() => {
  const mediaBase = "../../../self_mods/dist/addons/tome-magecraft-0.10.0/review/";
  const clips = {
    combat: {file: "combat.mp4", kicker: "01 / COMBAT", title: "戰鬥術式", description: "觀察施術與命中後的戰鬥表現，把配方描述對照實際遊戲。"},
    fields: {file: "fields.mp4", kicker: "02 / FIELDS", title: "結界展開", description: "檢視結界在地圖上的呈現，觀察範圍與角色之間的關係。"},
    warning: {file: "warning.mp4", kicker: "03 / WARNING", title: "危險預警", description: "查看戰鬥中的預警提示，判斷是否能清楚辨識並及時反應。"},
    chant: {file: "chant.mp4", kicker: "04 / CHANT", title: "詠唱與中斷", description: "觀看延遲施術與中斷的展示，檢視詠唱節奏及遊戲訊息是否清楚。"}
  };
  const player = document.getElementById("player");
  const speed = document.getElementById("speed");
  const status = document.getElementById("player-status");
  const fullscreen = document.getElementById("fullscreen");
  const buttons = [...document.querySelectorAll("[data-clip]")];
  let current = "combat";

  function selectClip(key) {
    const clip = clips[key];
    if (!clip || key === current) return;
    current = key;
    player.pause();
    player.src = mediaBase + clip.file;
    player.load();
    player.setAttribute("aria-label", clip.title + "：真引擎錄影");
    document.getElementById("clip-kicker").textContent = clip.kicker;
    document.getElementById("clip-title").textContent = clip.title;
    document.getElementById("clip-description").textContent = clip.description;
    document.getElementById("source-link").href = mediaBase + clip.file;
    buttons.forEach(button => button.setAttribute("aria-pressed", String(button.dataset.clip === key)));
    status.textContent = "已切換至「" + clip.title + "」，按播放器的播放鍵開始。";
  }
  buttons.forEach(button => button.addEventListener("click", () => selectClip(button.dataset.clip)));
  speed.addEventListener("change", () => { player.playbackRate = Number(speed.value); });
  player.addEventListener("loadedmetadata", () => { player.playbackRate = Number(speed.value); });
  player.addEventListener("play", () => { status.textContent = ""; });
  player.addEventListener("error", () => { status.textContent = "影片無法載入，請試試「開啟原始影片」，或確認本機展示服務仍在運行。"; });
  fullscreen.addEventListener("click", async () => {
    try {
      if (document.fullscreenElement && document.exitFullscreen) await document.exitFullscreen();
      else if (player.requestFullscreen) await player.requestFullscreen();
      else if (player.webkitEnterFullscreen) player.webkitEnterFullscreen();
      else status.textContent = "此瀏覽器不支援此全螢幕操作，請使用播放器內建的全螢幕按鈕。";
    } catch (_) {
      status.textContent = "無法切換全螢幕，請使用播放器內建的全螢幕按鈕。";
    }
  });
})();
