// The Brass Minnow — original two-strain jig in D minor, six eighths to a bar.
;(() => {
  const panel = $('#mixer'),
    toggle = $('#audioButton'),
    music = $('#music'),
    chimes = $('#chimes'),
    volume = $('#volume')
  chimes.checked = state.chimes ?? true
  volume.value = state.volume ?? 45
  let ctx, master, band, clock, beat, next
  function open(visible) {
    panel.hidden = !visible
    toggle.setAttribute('aria-expanded', visible)
  }
  toggle.onclick = () => open(panel.hidden)
  document.addEventListener('pointerdown', (e) => {
    if (!panel.contains(e.target) && !toggle.contains(e.target)) open(false)
  })
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') open(false)
  })
  function unlock() {
    if (!ctx) {
      ctx = new AudioContext()
      master = ctx.createGain()
      master.connect(ctx.destination)
      master.gain.value = volume.value / 100
    }
    if (ctx.state === 'suspended') ctx.resume()
  }
  function tone(bus, time, midi, length, level, wave = 'sine', attack = 0.007) {
    const voice = ctx.createOscillator(),
      env = ctx.createGain()
    voice.type = wave
    voice.frequency.value = 440 * 2 ** ((midi - 69) / 12)
    env.gain.setValueAtTime(0, time)
    env.gain.linearRampToValueAtTime(level, time + attack)
    env.gain.exponentialRampToValueAtTime(0.0001, time + length)
    voice.connect(env).connect(bus)
    voice.start(time)
    voice.stop(time + length + 0.01)
  }
  document.addEventListener(
    'click',
    (e) => {
      if (!chimes.checked || !e.target.closest('button,summary')) return
      unlock()
      tone(master, ctx.currentTime, 81, 0.43, 0.075)
      tone(master, ctx.currentTime + 0.048, 88, 0.59, 0.038)
    },
    true,
  )
  const score = [
    [38, 53, 57, 62, 65, 69, 74, 72, 69],
    [36, 52, 55, 67, 64, 60, 64, 67, 72],
    [34, 50, 53, 70, 69, 65, 62, 65, 67],
    [33, 52, 57, 69, 0, 64, 61, 64, 69],
    [38, 53, 57, 74, 0, 69, 65, 67, 69],
    [41, 53, 57, 72, 69, 65, 60, 65, 69],
    [36, 52, 55, 67, 72, 67, 64, 67, 64],
    [38, 53, 57, 62, 0, 0, 57, 60, 61],
    [41, 53, 57, 77, 76, 74, 72, 69, 72],
    [36, 52, 55, 76, 0, 72, 67, 72, 76],
    [38, 53, 57, 74, 69, 65, 69, 74, 76],
    [34, 50, 53, 77, 0, 74, 70, 69, 65],
    [31, 50, 58, 67, 70, 74, 79, 77, 74],
    [38, 53, 57, 69, 74, 77, 76, 74, 69],
    [33, 52, 57, 73, 69, 64, 69, 73, 76],
    [38, 53, 57, 74, 0, 69, 62, 0, 0],
  ]
  function schedule() {
    const step = 0.214
    if (next < ctx.currentTime) next = ctx.currentTime
    while (next < ctx.currentTime + 0.18) {
      const bar = Math.floor(beat / 6) % score.length,
        pos = beat % 6
      const [root, third, fifth, ...melody] = score[bar],
        note = melody[pos]
      if (pos % 3 === 0) {
        tone(band, next, root + (pos ? 7 : 0), 0.88, 0.17, 'triangle')
        tone(band, next, 38, 0.16, 0.13)
      }
      const string = [root + 12, third, fifth, third, fifth, third][pos]
      tone(band, next, string, 0.63, 0.105, 'triangle')
      tone(band, next, string + 12, 0.27, 0.035)
      if (note) {
        tone(band, next, note, 0.68, 0.115, 'triangle')
        tone(band, next + 0.012, note + 12, 0.3, 0.027)
        if (bar >= 8) tone(band, next, note + 0.04, 0.48, 0.075, 'sine', 0.066)
      }
      beat++
      next += step
    }
  }
  music.onchange = () => {
    toggle.classList.toggle('playing', music.checked)
    if (music.checked) {
      unlock()
      band = ctx.createGain()
      band.connect(master)
      beat = 0
      next = ctx.currentTime + 0.03
      schedule()
      clock = setInterval(schedule, 60)
    } else {
      clearInterval(clock)
      const old = band
      old.gain.setTargetAtTime(0, ctx.currentTime, 0.035)
      setTimeout(() => old.disconnect(), 300)
    }
  }
  chimes.onchange = () => {
    state.chimes = chimes.checked
    persist()
  }
  volume.oninput = () => {
    if (master) master.gain.setTargetAtTime(volume.value / 100, ctx.currentTime, 0.02)
  }
  volume.onchange = () => {
    state.volume = +volume.value
    persist()
  }
})()
