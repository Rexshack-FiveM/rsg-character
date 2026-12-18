const panel = document.getElementById('panel'), app = document.getElementById('app')
let state = { locale: {} }, view = 'list', busy = false, ed = null
const t = k => state.locale[k] || k
const post = (name, data = {}) => fetch(`https://${GetParentResourceName()}/${name}`, {
  method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data)
}).then(r => r.json()).catch(() => ({}))
const clone = o => JSON.parse(JSON.stringify(o))
// Lua sends empty tables as objects, so make sure the lists are arrays.
const norm = a => { a = clone(a); if (!Array.isArray(a.tattoos)) a.tattoos = []; return a }

function el(tag, props = {}, ...kids) {
  const node = Object.assign(document.createElement(tag), props)
  node.append(...kids.filter(k => k !== null && k !== undefined && k !== false))
  return node
}
// One create, play, delete or purchase at a time, so double clicks do nothing.
async function once(name, data) {
  if (busy) return
  busy = true
  try { return await post(name, data) } finally { busy = false }
}
const button = (label, onclick, className = '') => el('button', { textContent: label, onclick, className })

// Character list ------------------------------------------------------------------------------

function list() {
  view = 'list'
  ed = null
  panel.replaceChildren(el('h1', { textContent: t('characters') }))
  for (let s = 1; s <= state.slots; s++) {
    const c = state.characters.find(x => x.slot === s)
    if (!c) {
      panel.append(el('div', { className: 'card' }, button(t('new_character'), () => post('creator', { slot: s }), 'alt')))
      continue
    }
    let armed = false
    const del = state.allowDelete && button(t('delete'), () => {
      if (!armed) { armed = true; del.textContent = t('confirm_delete'); return }
      once('delete', { citizenid: c.citizenid })
    }, 'danger')
    panel.append(el('div', { className: 'card', onmouseenter: () => post('hover', { appearance: c.appearance }) },
      el('strong', { textContent: `${c.charinfo.firstname} ${c.charinfo.lastname}` }),
      el('small', { textContent: `${c.job.label} · $${c.money.cash + c.money.bank}` }),
      button(t('play'), () => once('play', { citizenid: c.citizenid })), del))
  }
}

// Editor ----------------------------------------------------------------------------------------

const COMPONENTS = ['torso', 'undershirt', 'arms', 'legs', 'shoes', 'accessory', 'bag', 'mask', 'armour', 'decals']
const PROPS = ['hat', 'glasses', 'ears', 'watch', 'bracelet']
const OVERLAYS = ['beard', 'eyebrows', 'chesthair', 'makeup', 'blush', 'lipstick', 'ageing', 'complexion', 'sundamage', 'freckles', 'blemishes', 'bodyblemishes', 'addbodyblemishes']
const OVERLAY_COLOURS = { beard: 'hair', eyebrows: 'hair', chesthair: 'hair', makeup: 'makeup', blush: 'makeup', lipstick: 'makeup' }
const FOCUS = ['face', 'torso', 'body', 'legs', 'feet']
let refreshers = [], sending = false, queued = false

// Sends the look to the game, one request at a time, and refreshes the steppers with the new limits.
async function preview() {
  if (sending) { queued = true; return }
  sending = true
  const r = await post('preview', { appearance: ed.a })
  sending = false
  if (!ed) return
  if (r && r.limits) ed.limits = r.limits
  refreshers.forEach(f => f())
  if (queued) { queued = false; preview() }
  updatePrice()
}

function isBlocked(prop, part, value) {
  return ed.blocked.some(b => (b.sex === undefined || b.sex === null || b.sex === ed.a.sex) &&
    (prop ? b.prop === part : b.part === part) && (b.drawables || []).includes(value))
}

