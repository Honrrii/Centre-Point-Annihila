const $ = (s) => document.querySelector(s)
function icon(name) {
  return (
    '<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
    icons[name] +
    '</svg>'
  )
}
document.querySelectorAll('[data-i]').forEach((el) => (el.outerHTML = icon(el.dataset.i)))
const surface = $('#surface'),
  chart = $('#chart'),
  sphere = $('#sphere'),
  modes = $('#modes'),
  zoomers = $('#zoom').children
const TAU = Math.PI * 2
const spots = [...lands, ...secrets]
const options = { 'Major lands': true, 'Other lands': true, 'Hidden isles': false, 'Map labels': true }
const pins = spots.map((land, i) => {
  const pin = document.createElement('button')
  pin.className = 'pin ' + (i < 8 ? 'major' : i < 32 ? 'minor' : 'secret')
  pin.setAttribute('aria-label', land.name)
  pin.innerHTML =
    '<span class="seal">' + (i < 8 ? icon(land.icon) : '') + '</span><b>' + land.name + '</b>'
  pin.onclick = () => showDetail(land)
  $('#pins').append(pin)
  return pin
})
function compass() {
  let svg =
    '<svg viewBox="-60 -60 120 120" fill="#171b20" stroke="#ffe3a2"><circle r="40"/><circle r="36" stroke-width="4" stroke-dasharray="1 3.11"/><circle r="31"/>'
  for (let i = 0; i < 8; i++) {
    const length = i % 2 ? 34 : 49
    svg +=
      '<g transform="rotate(' +
      i * 45 +
      ')"><path d="M-6 -7L0 -' +
      length +
      ' 6 -7Z"/><path d="M0 0V-' +
      length +
      'L6 -7Z" fill="#e8bc77"/></g>'
  }
  return (
    svg +
    '<circle r="9"/><circle r="4" fill="#e8bc77"/><text y="-47" text-anchor="middle" font-family="Cinzel" font-size="15" font-weight="700" stroke="#171b20" stroke-width="3" paint-order="stroke" fill="#ffe4a3">N</text></svg>'
  )
}
$('#rose').innerHTML = compass()
const settings = $('#settings')
settings.innerHTML = Object.keys(options)
  .map((k) => '<label><input type="checkbox" ' + (options[k] ? 'checked' : '') + '>' + k + '</label>')
  .join('')
settings.onchange = (e) => {
  options[e.target.parentNode.textContent] = e.target.checked
  draw()
}
function layers(open) {
  settings.hidden = !open
  $('#layers').setAttribute('aria-expanded', open)
}
$('#layers').onclick = () => layers(settings.hidden)
document.addEventListener('pointerdown', (e) => {
  if (!e.target.closest('#lower')) layers(false)
})

let focused = null,
  globe = false,
  zoom = 1,
  cx = 0.5,
  cy = 0.5,
  w,
  h,
  mw,
  mh,
  radius,
  frame
