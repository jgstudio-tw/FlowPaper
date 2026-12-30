'use strict';

const post = message => chrome.webview.postMessage(message);
const L = (key, argument = '') => (state.strings[key] ?? key).replace('%@', argument);
const $ = selector => document.querySelector(selector);
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');

let state = null;
let page = 'all';
let target = ''; // 空字串代表所有螢幕

const PAGES = [
  ['桌布', [['all', '所有桌布'], ['scenes', '內建場景'], ['videos', '我的影片']]],
  ['設定', [['playback', '播放與省電'], ['general', '一般']]],
];
const ICONS = {
  play: '<path d="M4 2.5v9l7.5-4.5z" fill="currentColor"/>',
  pause: '<path d="M3 2.5h3v9H3zM8 2.5h3v9H8z" fill="currentColor"/>',
  check: '<path d="M2.5 7.5l3 3 6-7" fill="none" stroke="currentColor" stroke-width="2"/>',
  plus: '<path d="M7 1.5v11M1.5 7h11" stroke="currentColor" stroke-width="1.6"/>',
  trash: '<path d="M2 3.5h10M5 3.5V2h4v1.5M3.2 3.5l.6 8.5h6.4l.6-8.5" fill="none" stroke="currentColor" stroke-width="1.2"/>',
};

/** 建立元素。子項目為字串時一律當純文字，檔名不會被當成 HTML。 */
function h(tag, props = {}, ...children) {
  const element = document.createElement(tag);
  for (const [key, value] of Object.entries(props)) {
    if (key.startsWith('on')) element.addEventListener(key.slice(2), value);
    else if (key in element) element[key] = value;
    else element.setAttribute(key, value);
  }
  element.append(...children.filter(child => child != null));
  return element;
}

function icon(name, size = 14) {
  const span = h('span', { style: 'display:grid', ariaHidden: 'true' });
  span.innerHTML = `<svg width="${size}" height="${size}" viewBox="0 0 14 14">${ICONS[name]}</svg>`;
  return span;
}

// MARK: 預覽。所有場景共用一個 WebGL context，再複製到各自的 2D canvas。

const shared = new SceneGL(document.createElement('canvas'));
let tickers = [];

function preview(wallpaper, playing) {
  if (wallpaper.startsWith('video:')) {
    const video = h('video', { className: 'preview', muted: true, loop: true, preload: 'auto', src: videoURL(wallpaper.slice(6)) });
    video.setPlaying = value => { if (value) video.play().catch(() => {}); else video.pause(); };
    if (playing) video.setPlaying(true);
    return video;
  }
  const canvas = h('canvas', { className: 'preview' });
  const context = canvas.getContext('2d', { alpha: false });
  const draw = time => {
    const scale = Math.min(devicePixelRatio, 1280 / Math.max(1, canvas.clientWidth));
    const width = Math.round(canvas.clientWidth * scale);
    const height = Math.round(canvas.clientHeight * scale);
    if (!width || !height || !shared.draw(wallpaper.slice(6), time, width, height)) return;
    if (canvas.width !== width) canvas.width = width;
    if (canvas.height !== height) canvas.height = height;
    context.drawImage(shared.canvas, 0, 0);
  };
  const ticker = new Ticker(draw);
  tickers.push(ticker);
  new ResizeObserver(() => draw(ticker.time)).observe(canvas);
  canvas.setPlaying = value => { ticker.playing = value; };
  if (playing) canvas.setPlaying(true);
  return canvas;
}

// MARK: 狀態

const nameOf = wallpaper => wallpaper.startsWith('scene:')
  ? L(SCENES.list.find(scene => scene.id === wallpaper.slice(6))?.name ?? '')
  : wallpaper.slice(6).replace(/\.[^.]+$/, '');
const wallpaperFor = display => state.settings.perDisplay[display] ?? state.settings.defaultWallpaper;
const isSelected = wallpaper => target
  ? wallpaperFor(target) === wallpaper
  : state.displays.some(display => wallpaperFor(display.id) === wallpaper);
const set = (key, value) => post({ type: 'set', key, value });

// MARK: 畫面

function card(wallpaper) {
  const image = preview(wallpaper, false);
  const selected = isSelected(wallpaper);
  return h('button', {
    className: selected ? 'card selected' : 'card', title: nameOf(wallpaper), ariaPressed: String(selected),
    onclick: () => post({ type: 'assign', wallpaper, display: target }),
    onmouseenter: () => image.setPlaying(!reducedMotion.matches),
    onmouseleave: () => image.setPlaying(false),
  }, image, h('div', { className: 'caption' }, nameOf(wallpaper)),
  selected ? h('div', { className: 'check' }, icon('check')) : null);
}

