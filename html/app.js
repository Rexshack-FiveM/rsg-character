const panel = document.getElementById('panel'), app = document.getElementById('app')
let state = {}, a = null, slot = 1, busy = false, creating = false
const t = k => state.locale[k] || k
const post = (name, data = {}) => fetch(`https://${GetParentResourceName()}/${name}`, {
  method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data)
}).then(r => r.json())

function el(tag, props = {}, ...kids) {
  const node = Object.assign(document.createElement(tag), props)
  node.append(...kids.filter(Boolean))
  return node
}
// One create, play or delete at a time, so double clicks do nothing.
async function once(name, data) {
  if (busy) return
  busy = true
  try { return await post(name, data) } finally { busy = false }
}
const button = (label, onclick, className = '') => el('button', { textContent: label, onclick, className })

function list() {
  creating = false
  panel.replaceChildren(el('h1', { textContent: t('characters') }))
  for (let s = 1; s <= state.slots; s++) {
    const c = state.characters.find(x => x.slot === s)
    if (!c) {
      panel.append(el('div', { className: 'card' }, button(t('new_character'), () => creator(s), 'alt')))
      continue
    }
    let armed = false
    const del = state.allowDelete && button(t('delete'), () => {
      if (!armed) { armed = true; del.textContent = t('confirm_delete'); return }
      once('delete', { citizenid: c.citizenid })
    }, 'danger')
    panel.append(el('div', { className: 'card', onmouseenter: () => post('preview', { appearance: c.appearance }) },
      el('strong', { textContent: `${c.charinfo.firstname} ${c.charinfo.lastname}` }),
      el('small', { textContent: `${c.job.label} · $${c.money.cash + c.money.bank}` }),
      button(t('play'), () => once('play', { citizenid: c.citizenid })), del))
  }
}

const preview = focus => post('preview', { appearance: a, focus })

function slider(label, get, set, min, max, step, focus) {
  const input = el('input', { type: 'range', min, max, step })
  input.value = get()
  const out = el('span', { textContent: ` ${get()}` })
  input.oninput = () => { set(Number(input.value)); out.textContent = ` ${input.value}`; preview(focus) }
  return el('label', {}, label, out, input)
}
const field = (key, label, min, max, step = 1, focus = 'face') =>
  slider(label, () => a[key], v => a[key] = v, min, max, step, focus)

function creator(s) {
  slot = s
  creating = true
  a = { sex: 0, mother: 21, father: 0, mix: 0.5, skin: 0.5, hair: 1, hairColour: 0, eyes: 0, beard: -1,
        features: Array(20).fill(0), clothes: { torso: 0, undershirt: 15, arms: 0, legs: 0, shoes: 1 } }
  const first = el('input', { maxLength: 30 }), last = el('input', { maxLength: 30 })
  const dob = el('input', { type: 'date', min: '1900-01-01', max: '2010-12-31', value: '1995-01-01' })
  const error = el('div', { className: 'error' })
  const sex = v => () => { a.sex = v; preview() }
  const save = () => once('create', { slot, firstname: first.value, lastname: last.value, birthdate: dob.value, appearance: a })
    .then(r => { if (r && !r.ok) error.textContent = t('invalid') })
  panel.replaceChildren(
    el('h1', { textContent: t('new_character') }),
    el('label', {}, t('firstname'), first), el('label', {}, t('lastname'), last), el('label', {}, t('birthdate'), dob),
    el('h2', { textContent: t('body') }), button(t('male'), sex(0), 'alt'), button(t('female'), sex(1), 'alt'),
    button('⟲', () => post('rotate', { by: -30 }), 'alt'), button('⟳', () => post('rotate', { by: 30 }), 'alt'),
    field('mother', t('mother'), 0, 45), field('father', t('father'), 0, 45),
    field('mix', t('resemblance'), 0, 1, 0.05), field('skin', t('skin'), 0, 1, 0.05),
    field('hair', t('hair'), 0, 80), field('hairColour', t('hair_colour'), 0, 63),
    field('eyes', t('eyes'), 0, 31), field('beard', t('beard'), -1, 28),
    el('h2', { textContent: t('face') }),
    ...a.features.map((_, i) => slider(`${t('feature')} ${i + 1}`, () => a.features[i], v => a.features[i] = v, -1, 1, 0.1, 'face')),
    el('h2', { textContent: t('clothing') }),
    ...Object.keys(a.clothes).map(k => slider(t(k), () => a.clothes[k], v => a.clothes[k] = v, 0, 100, 1)),
    error, button(t('create'), save), button(t('back'), list, 'alt'))
  preview()
}

document.addEventListener('keydown', e => { if (e.key === 'Escape' && creating && !app.hidden) list() })
window.addEventListener('message', ({ data }) => {
  if (data.action === 'open') { state = data; app.hidden = false; list() }
  if (data.action === 'close') app.hidden = true
})