// ◀ value / max ▶, wrapping round. min is -1 where "none" is allowed.
function stepper(label, get, set, max, min = 0, skip = () => false) {
  const out = el('span', { className: 'value' })
  const refresh = () => { const m = max(); out.textContent = get() < 0 ? t('none') : `${get() + 1} / ${m}` }
  const move = by => {
    const m = max()
    if (m <= 0 && min >= 0) return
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
  return el('div', { className: 'row' }, el('label', { textContent: label }),
    el('div', { className: 'stepper' }, button('◀', () => move(-1), 'alt small'), out, button('▶', () => move(1), 'alt small')))
}

function slider(label, get, set, min, max, step, focus) {
  const input = el('input', { type: 'range', min, max, step })
  input.value = get()
  const out = el('span', { textContent: ` ${get()}` })
  input.oninput = () => {
    set(Number(input.value)); out.textContent = ` ${input.value}`
    if (focus && ed.focus !== focus) { ed.focus = focus; post('camera', { focus }) }
    preview()
  }
  return el('label', { className: 'slide' }, label, out, input)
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
  return list
}

function identityTab() {
  const f = ed.identity
  const first = el('input', { maxLength: 30, value: f.first, oninput: e => f.first = e.target.value })
  const last = el('input', { maxLength: 30, value: f.last, oninput: e => f.last = e.target.value })
  const dob = el('input', { type: 'date', min: '1900-01-01', max: '2010-12-31', value: f.dob, oninput: e => f.dob = e.target.value })
  const starters = (ed.starters[ed.a.sex] || []).map(o => button(o.label, () => {
    for (const [k, v] of Object.entries(o.components || {})) ed.a.components[k] = [v[0], v[1] || 0]
    for (const [k, v] of Object.entries(o.props || {})) ed.a.props[k] = [v[0], v[1] || 0]
    preview()
  }, 'alt'))
  return [el('label', {}, t('firstname'), first), el('label', {}, t('lastname'), last), el('label', {}, t('birthdate'), dob),
    starters.length && el('h2', { textContent: t('starter_outfits') }), ...starters]
}

function modelTab() {
  const sex = v => () => {
    ed.a.sex = v; ed.a.model = null
    const starter = (ed.starters && ed.starters[v] || [])[0]
    if (starter) for (const [k, x] of Object.entries(starter.components || {})) ed.a.components[k] = [x[0], x[1] || 0]
    preview().then(render)
  }
  const kids = [button(t('male'), sex(0), ed.a.sex === 0 && !ed.a.model ? '' : 'alt'), button(t('female'), sex(1), ed.a.sex === 1 && !ed.a.model ? '' : 'alt')]
  if (ed.peds) {
    const select = el('select', { onchange: e => { ed.a.model = e.target.value || null; preview().then(render) } },
      el('option', { value: '', textContent: t('freemode') }), ...ed.peds.map(m => el('option', { value: m, textContent: m })))
    select.value = ed.a.model || ''
    kids.push(el('label', {}, t('ped_model'), select))
  }
  return kids
}

function heritageTab() {
  const field = (key, min, max, step = 1) => slider(t(key === 'mix' ? 'resemblance' : key), () => ed.a[key], v => ed.a[key] = v, min, max, step, 'face')
  return [field('mother', 0, 45), field('father', 0, 45), field('mix', 0, 1, 0.05), field('skin', 0, 1, 0.05), faceCode()]
}

function faceTab() {
  return ed.a.features.map((_, i) => slider(t(`feature_${i + 1}`), () => ed.a.features[i], v => ed.a.features[i] = Math.round(v * 100) / 100, -1, 1, 0.05, 'face'))
}

function overlayRows(name) {
  const o = ed.a.overlays[name], colour = OVERLAY_COLOURS[name]
  const rows = [el('h2', { textContent: t(`overlay_${name}`) }),
    stepper(t('style'), () => o[0], v => o[0] = v, () => ed.limits.overlays[name] || 0, -1),
    slider(t('opacity'), () => o[1], v => o[1] = v, 0, 1, 0.05, 'face')]
  if (colour) {
    const count = () => colour === 'hair' ? ed.limits.hairColours : ed.limits.makeupColours
    rows.push(stepper(t('colour'), () => o[2], v => o[2] = v, count), stepper(t('colour_2'), () => o[3], v => o[3] = v, count))
  }
  return rows
}

function hairTab() {
  const h = ed.a.hair
  return [stepper(t('hair'), () => h[0], v => { h[0] = v; h[1] = 0 }, () => ed.limits.hair[0]),
    stepper(t('texture'), () => h[1], v => h[1] = v, () => ed.limits.hair[1]),
    stepper(t('hair_colour'), () => h[2], v => h[2] = v, () => ed.limits.hairColours),
    stepper(t('highlight'), () => h[3], v => h[3] = v, () => ed.limits.hairColours),
    stepper(t('eyes'), () => ed.a.eyes, v => ed.a.eyes = v, () => 32),
    ...['beard', 'eyebrows', 'chesthair'].flatMap(overlayRows)]
}

const makeupTab = () => OVERLAYS.filter(n => !['beard', 'eyebrows', 'chesthair'].includes(n)).flatMap(overlayRows)

function pieceRows(prop, part) {
  const v = (prop ? ed.a.props : ed.a.components)[part], lim = () => (prop ? ed.limits.props : ed.limits.components)[part] || [0, 0]
  return [el('h2', { textContent: t(part) }),
    stepper(t('style'), () => v[0], x => { v[0] = x; v[1] = 0 }, () => lim()[0], prop ? -1 : 0, x => x >= 0 && isBlocked(prop, part, x)),
    stepper(t('texture'), () => v[1], x => v[1] = x, () => lim()[1])]
}
const clothesTab = () => COMPONENTS.flatMap(p => pieceRows(false, p))
const accessoriesTab = () => PROPS.flatMap(p => pieceRows(true, p))

function tattoosTab() {
  const zone = el('select', { onchange: () => fill() }, ...['torso', 'head', 'left_arm', 'right_arm', 'left_leg', 'right_leg'].map(z => el('option', { value: z, textContent: t(`zone_${z}`) })))
  zone.value = ed.tattooZone || 'torso'
  const search = el('input', { placeholder: t('search'), oninput: () => fill() })
  const box = el('div', { className: 'tattoos' })
  const fill = () => {
    ed.tattooZone = zone.value
    const q = search.value.toLowerCase(), have = new Set(ed.a.tattoos)
    box.replaceChildren(...ed.tattoos.filter(x => x[1] === zone.value && (ed.a.sex === 1 ? x[4] : x[3]) && x[2].toLowerCase().includes(q)).map(x => {
      const check = el('input', { type: 'checkbox', checked: have.has(x[0]) })
      check.onchange = () => {
        ed.a.tattoos = check.checked ? [...ed.a.tattoos, x[0]] : ed.a.tattoos.filter(k => k !== x[0])
        preview()
      }
      return el('label', { className: 'check' }, check, x[2])
    }))
  }
  fill()
  return [el('div', { className: 'row' }, zone, search), button(t('remove_all'), () => { ed.a.tattoos = []; fill(); preview() }, 'alt'), box]
}

// Outfits: every action goes through the server, which sends the new look back.
async function outfitsTab(holder) {
  const r = await post('outfits')
  if (!ed || ed.tab !== 'outfits') return
  if (!r || r.error) return holder.replaceChildren(el('div', { className: 'error', textContent: (r && r.error) || t('failed') }))
  const error = el('div', { className: 'error' })
  const act = async (name, data) => {
    const res = await once(name, data)
    if (!res) return
    if (res.error) { error.textContent = res.error; return }
    if (res.appearance) { ed.a = norm(res.appearance); ed.saved = clone(ed.a) }
    if (res.code) error.textContent = `${t('share_code')}: ${res.code}`
    else outfitsTab(holder)
  }
  const name = el('input', { maxLength: 30, placeholder: t('outfit_name') })
  const code = el('input', { maxLength: 10, placeholder: t('share_code') })
  const outfits = Array.isArray(r.list) ? r.list : [], jobs = Array.isArray(r.job) ? r.job : []
  const rows = outfits.map(o => {
    let armed = false
    const rename = el('input', { maxLength: 30, value: o.name, className: 'grow' })
    const del = button('✕', () => {
      if (!armed) { armed = true; del.textContent = t('confirm'); return }
      act('deleteOutfit', { id: o.id })
    }, 'danger small')
    return el('div', { className: 'card' }, el('div', { className: 'row' }, rename, button('✓', () => act('renameOutfit', { id: o.id, name: rename.value }), 'alt small')),
      button(t('wear'), () => act('wearOutfit', { id: o.id })), button(t('share'), () => act('shareOutfit', { id: o.id }), 'alt'), del)
  })
  holder.replaceChildren(
    error,
    jobs.length ? el('h2', { textContent: t('job_outfits') }) : null,
    ...jobs.map(j => button(j.label, () => act('wearJobOutfit', { index: j.index }), 'alt')),
    r.civilian ? button(t('civilian_clothes'), () => act('wearCivilian'), 'alt') : null,
    el('h2', { textContent: `${t('my_outfits')} (${outfits.length}/${r.max})` }),
    ...rows,
    el('div', { className: 'row' }, name, button(t('save_current'), () => act('saveOutfit', { name: name.value }))),
    el('div', { className: 'row' }, code, button(t('import'), () => act('importOutfit', { code: code.value }), 'alt')))
}

// Face code: heritage, features, hair and head overlays as text to copy and paste.
function faceCode() {
  const input = el('input', { placeholder: t('face_code') })
  const copy = () => {
    const a = ed.a
    input.value = btoa(JSON.stringify({ m: a.mother, f: a.father, x: a.mix, s: a.skin, e: a.eyes, ft: a.features, h: a.hair, o: a.overlays }))
    input.select()
    document.execCommand('copy')
  }
  const paste = () => {
    try {
      const c = JSON.parse(atob(input.value.trim()))
      Object.assign(ed.a, { mother: c.m, father: c.f, mix: c.x, skin: c.s, eyes: c.e, features: c.ft })
      if (ed.sections.hair) Object.assign(ed.a, { hair: c.h, overlays: c.o })
      preview().then(render)
    } catch { input.value = '' }
  }
  return el('div', {}, el('h2', { textContent: t('face_code') }), input, button(t('copy'), copy, 'alt'), button(t('paste'), paste, 'alt'))
}

function random() {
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
  preview().then(render)
}

const tabBuilders = { identity: identityTab, model: modelTab, heritage: heritageTab, face: faceTab, hair: hairTab, makeup: makeupTab,
  clothes: clothesTab, accessories: accessoriesTab, tattoos: tattoosTab }

let priceLine = null
function cost() {
  if (ed.mode !== 'shop') return 0
  if (ed.kind === 'tattoo') {
    const had = new Set(ed.saved.tattoos)
    return ed.price * ed.a.tattoos.filter(k => !had.has(k)).length
  }
  return JSON.stringify(ed.a) === JSON.stringify(ed.saved) ? 0 : ed.price
}
function updatePrice() { if (priceLine) priceLine.textContent = ed.mode === 'shop' ? `${t('price')}: $${cost()}` : '' }

function render() {
  if (!ed) return
  refreshers = []
  const names = tabs()
  if (!names.includes(ed.tab)) ed.tab = names[0]
  const content = el('div', { className: 'content' })
  if (ed.tab === 'outfits') { content.append(el('small', { textContent: '…' })); outfitsTab(content) }
  else if (tabBuilders[ed.tab]) content.append(...tabBuilders[ed.tab]().filter(Boolean))
  const error = el('div', { className: 'error' })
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
  const tools = el('div', { className: 'tools' },
    ...FOCUS.map(f => button(t(`cam_${f}`), () => { ed.focus = f; post('camera', { focus: f }) }, 'alt small')),
    button('⟲', () => post('rotate', { by: -30 }), 'alt small'), button('⟳', () => post('rotate', { by: 30 }), 'alt small'),
    button('✋', () => post('pose'), 'alt small'),
    ed.sections.clothes ? button(t('random'), random, 'alt small') : null)
  panel.replaceChildren(
    el('h1', { textContent: title }),
    el('nav', {}, ...names.map(name => button(t(`tab_${name}`), () => { ed.tab = name; render() }, name === ed.tab ? 'tab on' : 'tab'))),
    content, tools, error, priceLine,
    el('div', { className: 'actions' },
      ed.mode === 'outfits' ? null : button(ed.mode === 'create' ? t('create') : t('save'), save),
      button(ed.mode === 'create' ? t('back') : t('close'), leave, 'alt')))
  updatePrice()
}

function openEditor(data) {
  state.locale = data.locale || state.locale
  view = 'editor'
  ed = {
    mode: data.mode, kind: data.kind, sections: data.sections || {}, a: norm(data.appearance), saved: norm(data.appearance),
    limits: data.limits, price: data.price || 0, blocked: data.blocked || [], tattoos: data.tattoos || [], peds: data.peds,
    starters: data.starters ? { 0: data.starters[0], 1: data.starters[1] } : { 0: [], 1: [] }, outfits: !!data.outfits,
    extra: data.extra || {}, focus: data.focus, identity: { first: '', last: '', dob: '1995-01-01' }, tab: null,
  }
  app.hidden = false
  render()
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
  if (e.key !== 'Escape' || app.hidden) return
  if (ed && ed.mode === 'create') { post('leaveCreator'); list() }
  else if (ed) post('cancel')
})
window.addEventListener('message', ({ data }) => {
  if (data.action === 'open') { state = data; app.hidden = false; list() }
  if (data.action === 'editor') openEditor(data)
  if (data.action === 'closeEditor') { if (ed && ed.mode !== 'create') { ed = null; view = 'list'; app.hidden = true } }
  if (data.action === 'close') { ed = null; view = 'list'; app.hidden = true }
})