/** 依實際排列畫出每個螢幕，點選後就能單獨更換它的桌布。 */
function displayMap() {
  const { displays } = state;
  const left = Math.min(...displays.map(d => d.x)), top = Math.min(...displays.map(d => d.y));
  const width = Math.max(...displays.map(d => d.x + d.width)) - left;
  const height = Math.max(...displays.map(d => d.y + d.height)) - top;
  const percent = (value, total) => `${value / total * 100}%`;
  const choose = id => { target = id; render(); };
  const selected = displays.find(display => display.id === target);

  const screens = displays.map(display => {
    const wallpaper = wallpaperFor(display.id);
    const position = `left:${percent(display.x - left, width)};top:${percent(display.y - top, height)};`
      + `width:${percent(display.width, width)};height:${percent(display.height, height)}`;
    return h('button', {
      className: !target || display.id === target ? 'screen selected' : 'screen', style: position,
      title: `${display.name} (${display.width} × ${display.height})`, ariaPressed: String(display.id === target),
      onclick: () => choose(display.id),
    }, h('div', {}, preview(wallpaper, !state.pauseReason),
      h('div', { className: 'caption' }, h('b', {}, display.name), nameOf(wallpaper))));
  });
  return h('section', { className: 'displays' },
    h('div', { className: 'stage', style: `--ratio:${width / height}` }, ...screens),
    h('div', { className: 'target' },
      h('p', {}, h('b', {}, selected ? L('正在設定：%@', selected.name) : L('正在設定：%@', L('所有螢幕'))),
        L(selected ? '在下方選一張桌布，只會更換這個螢幕。' : '在下方選一張桌布，會套用到所有螢幕。點一下螢幕可以單獨設定。')),
      selected ? h('button', { className: 'plain', onclick: () => choose('') }, L('選取所有螢幕')) : null,
      selected ? h('button', {
        className: 'primary', onclick: () => post({ type: 'assign', wallpaper: wallpaperFor(target), display: '' }),
      }, L('全部螢幕都用這張')) : null));
}

function gallery(title, showsScenes, showsVideos) {
  const current = wallpaperFor(target || state.displays[0]?.id);
  const parts = [
    h('header', {}, h('h1', {}, L(title))),
    state.displays.length > 1 ? displayMap() : h('div', { className: 'hero' }, preview(current, !state.pauseReason),
      h('div', { className: 'caption' }, L('目前桌布'), h('b', {}, nameOf(current)))),
  ];
  if (showsScenes) {
    parts.push(h('h2', {}, L('內建場景')),
      h('div', { className: 'grid' }, ...SCENES.list.map(scene => card('scene:' + scene.id))));
  }
  if (showsVideos) {
    parts.push(h('h2', {}, L('我的影片')), h('div', { className: 'grid' },
      ...state.videos.map(file => h('div', { className: 'slot' }, card('video:' + file),
        h('button', {
          className: 'remove', title: L('移到資源回收筒'), ariaLabel: `${L('移到資源回收筒')}: ${file}`,
          onclick: () => post({ type: 'remove', file }),
        }, icon('trash')))),
      h('button', { className: 'card import', disabled: state.importing, onclick: () => post({ type: 'import', display: target }) },
        ...(state.importing
          ? [h('strong', {}, L('匯入中…'))]
          : [icon('plus', 20), h('strong', {}, L('匯入影片')), h('small', {}, L('MP4、WebM，可直接拖放'))]))));
  }
  return parts;
}

const row = (title, detail, ...controls) => h('label', { className: 'row' },
  h('div', {}, L(title), detail ? h('small', {}, L(detail)) : null), ...controls);
const toggle = (title, detail, value, change) => row(title, detail,
  h('input', { type: 'checkbox', className: 'switch', role: 'switch', checked: value, onchange: event => change(event.target.checked) }));
const choice = (title, key, options) => {
  const select = h('select', { onchange: event => set(key, options[event.target.selectedIndex][0]) },
    ...options.map(([, label]) => h('option', {}, L(label))));
  select.selectedIndex = options.findIndex(([value]) => value === state.settings[key]);
  return row(title, null, select);
};
const group = (title, ...rows) => [h('h2', {}, L(title)), h('div', { className: 'group' }, ...rows)];

function playback() {
  const s = state.settings;
  return [
    h('header', {}, h('h1', {}, L('播放與省電'))),
    ...group('影片',
      choice('顯示方式', 'scaling', [['fill', '填滿螢幕'], ['fit', '完整顯示'], ['stretch', '延展']]),
      toggle('播放聲音', null, !s.isMuted, value => set('isMuted', !value)),
      row('音量', null, h('input', {
        type: 'range', min: 0, max: 1, step: 0.01, value: s.volume, disabled: s.isMuted,
        onchange: event => set('volume', event.target.valueAsNumber),
      }))),
    ...group('內建場景',
      choice('更新率', 'framesPerSecond', [[30, '30 fps'], [60, '60 fps']]),
      toggle('原生解析度', '畫面更銳利，但比較耗電。', s.highResolutionScenes, value => set('highResolutionScenes', value))),
    ...group('自動暫停',
      toggle('使用電池時', '沒接電源時顯示靜止畫面。', s.pauseOnBattery, value => set('pauseOnBattery', value)),
      toggle('省電模式時', null, s.pauseInLowPowerMode, value => set('pauseInLowPowerMode', value))),
    h('p', { className: 'note' }, L('桌面被視窗完全遮住、螢幕關閉或鎖定時，一律自動暫停。')),
  ];
}

