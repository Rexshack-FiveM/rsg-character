const app = document.getElementById('app');
const content = document.getElementById('content');
const errorBox = document.getElementById('error');
let T = {}, data = null, info, skin;

const post = (name, body) => fetch(`https://${GetParentResourceName()}/${name}`, {
    method: 'POST', body: JSON.stringify(body || {})
}).then(r => r.json());

function el(tag, text, cls) {
    const node = document.createElement(tag);
    if (text !== undefined) node.textContent = text;
    if (cls) node.className = cls;
    return node;
}
function button(text, onClick, cls) {
    const b = el('button', text, cls);
    b.onclick = () => onClick(b);
    return b;
}
function screen(title) {
    document.getElementById('title').textContent = title;
    content.replaceChildren();
    errorBox.textContent = '';
}
function request(name, body, b) {
    b.disabled = true;
    errorBox.textContent = '';
    post(name, body).then(r => {
        b.disabled = false;
        if (!r.ok) errorBox.textContent = T.failed;
    });
}

function showList() {
    screen(T.title);
    post('preview', {});
    post('camera', { view: 'body' });
    data.characters.forEach(c => {
        const card = el('div', undefined, 'card');
        card.append(el('strong', `${c.charinfo.firstname} ${c.charinfo.lastname}`));
        card.append(el('small', `${c.charinfo.birthdate} · $${c.money.cash} / $${c.money.bank}`));
        card.append(button(T.play, b => request('select', { citizenid: c.citizenid }, b)));
        card.append(button(T.preview, () => post('preview', c.skin || { model: c.charinfo.gender }), 'alt'));
        if (data.allowDelete) {
            let armed = false;
            card.append(button(T.delete, b => {
                if (!armed) { armed = true; b.textContent = T.confirm_delete; return; }
                request('delete', { citizenid: c.citizenid }, b);
            }, 'alt'));
        }
        content.append(card);
    });
    if (data.characters.length < data.max) content.append(button(T.new_character, showInfo));
}

function field(key, type, value) {
    const label = el('label', T[key]);
    const input = el('input');
    input.type = type;
    input.value = value || '';
    input.oninput = () => { info[key] = input.value; };
    label.append(input);
    content.append(label);
}

function showInfo() {
    info = { firstname: '', lastname: '', nationality: '', birthdate: '1995-01-01', gender: 0 };
    screen(T.new_character);
    field('firstname', 'text');
    field('lastname', 'text');
    field('nationality', 'text');
    field('birthdate', 'date', info.birthdate);
    const label = el('label', T.gender);
    const select = el('select');
    [T.male, T.female].forEach((name, i) => {
        const o = el('option', name);
        o.value = i;
        select.append(o);
    });
    select.onchange = () => { info.gender = Number(select.value); };
    label.append(select);
    content.append(label);
    content.append(button(T.next, () => {
        if (!info.firstname.trim() || !info.lastname.trim() || !info.nationality.trim() || !info.birthdate) {
            errorBox.textContent = T.fill_all;
            return;
        }
        showAppearance();
    }));
    content.append(button(T.back, showList, 'alt'));
}

function slider(text, target, key, min, max, step) {
    const label = el('label');
    const caption = el('span', `${text}: ${target[key]}`);
    const input = el('input');
    Object.assign(input, { type: 'range', min, max, step });
    input.value = target[key];
    input.oninput = () => {
        target[key] = Number(input.value);
        caption.textContent = `${text}: ${target[key]}`;
        post('preview', skin);
    };
    label.append(caption, input);
    content.append(label);
}

function showAppearance() {
    skin = { model: info.gender, mother: 21, father: 0, shapeMix: 0.5, skinMix: 0.5, features: new Array(20).fill(0),
             hair: 1, hairColor: 0, eyebrows: 0, beard: -1, eyeColor: 0, tops: 0, topsTexture: 0, undershirt: 15,
             arms: 0, legs: 0, legsTexture: 0, shoes: 1, shoesTexture: 0 };
    screen(T.appearance);
    content.append(button(T.face, () => post('camera', { view: 'face' }), 'alt'));
    content.append(button(T.body, () => post('camera', { view: 'body' }), 'alt'));
    content.append(button('⟲', () => post('rotate', { by: -30 }), 'alt'));
    content.append(button('⟳', () => post('rotate', { by: 30 }), 'alt'));

    content.append(el('h3', T.heritage));
    slider(T.mother, skin, 'mother', 0, 45, 1);
    slider(T.father, skin, 'father', 0, 45, 1);
    slider(T.shape_mix, skin, 'shapeMix', 0, 1, 0.05);
    slider(T.skin_mix, skin, 'skinMix', 0, 1, 0.05);

    content.append(el('h3', T.features));
    for (let i = 0; i < 20; i++) slider(`${T.feature} ${i + 1}`, skin.features, i, -1, 1, 0.1);

    content.append(el('h3', T.hair_section));
    slider(T.hair, skin, 'hair', 0, 36, 1);
    slider(T.hair_color, skin, 'hairColor', 0, 63, 1);
    slider(T.eyebrows, skin, 'eyebrows', 0, 33, 1);
    slider(T.beard, skin, 'beard', -1, 28, 1);
    slider(T.eye_color, skin, 'eyeColor', 0, 30, 1);

    content.append(el('h3', T.clothing));
    slider(T.tops, skin, 'tops', 0, 200, 1);
    slider(`${T.tops} (${T.texture})`, skin, 'topsTexture', 0, 15, 1);
    slider(T.undershirt, skin, 'undershirt', 0, 150, 1);
    slider(T.arms, skin, 'arms', 0, 100, 1);
    slider(T.legs, skin, 'legs', 0, 100, 1);
    slider(`${T.legs} (${T.texture})`, skin, 'legsTexture', 0, 15, 1);
    slider(T.shoes, skin, 'shoes', 0, 90, 1);
    slider(`${T.shoes} (${T.texture})`, skin, 'shoesTexture', 0, 15, 1);

    content.append(button(T.create, b => request('create', { info, skin }, b)));
    content.append(button(T.back, showList, 'alt'));
    post('preview', skin);
}

window.addEventListener('message', e => {
    if (e.data.action === 'open') {
        T = e.data.strings;
        data = e.data.data;
        // an empty Lua table can arrive as an object
        if (!Array.isArray(data.characters)) data.characters = [];
        app.classList.remove('hidden');
        showList();
    } else if (e.data.action === 'close') {
        app.classList.add('hidden');
    }
});
