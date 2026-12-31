const panel = document.getElementById('panel'), app = document.getElementById('app')
let state = { locale: {} }, busy = false, ed = null
const t = k => state.locale[k] || k
const post = (name, data = {}) => fetch(`https://${GetParentResourceName()}/${name}`, {
  method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data)
}).then(r => r.json()).catch(() => ({}))
const clone = o => JSON.parse(JSON.stringify(o))
// Lua sends empty tables as objects, so make sure the lists are arrays.
const norm = a => { a = clone(a); if (!Array.isArray(a.tattoos)) a.tattoos = []; return a }

// Builds an element. Keys with a dash (aria-label, data-x) are attributes, the rest are properties.
function el(tag, props = {}, ...kids) {
  const node = document.createElement(tag)
  for (const [k, v] of Object.entries(props)) { if (k.includes('-')) node.setAttribute(k, v); else node[k] = v }
  node.append(...kids.filter(k => k !== null && k !== undefined && k !== false))
  return node
}
// One create, play, delete or purchase at a time, so double clicks do nothing.
async function once(name, data) {
  if (busy) return
  busy = true
  try { return await post(name, data) } finally { busy = false }
}

// Icons ------------------------------------------------------------------------------------------
// Simple 24x24 line icons, built with createElementNS (no markup strings, no emoji).
const NS = 'http://www.w3.org/2000/svg'
const ICONS = {
  user: ['M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2', 'M12 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8z'],
  body: ['M12 7a2 2 0 1 0 0-4 2 2 0 0 0 0 4z', 'M12 9v6', 'M7 11l5-2 5 2', 'M9.5 21l2.5-6 2.5 6'],
  heritage: ['M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2', 'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8z', 'M23 21v-2a4 4 0 0 0-3-3.9', 'M16 3.1a4 4 0 0 1 0 7.8'],
  face: ['M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20z', 'M8 14s1.5 2 4 2 4-2 4-2', 'M9 9h.01', 'M15 9h.01'],
  hair: ['M6 9a3 3 0 1 0 0-6 3 3 0 0 0 0 6z', 'M6 21a3 3 0 1 0 0-6 3 3 0 0 0 0 6z', 'M20 4L8.1 15.9', 'M14.5 14.5L20 20', 'M8.1 8.1L12 12'],
  makeup: ['M12 22a10 10 0 1 1 10-10c0 2-2 3-4 3h-2a2 2 0 0 0-1 3.7c.5.5.3 1.3-.2 1.7-.9.5-1.8.6-2.8.6z', 'M7.5 11h.01', 'M10 7h.01', 'M15 7h.01'],
  clothes: ['M20.4 3.5L16 2a4 4 0 0 1-8 0L3.6 3.5a2 2 0 0 0-1.3 2.2l.6 3.5a1 1 0 0 0 1 .8H6v10a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V10h2.2a1 1 0 0 0 1-.8l.6-3.5a2 2 0 0 0-1.4-2.2z'],
  accessories: ['M6 16a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z', 'M18 16a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z', 'M9.5 12.5h5', 'M2.5 12.5H2', 'M22 12.5h-.5'],
  tattoos: ['M12 20h9', 'M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z'],
  outfits: ['M12 7a2 2 0 1 0-2-2', 'M12 7v3l9 6a1 1 0 0 1-.6 1.8H3.6A1 1 0 0 1 3 16l9-6'],
  presets: ['M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z', 'M17 21v-8H7v8', 'M7 3v5h8'],
  rotateLeft: ['M1 4v6h6', 'M3.5 15a9 9 0 1 0 2.1-9.4L1 10'],
  rotateRight: ['M23 4v6h-6', 'M20.5 15a9 9 0 1 1-2.1-9.4L23 10'],
  hand: ['M18 11V6a2 2 0 0 0-4 0', 'M14 10V4a2 2 0 0 0-4 0v2', 'M10 10.5V6a2 2 0 0 0-4 0v8', 'M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.5-.9-5.9-2.4L3.4 16a2 2 0 0 1 3-2.7L8 15'],
  undo: ['M3 7v6h6', 'M21 17a9 9 0 0 0-9-9 9 9 0 0 0-6 2.3L3 13'],
  reset: ['M3 12a9 9 0 1 0 3-6.7L3 8', 'M3 3v5h5'],
  dice: ['M5 3h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z', 'M8 8h.01', 'M16 8h.01', 'M8 16h.01', 'M16 16h.01', 'M12 12h.01'],
  prev: ['M15 18l-6-6 6-6'],
  next: ['M9 18l6-6-6-6'],
  check: ['M20 6L9 17l-5-5'],
  x: ['M18 6L6 18', 'M6 6l12 12'],
  copy: ['M20 9h-9a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h9a2 2 0 0 0 2-2v-9a2 2 0 0 0-2-2z', 'M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1'],
  paste: ['M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2', 'M9 2h6v4H9z'],
  eye: ['M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z', 'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z'],
  eyeOff: ['M17.9 17.9A10 10 0 0 1 12 20c-7 0-11-8-11-8a18.5 18.5 0 0 1 5.1-5.9', 'M1 1l22 22', 'M9.9 4.2A9 9 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.2 3.2'],
  share: ['M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8', 'M16 6l-4-4-4 4', 'M12 2v13'],
  trash: ['M3 6h18', 'M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6', 'M10 11v6', 'M14 11v6', 'M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2'],
  play: ['M5 3l14 9-14 9z'],
  plus: ['M12 5v14', 'M5 12h14'],
  import: ['M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4', 'M7 10l5 5 5-5', 'M12 15V3'],
}
ICONS.identity = ICONS.user
ICONS.model = ICONS.body
function icon(name, size = 18) {
  const svg = document.createElementNS(NS, 'svg')
  for (const [k, v] of Object.entries({ viewBox: '0 0 24 24', width: size, height: size, fill: 'none', stroke: 'currentColor', 'stroke-width': 2, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true', focusable: 'false' })) svg.setAttribute(k, v)
  for (const d of ICONS[name] || []) {
    const path = document.createElementNS(NS, 'path')
    path.setAttribute('d', d)
    svg.append(path)
  }
  return svg
}
// Text button, with an optional icon in front.
const button = (label, onclick, className = '', ic = null) =>
  el('button', { type: 'button', onclick, className }, ic ? icon(ic, 16) : null, el('span', { textContent: label }))
// Icon-only button: always has a title and an aria-label.
const iconButton = (ic, label, onclick, className = '') =>
  el('button', { type: 'button', onclick, className: `icon ${className}`.trim(), title: label, 'aria-label': label }, icon(ic, 16))

// Character list ------------------------------------------------------------------------------

function list() {
  ed = null
  panel.replaceChildren(el('h1', { textContent: t('characters') }))
  for (let s = 1; s <= state.slots; s++) {
    const c = state.characters.find(x => x.slot === s)
    if (!c) {
      panel.append(el('div', { className: 'card' }, button(t('new_character'), () => post('creator', { slot: s }), 'alt', 'plus')))
      continue
    }
    let armed = false
    const del = state.allowDelete && button(t('delete'), () => {
      if (!armed) { armed = true; del.replaceChildren(icon('trash', 16), el('span', { textContent: t('confirm_delete') })); return }
      once('delete', { citizenid: c.citizenid })
    }, 'danger', 'trash')
    panel.append(el('div', { className: 'card', onmouseenter: () => post('hover', { appearance: c.appearance }) },
      el('strong', { textContent: `${c.charinfo.firstname} ${c.charinfo.lastname}` }),
      el('small', { textContent: `${c.job.label} · $${c.money.cash + c.money.bank}` }),
      el('div', { className: 'actions' }, button(t('play'), () => once('play', { citizenid: c.citizenid }), '', 'play'), del)))
  }
}

// Editor ----------------------------------------------------------------------------------------

const COMPONENTS = ['torso', 'undershirt', 'arms', 'legs', 'shoes', 'accessory', 'bag', 'mask', 'armour', 'decals']
const PROPS = ['hat', 'glasses', 'ears', 'watch', 'bracelet']
const OVERLAYS = ['beard', 'eyebrows', 'chesthair', 'makeup', 'blush', 'lipstick', 'ageing', 'complexion', 'sundamage', 'freckles', 'blemishes', 'bodyblemishes', 'addbodyblemishes']
const HAIR_OVERLAYS = ['beard', 'eyebrows', 'chesthair']
const MAKEUP_OVERLAYS = OVERLAYS.filter(n => !HAIR_OVERLAYS.includes(n))
const OVERLAY_COLOURS = { beard: 'hair', eyebrows: 'hair', chesthair: 'hair', makeup: 'makeup', blush: 'makeup', lipstick: 'makeup' }
const FOCUS = ['face', 'torso', 'body', 'legs', 'feet']
let refreshers = [], sending = false, queued = false, undoButton = null, uid = 0

// Sends the look to the game, one request at a time, and refreshes the steppers with the new limits.
// On the tattoo page it also sends the body part, so the game can take off the clothes that cover it.
async function preview() {
  if (sending) { queued = true; return }
  sending = true
  const r = await post('preview', { appearance: ed.a, zone: ed.tab === 'tattoos' ? ed.tattooZone || 'torso' : undefined })
  sending = false
  if (!ed) return
  if (r && r.limits) ed.limits = r.limits
  refreshers.forEach(f => f())
  if (queued) { queued = false; preview() }
  updatePrice()
}

// Undo: call mark() just before a change. It keeps the look as it was, up to 40 steps.
function mark() {
  if (!ed) return
  const s = JSON.stringify(ed.a)
  if (ed.history[ed.history.length - 1] !== s) {
    ed.history.push(s)
    if (ed.history.length > 40) ed.history.shift()
  }
  updateUndo()
}
function updateUndo() { if (undoButton) undoButton.disabled = !ed || !ed.history.length }
function undo() {
  if (!ed || !ed.history.length) return
  ed.a = norm(JSON.parse(ed.history.pop()))
  ed.stash = {}
  preview().then(render)
}

// Which parts of the look each tab changes, for "reset this tab".
function resetTab() {
  if (!ed) return
  mark()
  const base = norm(ed.saved), a = ed.a
  const copyKeys = keys => keys.forEach(k => { a[k] = clone(base[k]) })
  const copyOverlays = names => names.forEach(n => { a.overlays[n] = clone(base.overlays[n]) })
  switch (ed.tab) {
    case 'heritage': copyKeys(['mother', 'father', 'third', 'mix', 'skin', 'thirdMix']); break
    case 'face': copyKeys(['features']); break
    case 'hair': copyKeys(['hair', 'eyes']); copyOverlays(HAIR_OVERLAYS); break
    case 'makeup': copyOverlays(MAKEUP_OVERLAYS); break
    case 'clothes': copyKeys(['components']); break
    case 'accessories': copyKeys(['props']); break
    case 'tattoos': copyKeys(['tattoos']); break
    default: return
  }
  ed.stash = {}
  preview().then(render)
}
const RESETTABLE = ['heritage', 'face', 'hair', 'makeup', 'clothes', 'accessories', 'tattoos']

function isBlocked(prop, part, value) {
  return ed.blocked.some(b => (b.sex === undefined || b.sex === null || b.sex === ed.a.sex) &&
    (prop ? b.prop === part : b.part === part) && (b.drawables || []).includes(value))
}

// A titled group of controls.
const group = (title, ...kids) => el('section', { className: 'group' }, title ? el('h2', { textContent: title }) : null, ...kids)

// ◀ value / max ▶, wrapping round. min is -1 where "none" is allowed.
function stepper(label, get, set, max, min = 0, skip = () => false) {
  const out = el('span', { className: 'value', 'aria-live': 'polite' })
  const refresh = () => { const m = max(); out.textContent = get() < 0 ? t('none') : `${get() + 1} / ${m}` }
  const move = by => {
    const m = max()
    if (m <= 0 && min >= 0) return
    mark()
    let v = get()
    for (let i = 0; i <= m + 1; i++) {
      v += by
      if (v > m - 1) v = min
      if (v < min) v = m - 1
      if (!skip(v)) break
    }
    set(v)
    refresh()
    preview()
  }
  refreshers.push(refresh)
  refresh()
  return el('div', { className: 'row' }, el('span', { className: 'lab', textContent: label }),
    el('div', { className: 'stepper' }, iconButton('prev', `${label}: ${t('prev')}`, () => move(-1), 'alt'), out, iconButton('next', `${label}: ${t('next')}`, () => move(1), 'alt')))
}

const fmt = v => Number.isInteger(v) ? String(v) : v.toFixed(2)
// def, when given, is a function returning the value the reset button puts back.
function slider(label, get, set, min, max, step, focus, def) {
  const id = `s${++uid}`
  const input = el('input', { type: 'range', min, max, step, id })
  input.value = get()
  const out = el('output', { htmlFor: id, textContent: fmt(get()) })
  input.onpointerdown = mark
  input.onkeydown = mark
  input.oninput = () => {
    set(Number(input.value)); out.textContent = fmt(Number(input.value))
    if (focus && ed.focus !== focus) { ed.focus = focus; post('camera', { focus }); markFocus() }
    preview()
  }
  const reset = def ? iconButton('reset', `${label}: ${t('reset')}`, () => {
    mark()
    const v = def()
    set(v); input.value = v; out.textContent = fmt(v)
    preview()
  }, 'ghost') : null
  return el('div', { className: 'slide' }, el('div', { className: 'slide-head' }, el('label', { htmlFor: id, textContent: label }), out, reset), input)
}

// Colour swatches for hair and makeup colours (when the game gave us the RGB values), else a stepper.
function colourPick(label, get, set, kind) {
  const colours = (ed.colours && ed.colours[kind]) || []
  const count = () => kind === 'hair' ? ed.limits.hairColours : ed.limits.makeupColours
  if (!colours.length) return stepper(label, get, set, count)
  const grid = el('div', { className: 'swatches', role: 'radiogroup', 'aria-label': label })
  const refresh = () => {
    grid.replaceChildren(...colours.slice(0, count()).map((c, i) => {
      const on = get() === i
      return el('button', {
        type: 'button', className: on ? 'swatch on' : 'swatch', role: 'radio', 'aria-checked': String(on),
        'aria-label': `${label} ${i + 1}`, title: `${label} ${i + 1}`, style: `background:rgb(${c[0]},${c[1]},${c[2]})`,
        onclick: () => { mark(); set(i); refresh(); preview() },
      }, on ? icon('check', 14) : null)
    }))
  }
  refreshers.push(refresh)
  refresh()
  return el('div', { className: 'colour' }, el('span', { className: 'lab', textContent: label }), grid)
}

const freemode = () => !ed.a.model

function tabs() {
  const s = ed.sections, list = []
  if (ed.mode === 'create') list.push('identity')
  if (s.model) list.push('model')
  if (s.heritage && freemode()) list.push('heritage', 'face')
  if (s.hair && freemode()) list.push('hair', 'makeup')
  if (s.clothes) list.push('clothes', 'accessories')
  if (s.tattoos && freemode()) list.push('tattoos')
  if (ed.outfits) list.push('outfits')
  if (ed.presets && freemode()) list.push('presets')
  return list
}

function identityTab() {
  const f = ed.identity
  const first = el('input', { maxLength: 30, value: f.first, oninput: e => f.first = e.target.value })
  const last = el('input', { maxLength: 30, value: f.last, oninput: e => f.last = e.target.value })
  const dob = el('input', { type: 'date', min: '1900-01-01', max: '2010-12-31', value: f.dob, oninput: e => f.dob = e.target.value })
  const starters = (ed.starters[ed.a.sex] || []).map(o => button(o.label, () => {
    mark()
    for (const [k, v] of Object.entries(o.components || {})) ed.a.components[k] = [v[0], v[1] || 0]
    for (const [k, v] of Object.entries(o.props || {})) ed.a.props[k] = [v[0], v[1] || 0]
    preview()
  }, 'alt'))
  return [group('', el('label', {}, t('firstname'), first), el('label', {}, t('lastname'), last), el('label', {}, t('birthdate'), dob)),
    starters.length ? group(t('starter_outfits'), el('div', { className: 'actions wrap' }, ...starters)) : null]
}

function modelTab() {
  const sex = v => () => {
    mark()
    ed.a.sex = v; ed.a.model = null; ed.stash = {}
    const starter = (ed.starters && ed.starters[v] || [])[0]
    if (starter) for (const [k, x] of Object.entries(starter.components || {})) ed.a.components[k] = [x[0], x[1] || 0]
    preview().then(render)
  }
  const kids = [el('div', { className: 'actions' },
    button(t('male'), sex(0), ed.a.sex === 0 && !ed.a.model ? '' : 'alt'), button(t('female'), sex(1), ed.a.sex === 1 && !ed.a.model ? '' : 'alt'))]
  if (ed.peds) {
    const select = el('select', { onchange: e => { mark(); ed.a.model = e.target.value || null; preview().then(render) } },
      el('option', { value: '', textContent: t('freemode') }), ...ed.peds.map(m => el('option', { value: m, textContent: m })))
    select.value = ed.a.model || ''
    kids.push(el('label', {}, t('ped_model'), select))
  }
  return [group('', ...kids)]
}

const saved = (key, i) => () => {
  const v = i === undefined ? ed.saved[key] : ed.saved[key][i]
  return typeof v === 'number' ? v : 0
}

function heritageTab() {
  const field = (key, min, max, step = 1, label) =>
    slider(label || t(key), () => ed.a[key] || 0, v => ed.a[key] = v, min, max, step, 'face', saved(key))
  return [
    group(t('tab_heritage'), field('mother', 0, 45), field('father', 0, 45), field('third', 0, 45, 1, t('third_parent')),
      field('mix', 0, 1, 0.05, t('resemblance')), field('thirdMix', 0, 1, 0.05, t('third_mix')), field('skin', 0, 1, 0.05, t('skin'))),
    el('div', { className: 'actions wrap' }, button(t('random_face'), randomFace, 'alt small', 'dice')),
    faceCode()]
}

function faceTab() {
  return [group(t('tab_face'), ...ed.a.features.map((_, i) =>
      slider(t(`feature_${i + 1}`), () => ed.a.features[i], v => ed.a.features[i] = Math.round(v * 100) / 100, -1, 1, 0.05, 'face', saved('features', i)))),
    el('div', { className: 'actions wrap' }, button(t('random_face'), randomFace, 'alt small', 'dice'))]
}

function overlayRows(name) {
  const o = ed.a.overlays[name], colour = OVERLAY_COLOURS[name]
  const rows = [stepper(t('style'), () => o[0], v => o[0] = v, () => ed.limits.overlays[name] || 0, -1),
    slider(t('opacity'), () => o[1], v => o[1] = v, 0, 1, 0.05, 'face', () => ed.saved.overlays[name][1])]
  if (colour) rows.push(colourPick(t('colour'), () => o[2], v => o[2] = v, colour), colourPick(t('colour_2'), () => o[3], v => o[3] = v, colour))
  return group(t(`overlay_${name}`), ...rows)
}

function hairTab() {
  const h = ed.a.hair
  return [group(t('hair'),
      stepper(t('hair'), () => h[0], v => { h[0] = v; h[1] = 0 }, () => ed.limits.hair[0]),
      stepper(t('texture'), () => h[1], v => h[1] = v, () => ed.limits.hair[1]),
      colourPick(t('hair_colour'), () => h[2], v => h[2] = v, 'hair'),
      colourPick(t('highlight'), () => h[3], v => h[3] = v, 'hair'),
      stepper(t('eyes'), () => ed.a.eyes, v => ed.a.eyes = v, () => 32)),
    ...HAIR_OVERLAYS.map(overlayRows)]
}

const makeupTab = () => MAKEUP_OVERLAYS.map(overlayRows)

// The eye button takes a part off (it goes bare) and puts it back as it was.
function wornToggle(prop, part, v) {
  const bare = () => prop ? [-1, 0] : (((ed.bare || {})[ed.a.sex] || {})[part] || [0, 0])
  const off = () => v[0] === bare()[0]
  const label = `${t(part)}: ${t('toggle_worn')}`
  return iconButton(off() ? 'eyeOff' : 'eye', label, () => {
    mark()
    if (off()) {
      const s = ed.stash[part]
      if (s) { v[0] = s[0]; v[1] = s[1] }
    } else {
      ed.stash[part] = [v[0], v[1]]
      const b = bare()
      v[0] = b[0]; v[1] = b[1]
    }
    preview().then(render)
  }, off() ? 'ghost off' : 'ghost')
}

function pieceRows(prop, part) {
  const v = (prop ? ed.a.props : ed.a.components)[part], lim = () => (prop ? ed.limits.props : ed.limits.components)[part] || [0, 0]
  return el('section', { className: 'group' },
    el('div', { className: 'group-head' }, el('h2', { textContent: t(part) }), wornToggle(prop, part, v)),
    stepper(t('style'), () => v[0], x => { v[0] = x; v[1] = 0 }, () => lim()[0], prop ? -1 : 0, x => x >= 0 && isBlocked(prop, part, x)),
    stepper(t('texture'), () => v[1], x => v[1] = x, () => lim()[1]))
}
const clothesTab = () => COMPONENTS.map(p => pieceRows(false, p))
const accessoriesTab = () => PROPS.map(p => pieceRows(true, p))

function tattoosTab() {
  const zone = el('select', { onchange: () => { fill(); preview() }, 'aria-label': t('tab_tattoos') }, ...['torso', 'head', 'left_arm', 'right_arm', 'left_leg', 'right_leg'].map(z => el('option', { value: z, textContent: t(`zone_${z}`) })))
  zone.value = ed.tattooZone || 'torso'
  const search = el('input', { placeholder: t('search'), 'aria-label': t('search'), oninput: () => fill() })
  const box = el('div', { className: 'tattoos' })
  const fill = () => {
    ed.tattooZone = zone.value
    const q = search.value.toLowerCase(), have = new Set(ed.a.tattoos)
    box.replaceChildren(...ed.tattoos.filter(x => x[1] === zone.value && (ed.a.sex === 1 ? x[4] : x[3]) && x[2].toLowerCase().includes(q)).map(x => {
      const check = el('input', { type: 'checkbox', checked: have.has(x[0]) })
      check.onchange = () => {
        mark()
        ed.a.tattoos = check.checked ? [...ed.a.tattoos, x[0]] : ed.a.tattoos.filter(k => k !== x[0])
        preview()
      }
      return el('label', { className: 'check' }, check, x[2])
    }))
  }
  fill()
  return [group('', el('div', { className: 'row' }, zone, search),
    el('div', { className: 'actions wrap' }, button(t('remove_all'), () => { mark(); ed.a.tattoos = []; fill(); preview() }, 'alt small', 'x')), box)]
}

// A name box with a Save button, and a code box with an Import button, shared by outfits and presets.
function saveImportRows(act, saveName, importName, namePlaceholder, data) {
  const name = el('input', { maxLength: 30, placeholder: namePlaceholder, 'aria-label': namePlaceholder })
  const code = el('input', { maxLength: 10, placeholder: t('share_code'), 'aria-label': t('share_code') })
  return [el('div', { className: 'row' }, name, button(t('save_current'), () => act(saveName, { name: name.value, ...(data ? data() : {}) }), '', 'presets')),
    el('div', { className: 'row' }, code, button(t('import'), () => act(importName, { code: code.value }), 'alt', 'import'))]
}

// One saved item (outfit or preset): rename box, then the action buttons.
function savedCard(item, actions) {
  const rename = el('input', { maxLength: 30, value: item.name, className: 'grow', 'aria-label': t('rename') })
  return el('div', { className: 'card' }, el('div', { className: 'row' }, rename, iconButton('check', t('rename'), () => actions.rename(rename.value), 'alt')),
    el('div', { className: 'actions wrap' }, ...actions.buttons))
}

// Outfits: every action goes through the server, which sends the new look back.
async function outfitsTab(holder) {
  const r = await post('outfits')
  if (!ed || ed.tab !== 'outfits') return
  if (!r || r.error) return holder.replaceChildren(el('div', { className: 'error', textContent: (r && r.error) || t('failed') }))
  const error = el('div', { className: 'error', role: 'status', 'aria-live': 'polite' })
  const act = async (name, data) => {
    const res = await once(name, data)
    if (!res) return
    if (res.error) { error.textContent = res.error; return }
    if (res.appearance) { mark(); ed.a = norm(res.appearance); ed.saved = clone(ed.a) }
    if (res.code) error.textContent = `${t('share_code')}: ${res.code}`
    else outfitsTab(holder)
  }
  const outfits = Array.isArray(r.list) ? r.list : [], jobs = Array.isArray(r.job) ? r.job : []
  const rows = outfits.map(o => {
    let armed = false
    const del = iconButton('trash', t('delete'), () => {
      if (!armed) { armed = true; del.replaceChildren(icon('trash', 16), el('span', { textContent: t('confirm') })); del.classList.remove('icon'); return }
      act('deleteOutfit', { id: o.id })
    }, 'danger')
    return savedCard(o, {
      rename: v => act('renameOutfit', { id: o.id, name: v }),
      buttons: [button(t('wear'), () => act('wearOutfit', { id: o.id }), '', 'clothes'), button(t('share'), () => act('shareOutfit', { id: o.id }), 'alt', 'share'), del],
    })
  })
  holder.replaceChildren(...[
    error,
    jobs.length ? group(t('job_outfits'), el('div', { className: 'actions wrap' }, ...jobs.map(j => button(j.label, () => act('wearJobOutfit', { index: j.index }), 'alt')))) : null,
    r.civilian ? el('div', { className: 'actions wrap' }, button(t('civilian_clothes'), () => act('wearCivilian'), 'alt')) : null,
    group(`${t('my_outfits')} (${outfits.length}/${r.max})`, ...rows, ...saveImportRows(act, 'saveOutfit', 'importOutfit', t('outfit_name')))].filter(Boolean))
}

// Puts a loaded face preset into the editor, only for the parts this place may change.
function applyFace(f) {
  const a = ed.a
  if (ed.sections.heritage) Object.assign(a, { mother: f.mother, father: f.father, third: f.third, mix: f.mix, skin: f.skin, thirdMix: f.thirdMix, features: f.features })
  if (ed.sections.hair) Object.assign(a, { eyes: f.eyes, hair: f.hair, overlays: f.overlays })
}

// Face presets: saved per character, loading one only changes the preview until the player saves.
async function presetsTab(holder) {
  const r = await post('presets')
  if (!ed || ed.tab !== 'presets') return
  if (!r || r.error) return holder.replaceChildren(el('div', { className: 'error', textContent: (r && r.error) || t('failed') }))
  const error = el('div', { className: 'error', role: 'status', 'aria-live': 'polite' })
  const act = async (name, data) => {
    const res = await once(name, data)
    if (!res) return
    if (res.error) { error.textContent = res.error; return }
    if (res.face) { mark(); applyFace(res.face); error.textContent = t('preset_hint'); preview().then(() => refreshers.forEach(f => f())); return }
    if (res.code) error.textContent = `${t('share_code')}: ${res.code}`
    else presetsTab(holder)
  }
  const presets = Array.isArray(r.list) ? r.list : []
  const rows = presets.map(o => {
    let armed = false
    const del = iconButton('trash', t('delete'), () => {
      if (!armed) { armed = true; del.replaceChildren(icon('trash', 16), el('span', { textContent: t('confirm') })); del.classList.remove('icon'); return }
      act('deletePreset', { id: o.id })
    }, 'danger')
    return savedCard(o, {
      rename: v => act('renamePreset', { id: o.id, name: v }),
      buttons: [button(t('load'), () => act('loadPreset', { id: o.id }), '', 'face'), button(t('share'), () => act('sharePreset', { id: o.id }), 'alt', 'share'), del],
    })
  })
  holder.replaceChildren(error, el('small', { className: 'hint', textContent: t('preset_hint') }),
    group(`${t('my_presets')} (${presets.length}/${r.max})`, ...rows, ...saveImportRows(act, 'savePreset', 'importPreset', t('preset_name'), () => ({ appearance: ed.a }))))
}

// Face code: heritage, features, hair and head overlays as text to copy and paste.
function faceCode() {
  const input = el('input', { placeholder: t('face_code'), 'aria-label': t('face_code') })
  const copy = () => {
    const a = ed.a
    input.value = btoa(JSON.stringify({ m: a.mother, f: a.father, t: a.third, x: a.mix, tm: a.thirdMix, s: a.skin, e: a.eyes, ft: a.features, h: a.hair, o: a.overlays }))
    input.select()
    document.execCommand('copy')
  }
  const paste = () => {
    try {
      const c = JSON.parse(atob(input.value.trim()))
      mark()
      Object.assign(ed.a, { mother: c.m, father: c.f, third: c.t || 0, mix: c.x, thirdMix: c.tm || 0, skin: c.s, eyes: c.e, features: c.ft })
      if (ed.sections.hair) Object.assign(ed.a, { hair: c.h, overlays: c.o })
      preview().then(render)
    } catch { input.value = '' }
  }
  return group(t('face_code'), input, el('div', { className: 'actions wrap' }, button(t('copy'), copy, 'alt small', 'copy'), button(t('paste'), paste, 'alt small', 'paste')))
}

const rnd = (min, max) => min + Math.floor(Math.random() * (max - min + 1))
const round2 = v => Math.round(v * 100) / 100

// A random face: parents, mixes and a gentle shuffle of the 20 features. Undo brings the old one back.
function randomFace() {
  mark()
  const a = ed.a
  a.mother = rnd(0, 45); a.father = rnd(0, 45); a.third = rnd(0, 45)
  a.mix = round2(Math.random()); a.skin = round2(Math.random())
  a.thirdMix = Math.random() < 0.3 ? round2(Math.random() * 0.4) : 0
  a.features = a.features.map(() => round2((Math.random() * 2 - 1) * 0.5))
  if (ed.sections.hair) a.eyes = rnd(0, 31)
  ed.focus = 'face'; post('camera', { focus: 'face' })
  preview().then(render)
}

function random() {
  mark()
  const pick = (part, prop) => {
    const max = (prop ? ed.limits.props : ed.limits.components)[part][0]
    for (let i = 0; i < 20; i++) {
      const v = Math.floor(Math.random() * max)
      if (!isBlocked(prop, part, v)) return [v, 0]
    }
    return prop ? [-1, 0] : ed.a.components[part]
  }
  for (const part of ['torso', 'undershirt', 'legs', 'shoes']) ed.a.components[part] = pick(part, false)
  ed.a.props.hat = Math.random() < 0.3 ? pick('hat', true) : [-1, 0]
  ed.a.props.glasses = Math.random() < 0.3 ? pick('glasses', true) : [-1, 0]
  ed.stash = {}
  preview().then(render)
}

const tabBuilders = { identity: identityTab, model: modelTab, heritage: heritageTab, face: faceTab, hair: hairTab, makeup: makeupTab,
  clothes: clothesTab, accessories: accessoriesTab, tattoos: tattoosTab }

let priceLine = null, focusButtons = []
function cost() {
  if (ed.mode !== 'shop') return 0
  if (ed.kind === 'tattoo') {
    const had = new Set(ed.saved.tattoos)
    return ed.price * ed.a.tattoos.filter(k => !had.has(k)).length
  }
  return JSON.stringify(ed.a) === JSON.stringify(ed.saved) ? 0 : ed.price
}
function updatePrice() { if (priceLine) priceLine.textContent = ed.mode === 'shop' ? `${t('price')}: $${cost()}${ed.coupon ? ' (' + t('coupon_free') + ')' : ''}` : '' }
// The camera buttons show which one is on with a ring and aria-pressed, not by colour alone.
function markFocus() { focusButtons.forEach(([name, b]) => { const on = ed && ed.focus === name; b.classList.toggle('on', on); b.setAttribute('aria-pressed', String(on)) }) }

// Clothes come off on the tattoo page and go back on when leaving it.
function openTab(name) {
  const redress = ed.tab !== name && (ed.tab === 'tattoos' || name === 'tattoos')
  ed.tab = name
  render()
  if (redress) preview()
}

function render() {
  if (!ed) return
  refreshers = []
  const names = tabs()
  if (!names.includes(ed.tab)) ed.tab = names[0]
  const content = el('div', { className: 'content' })
  if (ed.tab === 'outfits') { content.append(el('small', { textContent: '…' })); outfitsTab(content) }
  else if (ed.tab === 'presets') { content.append(el('small', { textContent: '…' })); presetsTab(content) }
  else if (tabBuilders[ed.tab]) content.append(...tabBuilders[ed.tab]().filter(Boolean))
  const error = el('div', { className: 'error', role: 'status', 'aria-live': 'polite' })
  priceLine = el('div', { className: 'price' })
  const title = ed.mode === 'create' ? t('new_character') : ed.mode === 'pedmenu' ? t('ped_menu') : ed.mode === 'outfits' ? t('outfits') : t(`shop_${ed.kind}`)
  const save = async () => {
    error.textContent = ''
    if (ed.mode === 'create') {
      const f = ed.identity
      const r = await once('create', { slot: ed.extra.slot, firstname: f.first, lastname: f.last, birthdate: f.dob, appearance: ed.a })
      if (r && !r.ok) error.textContent = t('invalid')
      return
    }
    const r = await once('purchase', { appearance: ed.a })
    if (r && r.error) error.textContent = r.error
  }
  const leave = () => ed.mode === 'create' ? (post('leaveCreator'), list()) : post('cancel')
  focusButtons = FOCUS.map(f => [f, button(t(`cam_${f}`), () => { ed.focus = f; post('camera', { focus: f }); markFocus() }, 'alt small seg')])
  undoButton = iconButton('undo', `${t('undo')} (Ctrl+Z)`, undo, 'alt')
  const tools = el('div', { className: 'tools' },
    el('div', { className: 'cams', role: 'group', 'aria-label': t('cameras') }, ...focusButtons.map(([, b]) => b)),
    el('div', { className: 'icons' },
      iconButton('rotateLeft', t('rotate_left'), () => post('rotate', { by: -30 }), 'alt'), iconButton('rotateRight', t('rotate_right'), () => post('rotate', { by: 30 }), 'alt'),
      iconButton('hand', t('pose'), () => post('pose'), 'alt'), undoButton,
      RESETTABLE.includes(ed.tab) ? iconButton('reset', t('reset_tab'), resetTab, 'alt') : null,
      ed.sections.clothes ? iconButton('dice', t('random'), random, 'alt') : null))
  panel.replaceChildren(
    el('h1', { textContent: title }),
    el('nav', { role: 'tablist' }, ...names.map(name => el('button', {
      type: 'button', className: name === ed.tab ? 'tab on' : 'tab', role: 'tab', 'aria-selected': String(name === ed.tab),
      title: t(`tab_${name}`), onclick: () => openTab(name),
    }, icon(name, 18), el('span', { textContent: t(`tab_${name}`) })))),
    content, tools, error, priceLine,
    el('div', { className: 'actions bar' },
      ed.mode === 'outfits' ? null : button(ed.mode === 'create' ? t('create') : t('save'), save, '', 'check'),
      button(ed.mode === 'create' ? t('back') : t('close'), leave, 'alt', 'x')))
  markFocus()
  updateUndo()
  updatePrice()
}

function openEditor(data) {
  state.locale = data.locale || state.locale
  ed = {
    mode: data.mode, kind: data.kind, sections: data.sections || {}, a: norm(data.appearance), saved: norm(data.appearance),
    limits: data.limits, price: data.price || 0, coupon: !!data.coupon, blocked: data.blocked || [], tattoos: data.tattoos || [], peds: data.peds,
    starters: data.starters ? { 0: data.starters[0], 1: data.starters[1] } : { 0: [], 1: [] }, outfits: !!data.outfits,
    extra: data.extra || {}, focus: data.focus, identity: { first: '', last: '', dob: '1995-01-01' }, tab: null,
    history: [], stash: {}, bare: data.bare || {}, colours: data.colours || { hair: [], makeup: [] }, presets: !!data.presets,
  }
  app.hidden = false
  render()
  if (ed.tab === 'tattoos') preview()
}

// Drag on the game view to turn the ped, scroll to zoom.
let dragging = null, turnTimer = 0
document.addEventListener('mousedown', e => { if (ed && !panel.contains(e.target)) dragging = e.clientX })
document.addEventListener('mouseup', () => dragging = null)
document.addEventListener('mousemove', e => {
  if (dragging === null || !ed) return
  const by = (e.clientX - dragging) * 0.5
  if (Math.abs(by) < 2 || Date.now() - turnTimer < 30) return
  turnTimer = Date.now()
  dragging = e.clientX
  post('rotate', { by })
})
document.addEventListener('wheel', e => { if (ed && !panel.contains(e.target)) post('camera', { zoom: e.deltaY > 0 ? 0.1 : -0.1 }) })

document.addEventListener('keydown', e => {
  if (app.hidden) return
  if (e.key === 'Escape') {
    if (ed && ed.mode === 'create') { post('leaveCreator'); list() }
    else if (ed) post('cancel')
    return
  }
  // Ctrl+Z undoes the last change, unless the player is typing in a text box.
  const typing = e.target && e.target.tagName === 'INPUT' && !['range', 'checkbox'].includes(e.target.type)
  if (ed && (e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'z' && !typing) { e.preventDefault(); undo() }
})
window.addEventListener('message', ({ data }) => {
  if (data.action === 'open') { state = data; app.hidden = false; list() }
  if (data.action === 'editor') openEditor(data)
  if (data.action === 'closeEditor') { if (ed && ed.mode !== 'create') { ed = null; app.hidden = true } }
  if (data.action === 'close') { ed = null; app.hidden = true }
})