function general() {
  return [
    h('header', {}, h('h1', {}, L('一般'))),
    ...group('開機啟動', toggle('登入 Windows 時自動啟動',
      state.autostart ? '已啟用，下次登入 Windows 時會自動執行。' : '未啟用，需要手動打開。',
      state.autostart, value => post({ type: 'autostart', value }))),
    ...group('關於',
      row('版本', null, h('output', {}, state.version)),
      h('div', { className: 'row' }, h('button', { className: 'plain', onclick: () => post({ type: 'openFolder' }) },
        L('在檔案總管中顯示影片資料夾')))),
  ];
}

const VIEWS = {
  all: () => gallery('所有桌布', true, true),
  scenes: () => gallery('內建場景', true, false),
  videos: () => gallery('我的影片', false, true),
  playback, general,
};

const CONTROLS = 'button, select, input';

function render() {
  const focused = [...document.querySelectorAll(CONTROLS)].indexOf(document.activeElement);
  for (const ticker of tickers) ticker.playing = false;
  tickers = [];
  if (!state.displays.some(display => display.id === target)) target = '';
  document.documentElement.lang = state.language;

  $('#menu').replaceChildren(...PAGES.flatMap(([title, items]) => [h('h3', {}, L(title)),
    ...items.map(([id, label]) => {
      const button = h('button', { onclick: () => { page = id; $('main').scrollTop = 0; render(); } }, L(label));
      if (id === page) button.setAttribute('aria-current', 'page');
      return button;
    })]));

  const label = L(state.userPaused ? '繼續播放' : '暫停播放');
  $('#status').replaceChildren(
    h('i', { className: state.pauseReason ? 'paused' : '' }),
    h('span', {}, L(state.pauseReason ?? '播放中')),
    h('button', { title: label, ariaLabel: label, onclick: () => post({ type: 'togglePause' }) },
      icon(state.userPaused ? 'play' : 'pause')));

  const main = $('main');
  const scroll = main.scrollTop;
  main.replaceChildren(...VIEWS[page]());
  main.scrollTop = scroll;
  // 重畫後把鍵盤焦點放回原本的位置
  if (focused >= 0) document.querySelectorAll(CONTROLS)[focused]?.focus({ preventScroll: true });
}

// MARK: 拖放。只有檔案本身會交給主程式，由它讀取路徑並複製。

let dragDepth = 0;
const showDrop = visible => { $('#drop').hidden = !visible; $('#drop').textContent = L('放開以匯入影片'); };
addEventListener('dragenter', event => { event.preventDefault(); dragDepth++; showDrop(true); });
addEventListener('dragleave', () => { if (--dragDepth <= 0) { dragDepth = 0; showDrop(false); } });
addEventListener('dragover', event => event.preventDefault());
addEventListener('drop', event => {
  event.preventDefault();
  dragDepth = 0;
  showDrop(false);
  const files = [...event.dataTransfer.files];
  if (files.length) chrome.webview.postMessageWithAdditionalObjects({ type: 'drop', display: target }, files);
});

/** 匯入前確認這支影片真的能解碼。 */
function validate({ file, token }) {
  const video = document.createElement('video');
  const finish = ok => {
    clearTimeout(timer);
    video.onloadeddata = video.onerror = null;
    video.removeAttribute('src');
    video.load();
    post({ type: 'validated', token, ok });
  };
  const timer = setTimeout(() => finish(false), 15000);
  video.muted = true;
  video.preload = 'auto';
  video.onloadeddata = () => finish(video.videoWidth > 0);
  video.onerror = () => finish(false);
  video.src = videoURL(file);
}

chrome.webview.addEventListener('message', ({ data }) => {
  if (data.type === 'state') {
    // 內容沒變就不重畫，避免打斷預覽與正在操作的控制項
    const changed = JSON.stringify(data) !== JSON.stringify(state);
    state = data;
    if (changed) render();
  } else if (data.type === 'validate') {
    validate(data);
  } else if (data.type === 'error') {
    const dialog = $('dialog');
    dialog.querySelector('h2').textContent = L('發生問題');
    dialog.querySelector('p').textContent = data.message;
    dialog.querySelector('button').textContent = L('好');
    dialog.querySelector('button').onclick = () => dialog.close();
    if (!dialog.open) dialog.showModal();
  }
});
post({ type: 'ready' });
