const dialog = $('dialog'),
  library = $('#library'),
  atlas = $('#atlas')
const entries = [...spots, ...beasts, ...schools, ...campaign]
const byId = (id) => entries.find((e) => e.id === id)
const sections = {
  'World Atlas': ['map', spots],
  Bestiary: ['book-open', beasts],
  Arcana: ['sparkles', schools],
  Campaign: ['scroll-text', campaign],
}
const symbol = {
  Lands: 'map',
  Hidden: 'compass',
  Bestiary: 'book-open',
  Arcana: 'sparkles',
  Campaign: 'scroll-text',
}
const nav = $('nav')
let state = { saved: [], threats: {} }
try {
  state = JSON.parse(localStorage.getItem('annihila-v1')) || state
} catch {}
state.notes ||= {}
function persist() {
  try {
    localStorage.setItem('annihila-v1', JSON.stringify(state))
  } catch {
    alert('Browser storage is unavailable. Changes will last for this session only.')
  }
}
let page,
  historyStack = []
const isSaved = (e) => state.saved.includes(e.id)
const homeOf = (e) => lands[e.home]
const subtitle = (e) => {
  switch (e.category) {
    case 'Lands':
      return e.type + ' · ' + e.people
    case 'Hidden':
      return e.guide
    case 'Bestiary':
      return e.rating + ' · ' + e.kind + ' · ' + homeOf(e).name
    case 'Arcana':
      return e.status + ' · ' + e.patron
    default:
      return e.kind
  }
}
function portrait(e) {
  const i = beasts.indexOf(e)
  return (
    '<span class="portrait sheet-' +
    Math.floor(i / 12) +
    '" style="background-position:' +
    ((i % 4) * 100) / 3 +
    '% ' +
    (Math.floor(i / 4) % 3) * 50 +
    '%"></span>'
  )
}
function row(e) {
  return (
    '<button class="row" data-entry="' +
    e.id +
    '">' +
    (e.category === 'Bestiary' ? portrait(e) : icon(e.icon || symbol[e.category])) +
    '<span>' +
    e.name +
    '<small>' +
    subtitle(e) +
    '</small></span>' +
    icon(isSaved(e) ? 'bookmark' : 'chevron-right') +
    '</button>'
  )
}
function filter(list, query) {
  return list.filter((e) =>
    [...Object.values(e), homeOf(e)?.name].join(' ').toLowerCase().includes(query.trim().toLowerCase()),
  )
}
function field(label) {
  return (
    '<label class="field">' +
    icon('search') +
    '<input type="search" aria-label="' +
    label +
    '" placeholder="' +
    label +
    '"></label>'
  )
}
function showPage(name) {
  page = name
  if (dialog.open) dialog.close()
  layers(false)
  for (const btn of nav.children) {
    if (btn.textContent.trim() === name) btn.setAttribute('aria-current', 'page')
    else btn.removeAttribute('aria-current')
  }
  atlas.hidden = name !== 'World Atlas'
  library.hidden = !atlas.hidden
  if (!atlas.hidden) {
    resize()
    return
  }
  const list = sections[name][1]
  const title = name === 'Arcana' ? 'Schools of Magic' : name
  const caption =
    name === 'Bestiary' ? '60 beings' : name === 'Arcana' ? '26 traditions' : 'Game master’s journal'
  library.innerHTML =
    '<div class="sectionhead"><div><div class="eyebrow">' +
    caption +
    '</div><h1>' +
    title +
    '</h1></div>' +
    field('Search ' + name.toLowerCase() + '...') +
    '</div><div class="cards ' +
    (list === beasts ? '' : 'wide') +
    '"></div>'
  if (list === campaign) {
    $('.cards').insertAdjacentHTML(
      'beforebegin',
      '<button class="export" id="export">' +
        icon('book-marked') +
        'Export notes & threat progress</button>',
    )
    $('#export').onclick = exportJournal
  }
  const input = $('#library input')
  input.oninput = () => {
    $('.cards').innerHTML =
      filter(list, input.value)
        .map((e) => {
          const preview = list === beasts ? portrait(e) : ''
          const summary = list === beasts ? subtitle(e) : list === schools ? e.novice : e.description
          const tag = list === beasts ? '' : '<span class="eyebrow">' + (e.status || e.kind) + '</span>'
          return (
            '<button class="card" data-entry="' +
            e.id +
            '">' +
            preview +
            '<div>' +
            tag +
            '<strong>' +
            e.name +
            '</strong><span class="muted">' +
            summary +
            '</span></div></button>'
          )
        })
        .join('') || '<p class="empty">No matching entries.</p>'
  }
  input.oninput()
  library.scrollTop = 0
}
for (const [name, [glyph]] of Object.entries(sections)) {
  const btn = document.createElement('button')
  btn.innerHTML = icon(glyph) + name
  btn.onclick = () => showPage(name)
  nav.append(btn)
}
function closeButton() {
  return '<button data-close aria-label="Close">' + icon('x') + '</button>'
}
function present(html, side = false) {
  dialog.classList.toggle('side', side)
  dialog.innerHTML = html
  dialog.scrollTop = 0
  if (!dialog.open) dialog.showModal()
  const focus = dialog.querySelector('input, [data-close]')
  if (focus) focus.focus({ preventScroll: true })
}
function directory(title, list, query = '') {
  historyStack = [() => directory(title, list, query)]
  present(
    '<div class="dialog-head"><div class="between"><h2>' +
      title +
      '</h2>' +
      closeButton() +
      '</div>' +
      field('Search ' + title.toLowerCase() + '...') +
      '</div><div id="rows"></div>',
  )
  const input = dialog.querySelector('input')
  input.focus()
  input.value = query
  input.oninput = () => {
    query = input.value
    const results = filter(list, query).filter((e) => title !== 'Bookmarks' || isSaved(e))
    $('#rows').innerHTML =
      results.map(row).join('') ||
      '<p class="empty">' +
        (title === 'Bookmarks' && !state.saved.length
          ? 'Use the bookmark icon on any entry to save it here.'
          : 'No matching entries.') +
        '</p>'
  }
  input.oninput()
}
const block = (title, body) => '<h3>' + title + '</h3><p>' + body + '</p>'
function showDetail(e, back = false) {
  if (!dialog.open) historyStack = []
  if (!back) historyStack.push(() => showDetail(e, true))
  const home = homeOf(e)
  const isPlace = spots.includes(e)
  let body = e.category === 'Bestiary' ? portrait(e) : ''
  body +=
    '<div class="eyebrow">' +
    icon(e.icon || symbol[e.category]) +
    (e.type || e.kind || e.status || 'Hidden isle') +
    '</div><h2>' +
    e.name +
    '</h2>'
  if (e.category === 'Bestiary') body += statBlock(e)
  if (e.description) body += '<p>' + e.description + '</p>'
  if (e.people) body += block('Inhabitants', e.people) + block('Seat of power', e.power)
  if (e.guide) body += block('How to find it', e.guide)

  if (e.patron)
    body +=
      block('Divine patron', e.patron) + block('First lesson', e.novice) + block('At mastery', e.master)
  if (e.kind === 'Calamity') {
    body +=
      '<h3>Advance the threat</h3><div class="steps">' +
      [0, 1, 2, 3]
        .map(
          (n) => '<button data-step="' + n + '" aria-label="Set threat to ' + n + '">' + n + '</button>',
        )
        .join('') +
      '</div>'
    body += e.hook
      .split(' / ')
      .map((s, i) => '<p>' + (i + 1) + '. ' + s + '</p>')
      .join('')
  } else if (e.hook)
    body += block(
      e.category === 'Campaign' ? 'At the table' : isPlace ? 'Adventure hook' : 'Encounter',
      e.hook,
    )
  if (e.outcome) body += block(e.kind === 'Calamity' ? 'Intervention' : 'Consequences', e.outcome)
  if (home) body += '<h3>Location</h3>' + row(home)
  if (isPlace) {
    body += regionalTable(e)
    const linked = [...beasts, ...campaign].filter((a) => homeOf(a) === e)
    if (linked.length) body += '<h3>Beings & stories</h3>' + linked.map(row).join('')
    body += '<button class="gold" id="locate">' + icon('map-pin') + 'Show on map</button>'
  }
  if (campaign.includes(e)) {
    const next = campaign[campaign.indexOf(e) + 1]
    if (next) body += '<h3>Next entry</h3>' + row(next)
  }
  body +=
    '<details id="notes"><summary>My session notes</summary><textarea aria-label="My session notes" rows="5" placeholder="NPCs, clues, choices…"></textarea><small class="muted">Saved in this browser. Export from Campaign.</small></details>'
  present(
    '<div class="dialog-head between">' +
      (historyStack.length > 1
        ? '<button id="back" aria-label="Back">' + icon('arrow-left') + '</button>'
        : '') +
      '<h2>' +
      e.category +
      '</h2><button id="save" aria-label="Bookmark entry">' +
      icon('bookmark') +
      '</button>' +
      closeButton() +
      '</div><article class="detail">' +
      body +
      '</article>',
    !atlas.hidden,
  )
  const notes = $('#notes textarea')
  notes.value = state.notes[e.id] || ''
  $('#notes').open = Boolean(notes.value)
  notes.oninput = () => {
    state.notes[e.id] = notes.value
    persist()
  }
  const save = $('#save')
  function update() {
    save.setAttribute('aria-pressed', isSaved(e))
    save.firstChild.style.fill = isSaved(e) ? 'var(--gold)' : 'none'
    save.title = isSaved(e) ? 'Remove bookmark' : 'Add bookmark'
    dialog.querySelectorAll('[data-step]').forEach((b) => {
      const selected = +b.dataset.step === (state.threats[e.id] || 0)
      b.classList.toggle('on', selected)
      b.setAttribute('aria-pressed', selected)
    })
  }
  update()
  save.onclick = () => {
    state.saved = isSaved(e) ? state.saved.filter((id) => id !== e.id) : [e.id, ...state.saved]
    persist()
    update()
  }
  dialog.querySelectorAll('[data-step]').forEach(
    (b) =>
      (b.onclick = () => {
        state.threats[e.id] = +b.dataset.step
        persist()
        update()
      }),
  )
  if ($('#back'))
    $('#back').onclick = () => {
      historyStack.pop()
      historyStack.at(-1)()
    }
  if (isPlace)
    $('#locate').onclick = () => {
      showPage('World Atlas')
      locate(e)
    }
}
document.addEventListener('click', (e) => {
  const button = e.target.closest('[data-entry]')
  if (button) showDetail(byId(button.dataset.entry))
  if (e.target.closest('[data-close]')) dialog.close()
  if (e.target === dialog) {
    const rect = dialog.getBoundingClientRect()
    if (
      e.clientX < rect.left ||
      e.clientX > rect.right ||
      e.clientY < rect.top ||
      e.clientY > rect.bottom
    )
      dialog.close()
  }
})
$('#find').onclick = () => directory('Atlas', entries)
$('#index').onclick = () => directory('Land Index', spots)
$('#saved').onclick = () => directory('Bookmarks', entries)
$('#brand').onclick = () => {
  showPage('World Atlas')
  mode(false)
}
document.addEventListener('keydown', (e) => {
  if (dialog.open || e.target.tagName === 'INPUT') return
  if (e.key === '/') {
    e.preventDefault()
    $('#find').click()
  }
  if (e.key === 'Escape') layers(false)
  if (page === 'World Atlas') {
    if (e.key === '+' || e.key === '=') zoomBy(1.35)
    if (e.key === '-') zoomBy(1 / 1.35)
    if (e.key === '0') reset()
  }
})
showPage('World Atlas')

function exportJournal() {
  const lines = ['# Centre-Point Annihila', '', '## The five calamities', '']
  for (const e of campaign.filter((e) => e.kind === 'Calamity')) {
    lines.push('- ' + e.name + ' — ' + (state.threats[e.id] || 0) + '/3')
  }
  lines.push('', '## Bookmarks', '')
  for (const e of entries.filter(isSaved)) lines.push('- ' + e.name)
  for (const e of entries) {
    if (state.notes[e.id]) lines.push('', '## ' + e.name, '', state.notes[e.id])
  }
  const url = URL.createObjectURL(new Blob([lines.join('\n')], { type: 'text/markdown' }))
  const link = document.createElement('a')
  link.href = url
  link.download = 'Annihila-journal.md'
  link.click()
  setTimeout(() => URL.revokeObjectURL(url), 1000)
}