const clamp = (a, l, h) => Math.max(l, Math.min(a, h))
function reset() {
  focused = null
  zoom = 1
  cx = globe ? 0.405 : 0.5
  cy = 0.5
  draw()
}
function resize() {
  w = surface.clientWidth
  h = surface.clientHeight
  draw()
}
function project(land) {
  const x = land.x / 1200,
    y = land.y / 800
  if (!globe) return [w / 2 + mw * (x - cx), h / 2 + mh * (y - cy)]
  const lon = (x - cx) * TAU * 0.95,
    lat = (0.5 - y) * 2.88,
    tilt = (0.5 - cy) * 2.88
  const u = Math.sin(lon) * Math.cos(lat),
    v = Math.sin(lat),
    z = Math.cos(lon) * Math.cos(lat)
  if (z * Math.cos(tilt) + v * Math.sin(tilt) < 0.13) return null
  return [w / 2 + radius * u, h / 2 - radius * (v * Math.cos(tilt) - z * Math.sin(tilt))]
}
// Orthographic sphere. Each visible pixel is a point on the near hemisphere.
// Inverse camera rotation gives the chart longitude and latitude at that point.
let texture, pixels
const context = sphere.getContext('2d')
function renderSphere() {
  if (!chart.naturalWidth) return
  if (!texture) {
    const source = document.createElement('canvas')
    source.width = chart.naturalWidth
    source.height = chart.naturalHeight
    const ctx = source.getContext('2d')
    ctx.drawImage(chart, 0, 0)
    texture = ctx.getImageData(0, 0, source.width, source.height).data
  }
  const size = Math.round(
    Math.min(radius * 2 * devicePixelRatio, surface.matches('.dragging') ? 500 : 1500),
  )
  if (!pixels || sphere.width !== size) {
    sphere.width = sphere.height = size
    pixels = context.createImageData(size, size)
  }
  const out = pixels.data,
    tilt = (0.5 - cy) * 2.88,
    c = Math.cos(tilt),
    s = Math.sin(tilt)
  const tw = chart.naturalWidth,
    th = chart.naturalHeight,
    base = (cx - 0.5) * 0.95
  for (let j = 0; j < size; j++) {
    const y = 1 - (2 * j + 1) / size
    for (let i = 0; i < size; i++) {
      const x = (2 * i + 1) / size - 1,
        z2 = 1 - x * x - y * y
      if (z2 < 0) continue
      const z = Math.sqrt(z2)
      let u = ((1.5 + base + Math.atan2(x, z * c - y * s) / TAU) % 1) - 0.5
      const v = Math.asin(y * c + z * s) / 2.88
      const a = clamp(Math.min(0.475 - Math.abs(u), 0.5 - Math.abs(v)) * 160, 0, 1)
      const k = 4 * (Math.floor((0.5 - v) * th) * tw + Math.floor((0.5 + u / 0.95) * tw))
      const idx = (j * size + i) * 4,
        light = 0.43 + 0.64 * Math.max(0, z * 0.88 + y * 0.32 - x * 0.39),
        rim = 100 * (1 - z) ** 3
      for (let b = 0; b < 3; b++) {
        const sea = b === 0 ? 19 : 86
        out[idx + b] = (a ? texture[k + b] * a + sea * (1 - a) : sea) * light + rim * (b + 1) * 0.58
      }
      out[idx + 3] = 255
    }
  }
  context.putImageData(pixels, 0, 0)
  sphere.style.cssText =
    'width:' + 2 * radius + 'px;left:' + (w / 2 - radius) + 'px;top:' + (h / 2 - radius) + 'px'
}
function draw() {
  if (!w) return
  mw = Math.max(w, 1.46 * h) * zoom
  mh = Math.max(h, w / 2.05) * zoom
  radius = Math.min(w * 0.47, h * 0.45) * zoom
  if (globe) {
    cx = 0.5 + ((((cx - 0.5) * 0.95 + 1.5) % 1) - 0.5) / 0.95
    cy = clamp(cy, 0, 1)
    renderSphere()
  } else {
    cx = clamp(cx, w / (2 * mw), 1 - w / (2 * mw))
    cy = clamp(cy, h / (2 * mh), 1 - h / (2 * mh))
    chart.style.cssText =
      'width:' +
      mw +
      'px;height:' +
      mh +
      'px;left:' +
      (w / 2 - cx * mw) +
      'px;top:' +
      (h / 2 - cy * mh) +
      'px'
  }
  zoomers[0].disabled = zoom >= 5
  zoomers[1].disabled = zoom <= 1
  const occupied = []
  const boxes = ['#find', '#modes', '#lower', '#rose', '#zoom'].map((sel) => {
    const rect = $(sel).getBoundingClientRect()
    return [
      rect.left + rect.width / 2,
      rect.top + rect.height / 2 - surface.getBoundingClientRect().top,
      rect.width / 2,
      rect.height / 2,
    ]
  })
  // Give a land selected through the index first claim on label space.
  const order = pins.map((_, i) => i)
  if (focused !== null) order.unshift(...order.splice(focused, 1))
  order.forEach((i) => {
    const pin = pins[i]
    const pos = project(spots[i])
    pin.hidden = true
    if (!pos || !Object.values(options)[i < 8 ? 0 : i < 32 ? 1 : 2]) return
    let [x, y] = pos
    if (!globe && zoom === 1 && [1, 3, 4].includes(i)) {
      if (w <= 800) y = Math.max(y, 96)
      else if (i !== 1) y = Math.max(y, 119)
    }
    const big = i < 8,
      rx = big ? 67 : 10,
      ry = big ? 39 : 10
    if (i === focused) {
      x = clamp(x, 80, w - 82)
      y = clamp(y, 110, h - 120)
    }
    pin.classList.toggle('located', i === focused)
    if (x < rx / 2 || x > w - rx / 2 || y < ry || y > h - ry) return
    if (
      i !== focused &&
      [...boxes, ...occupied].some(
        ([a, b, r, t]) => Math.abs(x - a) < r + rx && Math.abs(y - b) < t + ry,
      )
    )
      return
    occupied.push([x, y, rx, ry])
    pin.hidden = false
    pin.style.left = x + 'px'
    pin.style.top = y + 'px'
    pin.classList.toggle('bare', !options['Map labels'])
    pin.classList.toggle('named', !big && zoom > 2 && options['Map labels'])
  })
}
function zoomBy(factor, x = w / 2, y = h / 2) {
  focused = null
  const next = clamp(zoom * factor, 1, 5)
  if (!globe) {
    cx += ((x - w / 2) / mw) * (1 - zoom / next)
    cy += ((y - h / 2) / mh) * (1 - zoom / next)
  }
  zoom = next
  draw()
}
function locate(entry) {
  const layer = entry.category === 'Hidden' ? 2 : lands.indexOf(entry) < 8 ? 0 : 1
  options[Object.keys(options)[layer]] = true
  settings.querySelectorAll('input')[layer].checked = true
  focused = spots.indexOf(entry)
  cx = entry.x / 1200
  cy = entry.y / 800
  zoom = globe ? 1.5 : 2.6
  draw()
  pins[spots.indexOf(entry)].focus({ preventScroll: true })
}
function mode(useGlobe) {
  globe = useGlobe
  $('#atlas').classList.toggle('space', globe)
  chart.hidden = globe
  sphere.hidden = !globe
  Array.from(modes.children).forEach((btn, i) => btn.setAttribute('aria-pressed', Boolean(i) === globe))
  reset()
}
modes.children[0].onclick = () => mode(false)
modes.children[1].onclick = () => mode(true)
zoomers[0].onclick = () => zoomBy(1.35)
zoomers[1].onclick = () => zoomBy(1 / 1.35)
zoomers[2].onclick = $('#rose').onclick = reset
surface.onwheel = (e) => {
  e.preventDefault()
  zoomBy(
    Math.exp(-clamp(e.deltaY, -180, 180) * 0.002),
    e.clientX,
    e.clientY - surface.getBoundingClientRect().top,
  )
}
const pointers = new Map()
let dragged = false
function distance() {
  const [a, b] = pointers.values()
  return Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY)
}
surface.onpointerdown = (e) => {
  if (!pointers.size) dragged = false
  pointers.set(e.pointerId, e)
  e.target.setPointerCapture(e.pointerId)
}
surface.onpointermove = (e) => {
  const last = pointers.get(e.pointerId)
  if (!last) return
  const dx = e.clientX - last.clientX,
    dy = e.clientY - last.clientY
  if (!dragged && Math.hypot(dx, dy) < 4) return
  focused = null
  dragged = true
  surface.classList.add('dragging')
  const dist = pointers.size === 2 ? distance() : 0
  pointers.set(e.pointerId, e)
  if (dist) zoom = clamp((zoom * distance()) / dist, 1, 5)
  else {
    cx -= dx / (globe ? radius * 5 : mw)
    cy -= dy / (globe ? radius * 2.88 : mh)
  }
  cancelAnimationFrame(frame)
  frame = requestAnimationFrame(draw)
}
surface.onpointerup = surface.onpointercancel = (e) => {
  pointers.delete(e.pointerId)
  if (!pointers.size && dragged) {
    surface.classList.remove('dragging')
    draw()
  }
}
surface.addEventListener(
  'click',
  (e) => {
    if (dragged && e.detail) e.stopPropagation()
  },
  true,
)
chart.onload = draw
new ResizeObserver(resize).observe(surface)
