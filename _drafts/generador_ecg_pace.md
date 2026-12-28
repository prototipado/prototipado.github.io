---
title: "Un corazón de nueve nodos para probar marcapasos"
excerpt: "Implementamos en una Raspberry Pi Pico 2 una red reducida de conducción cardíaca que genera potenciales de acción, electrogramas intracavitarios y responde en lazo cerrado a los pulsos de un marcapasos. Con simulaciones interactivas para explorar la conducción y la generación de electrogramas."
categories:
  - Desarrollos
tags:
  - ECG
  - Marcapasos
  - Raspberry Pi Pico
  - Python
toc: true
toc_label: "En esta página"
toc_sticky: true
date: 2026-10-30
last_modified_at: 2026-11-12
---

<!-- AJUSTAR: layout, autor y rutas de imágenes según el _config.yml del sitio. -->

<style>
/* ── Simuladores interactivos – layout adaptado a Minimal Mistakes ── */
.egm-sim {
  border: 1px solid #d0d7de;
  border-radius: 8px;
  padding: 16px;
  margin: 1.4em -1em;
  background: #ffffff;
  box-shadow: 0 1px 4px rgba(0,0,0,0.07);
  color: #24292f;
  font-size: 0.92em;
  box-sizing: border-box;
  overflow: hidden;
}
.egm-sim * { box-sizing: border-box; }
.egm-sim canvas {
  width: 100%;
  display: block;
  background: #fff;
  border: 1px solid #e1e4e8;
  border-radius: 6px;
  margin-top: 12px;
}
.egm-sim label {
  display: flex;
  flex-direction: column;
  gap: 2px;
  margin: 0.4em 0;
  font-weight: 500;
  color: #333;
  font-size: 0.88em;
  line-height: 1.3;
}
.egm-sim input[type=range] {
  width: 100%;
  margin: 2px 0;
  cursor: pointer;
  accent-color: #1473e6;
}
.egm-sim select {
  padding: 4px 8px;
  border: 1px solid #ccc;
  border-radius: 4px;
  background: #fff;
  font-size: 0.9em;
  max-width: 100%;
}
.egm-sim button {
  display: inline-block;
  margin: 0 6px 8px 0;
  padding: 6px 14px;
  font-size: 0.88em;
  font-weight: 600;
  color: #24292f;
  background-color: #f6f8fa;
  border: 1px solid rgba(27,31,36,0.15);
  border-radius: 6px;
  cursor: pointer;
  transition: all 0.15s ease;
}
.egm-sim button:hover {
  background-color: #e8ebee;
  border-color: rgba(27,31,36,0.3);
}
.egm-sim svg {
  width: 100%;
  max-height: 310px;
  display: block;
  margin: 0 auto;
}
/* ── Layout de dos columnas (diagrama + panel) ── */
.egm-row {
  display: flex;
  flex-direction: row;
  align-items: flex-start;
  gap: 16px;
}
.egm-diagram {
  flex: 0 0 200px;
  max-width: 220px;
  background: #fcfcfc;
  border: 1px solid #ebebeb;
  border-radius: 6px;
  padding: 6px;
}
.egm-panel {
  flex: 1 1 250px;
  min-width: 0;
}
/* ── Grilla de controles ── */
.egm-grid-2 {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(min(100%, 200px), 1fr));
  gap: 10px 14px;
  margin: 8px 0;
  padding: 10px 12px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 6px;
}
.egm-grid-2 label {
  flex-direction: row !important;
  align-items: center;
  gap: 6px;
  margin: 0 !important;
  font-weight: normal;
  font-size: 0.88em;
  cursor: pointer;
}
.egm-checkbox-inline {
  display: flex !important;
  flex-direction: row !important;
  align-items: center;
  gap: 6px;
  cursor: pointer;
  margin: 6px 0 !important;
  font-weight: normal !important;
}
/* ── Readout monoespaciado ── */
.egm-readout {
  margin-top: 10px;
  padding: 8px 12px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 6px;
  font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
  font-size: 0.85em;
  line-height: 1.5;
  word-break: break-word;
  overflow-wrap: break-word;
}
.cell-model-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 18px;
  margin: 1.2em 0;
  align-items: start;
}
.cell-model-grid figure { margin: 0; min-width: 0; }
.cell-model-grid img { display: block; width: 100%; height: auto; }
.cell-model-grid figcaption { margin-top: 0.5em; font-size: 0.9em; line-height: 1.45; }
/* ── Responsive: colapsar a 1 columna cuando el espacio es estrecho ── */
@media (max-width: 1024px) {
  .egm-row {
    flex-direction: column;
  }
  .egm-diagram {
    flex: 1 1 auto;
    max-width: 260px;
    width: 100%;
    margin: 0 auto;
  }
}
@media (max-width: 600px) {
  .cell-model-grid { grid-template-columns: 1fr; }
  .egm-sim {
    margin-left: 0;
    margin-right: 0;
    padding: 10px;
    border-radius: 6px;
  }
  .egm-diagram {
    max-width: 100%;
  }
}
</style>
<!-- Motor de simulación compartido (mismas reglas que el firmware) -->
<script>
(function (global) {
  'use strict';
  var DT = 0.5; // ms por tick (2 kHz)
  var VR = 30, VT = 44.5, VO = 131.1, C1 = 40, C2 = 1.6, C3 = 30;
  var RP = 0, ST = 1, UP = 2, ERP = 3, RRP = 4;
  var PHASES = ['RP', 'ST', 'UP', 'ERP', 'RRP'];
  /* ---------- 1. La célula: autómata de 5 estados ---------- */
  function Cell(scale, floorMs) { this.scale = scale; this.floor = floorMs; this.reset(); }
  Cell.prototype.reset = function () {
    this.loc = RP; this.v = 0; this.since = 1e6; this.theta = 0;
    this.last = -1; this.pending = -1;
  };
  // ¿acepta un estímulo en el instante t? (solo RP/RRP y fuera del piso de ERP)
  Cell.prototype.tryTrigger = function (t) {
    if (this.pending >= 0) return false;
    if (this.loc !== RP && this.loc !== RRP) return false;
    if (this.last >= 0 && (t - this.last) + 1e-4 < this.floor) return false;
    this.pending = t;
    return true;
  };
  Cell.prototype.step = function (t) {
    if (this.pending >= 0 && t >= this.pending) {
      if (this.loc === RP || this.loc === RRP) {
        var th = this.since > 0 ? C3 / this.since : 1;
        this.theta = Math.min(1, Math.max(0, th));   // restitución
        this.loc = ST; this.since = 0; this.last = this.pending;
      }
      this.pending = -1;
    }
    switch (this.loc) {
      case RP: this.v = 0; break;
      case ST: this.v = VT; this.loc = UP; break;
      case UP:
        var peak = VO - 80 * this.theta;
        this.v += C1 * DT;
        if (this.v >= peak) { this.v = peak; this.loc = ERP; }
        break;
      case ERP:
        this.v += this.scale * (-0.76 - 0.6 * this.theta) * DT;
        if (this.v <= VR) { this.v = VR; this.loc = RRP; }
        break;
      case RRP:
        this.v -= C2 * DT;
        if (this.v <= 0) { this.v = 0; this.loc = RP; }
        break;
    }
    this.since += DT;
  };
  /* ---------- 2. La red de 9 nodos ---------- */
  var NODE = { SA: 0, RA: 1, LA: 2, AV: 3, HIS: 4, RBB: 5, LBB: 6, RV: 7, LV: 8 };
  var NODE_NAMES = ['SA', 'RA', 'LA', 'AV', 'His', 'RBB', 'LBB', 'RV', 'LV'];
  // [desde, hasta, retardo en ms]; los índices son los "caminos" 0..10
  var PATHS = [[0,1,12],[0,2,25],[1,3,20],[2,3,20],[3,4,120],[4,5,8],
               [4,6,8],[5,7,12],[6,8,15],[1,2,25],[7,8,40]];
  var AV_WINDOW = 30; // ms: RA y LA llegan al AV como un único frente
  function Heart() {
    this.cells = {};
    this.cells[NODE.RA] = new Cell(1.6, 150);
    this.cells[NODE.LA] = new Cell(1.6, 150);
    this.cells[NODE.RV] = new Cell(1.0, 200);
    this.cells[NODE.LV] = new Cell(1.0, 200);
    this.paths = PATHS.map(function (p) { return { from: p[0], to: p[1], delay: p[2], on: true }; });
    this.erp = [0, 0, 0, 250, 200, 200, 200, 0, 0];
    this.rrp = [0, 0, 0, 60, 0, 0, 0, 0, 0];
    this.hr = 72; this.saFailure = false; this.saReset = true;
    this.restart();
  }
  Heart.prototype.restart = function () {
    var k, i;
    this.tick = 0; this.t = 0;
    for (k in this.cells) this.cells[k].reset();
    this.ref = [];
    for (i = 0; i < 9; i++) this.ref.push({ last: -1, has: false, ext: false });
    this.events = []; this.lastAV = -1e9;
    this.nextA = 10;
    this.flash = []; this.block = [];
    for (i = 0; i < 9; i++) { this.flash.push(-1e9); this.block.push(-1e9); }
    this.log = { RA: [], RV: [] };
    this.avExtra = 0; this.lastPR = 0; this.fronts = [];
    this.pulses = 0; this.captures = 0;
  };
  Heart.prototype.setRhythm = function (i) {   // 0 = sinusal normal, 1 = falla del SA
    this.saFailure = (i === 1);
    this.hr = this.saFailure ? 5 : 72;
    this.events = [];
    this.nextA = this.t + 10;
  };
  Heart.prototype.setHr = function (bpm) { this.hr = Math.min(250, Math.max(15, bpm)); };
  Heart.prototype.enqueue = function (node, ev, conduct, external) {
    var i, e;
    if (node === NODE.AV) {
      if (Math.abs(this.lastAV - ev) <= AV_WINDOW) return;      // mismo frente auricular
      for (i = 0; i < this.events.length; i++) {
        e = this.events[i];
        if (e.node === node && Math.abs(e.t - ev) <= AV_WINDOW) {
          if (ev < e.t) e.t = ev;
          e.conduct = e.conduct || conduct; e.ext = e.ext || external;
          return;
        }
      }
    }
    this.events.push({ node: node, t: ev, conduct: conduct, ext: external });
  };
  // devuelve -1 si el nodo rechaza el token, o el retardo extra (ms) si lo acepta
  Heart.prototype.accept = function (node, ev, ext) {
    var st = this.ref[node], cell = this.cells[node], extra = 0;
    if (cell) {
      if (!cell.tryTrigger(ev)) return -1;       // decide el autómata
    } else if (st.has) {
      var iv = ev - st.last, erp = this.erp[node], rrp = this.rrp[node];
      if (iv + 1e-4 < erp) return -1;            // ERP: el token se aniquila
      if (rrp > 0 && iv < erp + rrp) {           // RRP: conduce, pero con retardo decremental
        var frac = Math.min(1, Math.max(0, (iv - erp) / rrp));
        extra = rrp * (1 - frac);
      }
    }
    st.last = ev; st.has = true;
    if (ext) st.ext = true;
    return extra;
  };
  Heart.prototype.deliver = function (node, ev, conduct, ext) {
    var extra = this.accept(node, ev, ext), i, p, atrialToAV;
    if (extra < 0) { this.block[node] = ev; return; }
    this.flash[node] = ev;
    if (node === NODE.AV) { this.lastAV = ev; this.avExtra = extra; }
    if (node === NODE.RA) { this.log.RA.push(ev); if (this.log.RA.length > 80) this.log.RA.shift(); }
    if (node === NODE.RV) {
      var la = this.log.RA;
      if (la.length) this.lastPR = ev - la[la.length - 1];
      this.log.RV.push(ev); if (this.log.RV.length > 80) this.log.RV.shift();
    }
    for (i = 0; i < this.paths.length; i++) {
      p = this.paths[i];
      atrialToAV = (node === NODE.RA || node === NODE.LA) && p.to === NODE.AV;
      if (p.on && p.from === node && (!atrialToAV || conduct)) {
        this.enqueue(p.to, ev + p.delay + extra, conduct, false);
        this.fronts.push({ path: i, t0: ev, t1: ev + p.delay + extra });
      }
    }
  };
  Heart.prototype.netStep = function (now) {
    var due = [], rest = [], i, e;
    for (i = 0; i < this.events.length; i++) {
      e = this.events[i];
      if (e.t <= now + DT * 0.5) due.push(e); else rest.push(e);
    }
    this.events = rest;
    for (i = 0; i < due.length; i++) this.deliver(due[i].node, due[i].t, due[i].conduct, due[i].ext);
  };
  Heart.prototype.step = function () {
    var ids = [1, 2, 7, 8], i;
    if (this.t >= this.nextA) {                       // el scheduler dispara el SA
      this.enqueue(NODE.SA, this.nextA, true, false);
      this.nextA += 60000 / this.hr;
    }
    this.tick++; this.t = this.tick * DT;
    this.netStep(this.t);
    if (this.fronts.length > 40 && (this.tick & 255) === 0) {
      var tt = this.t; this.fronts = this.fronts.filter(function (f) { return f.t1 > tt - 20; });
    }
    for (i = 0; i < 4; i++) this.cells[ids[i]].step(this.t);
  };
  /* ---------- 3. Pulsos del marcapasos (DUT) ---------- */
  Heart.prototype._pace = function (node, conduct) {
    var t = this.t, prev = this.ref[node].last;
    this.pulses++;
    this.enqueue(node, t, conduct, true);
    this.netStep(t);
    var ok = this.ref[node].ext;                      // "captura" = la célula aceptó el estímulo
    this.ref[node].ext = false;
    if (ok) this.captures++;
    return { ok: ok, coupling: prev >= 0 ? t - prev : -1, t: t };
  };
  Heart.prototype.paceAtrial = function () {
    var r = this._pace(NODE.RA, true), t = r.t, tSA = 60000 / this.hr;
    if (!r.ok) return r;
    if (this.saReset) {
      // la próxima activación RA intrínseca cae T_SA después de la captura
      var d = this.paths[0].on ? this.paths[0].delay : 0;
      this.nextA = Math.max(t, t + tSA - d);
    } else if (Math.abs(this.nextA - t) <= 60) {      // comportamiento "legacy"
      this.nextA = t + tSA;
    }
    return r;
  };
  Heart.prototype.paceVentricular = function () { return this._pace(NODE.RV, false); };
  /* ---------- utilidades de dibujo y ejecución ---------- */
  function fit(canvas, cssH) {
    var dpr = global.devicePixelRatio || 1, w = canvas.clientWidth || 600;
    var tw = Math.round(w * dpr), th = Math.round(cssH * dpr);
    if (canvas.width !== tw || canvas.height !== th) { canvas.width = tw; canvas.height = th; }
    canvas.style.height = cssH + 'px';
    var ctx = canvas.getContext('2d'); ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    return { ctx: ctx, w: w, h: cssH };
  }
  // Registro tipo "strip chart": una franja por célula, muestras cada 1 ms
  function Strip(canvas, lanes, windowMs, laneH) {
    this.canvas = canvas; this.lanes = lanes; this.win = windowMs; this.laneH = laneH;
    this.size = windowMs + 10; this.buf = []; this.last = -1;
    for (var i = 0; i < lanes.length; i++) this.buf.push(new Float32Array(this.size));
    this.H = lanes.length * laneH + 14;
  }
  Strip.prototype.push = function (vals, t) {
    var idx = Math.round(t);
    for (var i = 0; i < vals.length; i++) this.buf[i][idx % this.size] = vals[i];
    this.last = idx;
  };
  Strip.prototype.draw = function (tNow, marks) {
    var f = fit(this.canvas, this.H), c = f.ctx, w = f.w, L = this.laneH, i, x, ms, idx, y, m;
    var t0 = tNow - this.win;
    c.fillStyle = '#fff'; c.fillRect(0, 0, w, f.h);
    c.strokeStyle = '#e5e5e5'; c.lineWidth = 1; c.fillStyle = '#999'; c.font = '10px sans-serif';
    for (ms = Math.ceil(t0 / 1000) * 1000; ms <= tNow; ms += 1000) {
      x = (ms - t0) / this.win * w;
      c.beginPath(); c.moveTo(x, 0); c.lineTo(x, f.h - 14); c.stroke();
      c.fillText((ms / 1000) + ' s', x + 2, f.h - 3);
    }
    for (i = 0; i < this.lanes.length; i++) {
      var top = i * L;
      c.strokeStyle = '#eee'; c.beginPath(); c.moveTo(0, top + L); c.lineTo(w, top + L); c.stroke();
      c.fillStyle = this.lanes[i].color; c.font = 'bold 11px sans-serif';
      c.fillText(this.lanes[i].label, 4, top + 12);
      c.strokeStyle = this.lanes[i].color; c.lineWidth = 1.5; c.beginPath();
      var started = false;
      for (x = 0; x < w; x += 1) {
        ms = t0 + x / w * this.win; idx = Math.floor(ms);
        if (idx < 0 || idx > this.last || idx <= this.last - this.size + 2) { started = false; continue; }
        var lo = this.lanes[i].min || 0, hi = this.lanes[i].max || VO;
        y = top + L - 4 - ((this.buf[i][idx % this.size] - lo) / (hi - lo)) * (L - 14);
        if (!started) { c.moveTo(x, y); started = true; } else c.lineTo(x, y);
      }
      c.stroke();
    }
    if (marks) for (i = 0; i < marks.length; i++) {
      m = marks[i]; if (m.t < t0) continue;
      x = (m.t - t0) / this.win * w; y = m.lane * L;
      c.strokeStyle = m.ok ? '#2ca02c' : '#d62728'; c.fillStyle = c.strokeStyle; c.lineWidth = 1;
      c.setLineDash([3, 3]); c.beginPath(); c.moveTo(x, y); c.lineTo(x, y + L); c.stroke(); c.setLineDash([]);
      c.font = 'bold 12px sans-serif'; c.fillText(m.ok ? '●' : '✕', x - 4, y + 12);
    }
  };
  // Bucle de animación: avanza la simulación a velocidad configurable y pausa si no es visible
  function Runner(heart, o) {
    var self = this, acc = 0, last = null;
    this.running = true; this.visible = true; this.speed = function () { return 1; };
    if (o && o.speed) this.speed = o.speed;
    function frame(ts) {
      if (last === null) last = ts;
      var dt = Math.min(ts - last, 50), n, i; last = ts;
      if (self.running && self.visible) {
        acc += dt * self.speed(); n = Math.floor(acc / DT); acc -= n * DT;
        for (i = 0; i < n; i++) { if (o.before) o.before(heart); heart.step(); if (o.after) o.after(heart); }
      }
      if (self.visible && o.frame) o.frame(heart);
      global.requestAnimationFrame(frame);
    }
    if (o.element && global.IntersectionObserver) {
      new global.IntersectionObserver(function (es) { self.visible = es[0].isIntersecting; }).observe(o.element);
    }
    global.requestAnimationFrame(frame);
  }
  global.EGM = { DT: DT, VR: VR, VT: VT, VO: VO, PHASES: PHASES, LOC: { RP: RP, ST: ST, UP: UP, ERP: ERP, RRP: RRP },
                 NODE: NODE, NODE_NAMES: NODE_NAMES, PATHS: PATHS,
                 Cell: Cell, Heart: Heart, Strip: Strip, Runner: Runner, fit: fit };
})(typeof window !== 'undefined' ? window : globalThis);
</script>


## Cuando el generador tiene que escuchar

Esta serie de desarrollos comenzó con un generador de ECG basado en la Raspberry Pi Pico. En aquel [primer post](/desarrollos/generador_ecg/), además de reproducir registros pregrabados y acondicionar las salidas analógicas, anticipamos una necesidad futura: incorporar circuitos de entrada conectados al ADC para detectar pulsos de marcapasos, dejando preparada la plataforma para evaluar dispositivos de estimulación cardíaca.

En las siguientes entregas dimos el salto hacia la generación sintética en tiempo real: primero implementando un modelo de [osciladores no lineales acoplados](/desarrollos/generador_ecg_sintetico_1/) para variar frecuencia y morfología, y luego con un [modelo acoplado por eventos](/desarrollos/generador_ecg_sintetico_2/) que integró señales sincrónicas de ECG y fotopletismografía (PPG).

Sin embargo, todos esos modelos compartían una limitación de fondo: eran generadores de lazo abierto. Emitían señales biológicas hacia afuera, pero eran ciegos a lo que ocurría en el entorno. Para probar un marcapasos hacía falta dar un paso fundamental: que el sistema no solo hable, sino que también **escuche** y responda a los estímulos del dispositivo en lazo cerrado.

El marcapasos sensa la actividad intrínseca del corazón mediante catéteres y decide cuándo disparar un estímulo eléctrico. El simulador, a su vez, debe detectar ese pulso, determinar según el estado refractario del tejido si captura o no a la célula, simular la propagación a través de la red de conducción y sintetizar las señales que el dispositivo recibiría en respuesta: los **electrogramas intracavitarios (EGM)**.

Construimos ese circuito de ida y vuelta en una Raspberry Pi Pico 2: recibe los pulsos del marcapasos bajo prueba, simula la propagación nodo a nodo y genera los EGM bipolares de respuesta.

El modelo toma ideas de trabajos publicados, adaptadas para ejecutarse en tiempo real en un microcontrolador. La red reducida y sus parámetros son decisiones propias del proyecto.

Las simulaciones interactivas de esta página corren en el navegador y permiten experimentar con la propagación, las refractariedades y la formación de los EGM. El firmware implementa exactamente estas mismas reglas en C.

## De dónde sale el modelo

Al estudiar la bibliografía abierta sobre corazones virtuales para probar marcapasos en lazo cerrado aparecen dos grandes familias de modelos que parten de la misma idea base —abstraer el corazón como una red de nodos excitables unidos por caminos de conducción—, pero con niveles de detalle y objetivos diferentes:

- **Modelo UPENN (*Penn Virtual Heart Model*, VHM):** desarrollado en la Universidad de Pensilvania (Jiang, Pajic, Mangharam y colaboradores) con foco en la **verificación formal** (*model checking* en UPPAAL) e implementado también como simulador discreto en MATLAB. Modela cada nodo exclusivamente por su estado lógico de refractariedad (`Rest`, `ERP`, `RRP`) y temporizadores asociados, y cada camino como un autómata de propagación con retardos anterógrados/retrógrados y colisiones (`Idle`, `Ante`, `Retro`, `Double`, `Conflict`). No calcula la forma de onda del potencial de acción intracelular; el EGM se obtiene de manera sintética mediante una atenuación gaussiana según la distancia entre la sonda y la posición del frente sobre el camino.
- **Familia Auckland (Universidad de Auckland / PRETgroup — PACER y UoA-NL):** orientada a la **emulación en tiempo real** y a pruebas *hardware-in-the-loop* (HIL) con marcapasos físicos. Mantiene la estructura de red de nodos y caminos con retardo, pero reemplaza los nodos puramente lógicos por **autómatas híbridos (HIOA)** que integran ecuaciones diferenciales continuas de voltaje por fase (`RP`, `ST`, `UP`, `ERP`, `RRP`) para reproducir la morfología del potencial de acción y su restitución. En el modelo **PACER** (*Paced Automata model for Cardiac Electrophysiology in Real-time*, implementado en Simulink/Stateflow), además de distinguir entre células nodales con automaticidad y miocitos rápidos, se incorpora la síntesis de EGM mediante dipolos en movimiento sobre cada camino activo.

| Aspecto | UPENN (VHM) | Auckland (UoA-NL / PACER) |
|---|---|---|
| **Objetivo principal** | Verificación formal de seguridad y exploración lógica de escenarios | Emulación en tiempo real y validación HIL de marcapasos |
| **Formalismo** | Autómatas de eventos con temporizadores discretos | Autómatas híbridos (fases discretas + ODEs continuas de voltaje) |
| **Estado de cada nodo** | Estado lógico de refractariedad (`Rest`/`ERP`/`RRP`) | Potencial de acción continuo con morfología temporal y restitución |
| **Conducción en caminos** | Máquina de estados por *timers* y colisión de frentes | Retardo de conducción dependiente del estado (con *buffers*/tokens) |
| **Síntesis de EGM** | Gaussiana geométrica según distancia al frente de onda | Potencial eléctrico por dipolo en movimiento hacia los electrodos |

Estos trabajos de referencia vinculan ambas líneas con la arquitectura elegida para nuestro prototipo:

- [Chen et al. (2012), *Quantitative Verification of Implantable Cardiac Pacemakers*](https://www.prismmodelchecker.org/papers/rtss12.pdf): enmarca la evaluación cuantitativa y en lazo cerrado entre corazón virtual y marcapasos, en la misma línea de verificación temporal que los modelos tipo UPENN.
- [Yip et al. (2016), *Towards the Emulation of the Cardiac Conduction System for Pacemaker Testing*](https://arxiv.org/abs/1603.05315): trabajo de Auckland que introduce la formulación celular no lineal (**UoA-NL**) orientada a emulación en tiempo real.
- [Andalam et al. (2017), *A Novel Emulation Model of the Cardiac Conduction System*](https://doi.org/10.1145/3126549): simplifica el modelo híbrido anterior en una celda semi-lineal de cinco estados (**Proposed**) diseñada para reducir costo computacional sin perder la respuesta de restitución.
- [Ai et al. (2017), *An Intracardiac Electrogram Model to Bridge Virtual Hearts and Implantable Cardiac Devices*](https://arxiv.org/abs/1703.01107): propone sintetizar los electrogramas intracavitarios proyectando un dipolo móvil a lo largo de los caminos activos sobre electrodos bipolares.

Para correr en tiempo real sobre una Raspberry Pi Pico 2 no trasladamos literalmente ninguno de los dos paquetes completos —el modelo completo de PACER en Simulink exige integrar múltiples ODEs y *buffers* de forma continua por cada trayecto, mientras que un VHM puro de UPENN carece de formas de onda celulares—. En nuestra implementación en C (y en los simuladores del navegador) adoptamos un **enfoque híbrido**: la red intermedia de nueve nodos (`SA`, `AV`, `His`, `RBB`, `LBB`) y once caminos propaga eventos discretos con temporizadores de retardo y refractariedad (`ERP`/`RRP`) —cercano a la economía computacional de UPENN VHM—, mientras que las cuatro cámaras (`RA`, `LA`, `RV`, `LV`) ejecutan los modelos celulares continuos de Auckland (**Proposed** o **UoA-NL**) y los electrodos virtuales sintetizan los EGM bipolares mediante dipolos en movimiento inspirados en Ai et al. (2017).

### Dos modelos celulares

El firmware y la aplicación permiten elegir entre dos formulaciones celulares: **Proposed** y **UoA-NL**. El nombre **Proposed** viene del paper de Andalam et al. (2017), donde se denomina así al modelo de simplificación celular que proponen frente a formulaciones previas como la de la Universidad de Auckland (**UoA-NL**, Yip et al., 2016).

Los diagramas muestran las fases que usa cada implementación; las curvas comparan una célula ventricular recién estimulada, con el mismo intervalo de tiempo y escala de voltaje. Son salidas simuladas del modelo, no registros clínicos.

Cada fase representa un estado eléctrico de la célula: **RP** (*resting potential*) es el reposo; **ST** (*stimulus*) y **UP** (*upstroke*) son el instante del estímulo y la despolarización; **ERP** (*effective refractory period*) es el período absoluto en que la célula no puede volver a excitarse sin importar la magnitud del estímulo; y **RRP** (*relative refractory period*) es una ventana posterior en que sí puede re-excitarse, pero con mayor umbral y amplitud reducida.

<div class="cell-model-grid">
<figure>
<a href="/assets/images/generador_pace/cardiac-cell-proposed-states.png" class="image-popup" title="Estados del modelo celular Proposed"><img src="/assets/images/generador_pace/cardiac-cell-proposed-states.png" alt="Diagrama de estados del modelo celular Proposed: RP, ST, UP, ERP y RRP." /></a>
<figcaption><strong>Proposed:</strong> cinco estados. Después de ERP hay un período refractario relativo (RRP) antes de volver al reposo.</figcaption>
</figure>
<figure>
<a href="/assets/images/generador_pace/cardiac-cell-uoa-nl-states.png" class="image-popup" title="Estados del modelo celular UoA-NL"><img src="/assets/images/generador_pace/cardiac-cell-uoa-nl-states.png" alt="Diagrama de estados del modelo celular UoA-NL: RP, ST, UP y ERP." /></a>
<figcaption><strong>UoA-NL:</strong> en el firmware, ERP vuelve directamente a RP al alcanzar el nivel de referencia; no hay un estado RRP separado.</figcaption>
</figure>
</div>

<div class="cell-model-grid">
<figure>
<a href="/assets/images/generador_pace/cardiac-cell-proposed-action-potential.png" class="image-popup" title="Potencial de acción simulado con Proposed"><img src="/assets/images/generador_pace/cardiac-cell-proposed-action-potential.png" alt="Potencial de acción ventricular simulado con el modelo Proposed." /></a>
<figcaption><strong>Proposed:</strong> subida lineal y repolarización gradual; el pico depende del estado de restitución.</figcaption>
</figure>
<figure>
<a href="/assets/images/generador_pace/cardiac-cell-uoa-nl-action-potential.png" class="image-popup" title="Potencial de acción simulado con UoA-NL"><img src="/assets/images/generador_pace/cardiac-cell-uoa-nl-action-potential.png" alt="Potencial de acción ventricular simulado con el modelo UoA-NL." /></a>
<figcaption><strong>UoA-NL:</strong> la subida y la repolarización se calculan con las tres variables del modelo. El estímulo discreto del firmware se adapta para alcanzar VT en un paso.</figcaption>
</figure>
</div>

En ambas curvas se usa una célula ventricular en reposo antes del pulso. El piso ERP de la placa limita cuándo puede aceptarse otro estímulo, pero no deforma la curva de potencial.

## Una red de nueve nodos

La red representa el recorrido de la señal desde el nodo sinusal hasta las cámaras cardíacas. Incluye nueve nodos y caminos con retardos configurables; cuatro representan células y los demás organizan la conducción entre ellas:

<figure class="conduction-map" style="margin:1.5rem 0;">
<a href="/assets/images/generador_pace/cardiac-network-heart-real.png" class="image-popup" title="Red de conducción cardíaca de nueve nodos"><img src="/assets/images/generador_pace/cardiac-network-heart-real.png" alt="Vista del corazón con nueve nodos de conducción y los once caminos numerados entre las cámaras y los puntos de conducción." style="display:block;width:100%;height:auto;max-width:760px;margin:0 auto;" /></a>
<figcaption><strong>Figura.</strong> Los números identifican los caminos que podés activar o bloquear en la simulación. RA y LA son las aurículas; RV y LV, los ventrículos. SA, AV, His, RBB y LBB representan puntos de conducción.</figcaption>
</figure>>

### Jugar con los caminos

En la simulación podés seguir el avance de cada señal y ver el potencial de las cuatro cámaras. Probá habilitar o bloquear caminos, y cambiar la frecuencia y los retardos para observar cómo cambia la conducción:

- **Tildá/destildá caminos.** Sin AV→His la aurícula sigue y el ventrículo queda mudo. Sin His→RBB, RV no se activa (y LV sí). Sin His→LBB, LV se activa tarde: llega por el camino 10 desde RV en vez de por su rama.

<style>
#w-red .egm-row{position:relative;display:grid;grid-template-columns:minmax(0,1.2fr) minmax(190px,.85fr);gap:14px;align-items:start;padding-bottom:150px}
#w-red .egm-diagram{grid-column:1;grid-row:1;flex:none;width:100%;max-width:none;min-width:0}
#w-red .egm-diagram svg{width:100%;height:auto;display:block}
#w-red .egm-panel{display:contents}
#w-red .wr-main-controls{grid-column:2;grid-row:1;min-width:0}
#w-red .wr-secondary-controls{position:absolute;top:330px;left:0;width:calc((100% - 14px)*.585);display:grid;grid-template-columns:1fr;gap:6px;padding:8px 10px;margin-top:0;background:#f8fafc;border:1px solid #e2e8f0;border-radius:6px}
#w-red #wr-tg{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:2px 8px}
#w-red #wr-tg label{margin:2px 0!important;font-size:.82em;line-height:1.25}
#w-red .wr-secondary-controls>label{margin:2px 0!important}
#wr-svg text{font-family:'Libertinus Serif','Linux Libertine O','Times New Roman',Times,serif}
@media(max-width:600px){#w-red .egm-row{grid-template-columns:minmax(0,1fr);padding-bottom:0}#w-red .wr-main-controls{grid-column:1;grid-row:2}#w-red .wr-secondary-controls{position:static;grid-column:1;grid-row:3;width:auto}}
</style>
<div class="egm-sim" id="w-red">
<div class="egm-row">
<div class="egm-diagram"><svg id="wr-svg" viewBox="0 0 420 407" role="img" aria-label="Red de nueve nodos sobre un corte del corazón"></svg></div>
<div class="egm-panel">
<div class="wr-main-controls">
<div><button id="wr-n">Ritmo sinusal normal</button><button id="wr-f">Falla del nodo SA</button><button id="wr-p">Pausa</button></div>
<label>Frecuencia auricular: <b id="wr-hr-v"></b> bpm <input type="range" id="wr-hr" min="15" max="250" step="1" value="72"></label>
<label>Retardo AV→His (camino 4): <b id="wr-d4-v"></b> ms <input type="range" id="wr-d4" min="20" max="400" step="5" value="120"></label>
<label>ERP del nodo AV: <b id="wr-erp-v"></b> ms <input type="range" id="wr-erp" min="100" max="600" step="5" value="250"></label>
</div>
<div class="wr-secondary-controls">
<div id="wr-tg"></div>
<label>Velocidad <select id="wr-spd"><option value="0.25">0,25×</option><option value="0.5">0,5×</option><option value="1" selected>1×</option><option value="2">2×</option></select></label>
</div>
</div>
</div>
<canvas id="wr-cv"></canvas>
<div class="egm-readout" id="wr-out"></div>
</div>
<script>
(function () {
  var $ = function (i) { return document.getElementById(i); }, E = window.EGM, h = new E.Heart(), N = E.NODE;
  /* Imagen del corazón (PNG optimizado, 840×813). Podés reemplazarla por una URL propia. */
  var HEART_IMG = '/assets/images/generador_pace/Ilustración anatómica del corazón en corte transversal.png';
  /* Posición de cada nodo sobre la imagen (viewBox 420×407): SA, RA, LA, AV, His, RBB, LBB, RV, LV */
  var pos = [[64,123],[94,255],[255,142],[145,207],[179,225],[184,255],[229,209],[184,293],[290,203]];
  /* Cada nodo: [dx, dy, ancla] de la etiqueta y tipo (a = automático, c = conducción) */
  var lab = [[-11,5,'end'],[-11,5,'end'],[11,5,'start'],[-10,-6,'end'],[-9,17,'end'],[-10,5,'end'],[0,-12,'middle'],[-11,5,'end'],[11,5,'start']];
  var rest = { 0: '#f2aaa6', 3: '#f2aaa6', 4: '#f9d29c', 5: '#f9d29c', 6: '#f9d29c' };
  var fill = { 1: '#1f77b4', 2: '#17a2b8', 7: '#d62728', 8: '#ff7f0e' };
  /* Caminos curvos (punto de control) y desplazamiento de la burbuja con el retardo */
  var ctrl = { 1: [155,49], 3: [211,171], 9: [142,128], 10: [323,329] };
  var boff = { 4: [-8,12], 5: [11,0], 6: [0,-10] };
  var R = 8.5, NS = 'http://www.w3.org/2000/svg', svg = $('wr-svg'), lines = [], labels = [], nodes = [];
  function el(n, a) { var e = document.createElementNS(NS, n); for (var k in a) e.setAttribute(k, a[k]); svg.appendChild(e); return e; }
  function toward(a, b, d) { var dx = b[0] - a[0], dy = b[1] - a[1], L = Math.sqrt(dx * dx + dy * dy) || 1; return [a[0] + dx / L * d, a[1] + dy / L * d]; }
  el('image', { x: 0, y: 0, width: 420, height: 407, href: HEART_IMG });
  var defs = el('defs', {}), mk = document.createElementNS(NS, 'marker');
  mk.setAttribute('id', 'wr-ar'); mk.setAttribute('viewBox', '0 0 10 10'); mk.setAttribute('refX', 8); mk.setAttribute('refY', 5);
  mk.setAttribute('markerWidth', 5); mk.setAttribute('markerHeight', 5); mk.setAttribute('orient', 'auto');
  mk.innerHTML = '<path d="M0 0L10 5L0 10z" fill="context-stroke"/>'; defs.appendChild(mk);
  E.PATHS.forEach(function (p, i) {
    var a = pos[p[0]], b = pos[p[1]], c = ctrl[i], s = toward(a, c || b, R + 2), e = toward(b, c || a, R + 5), d, m;
    if (c) { d = 'M' + s[0] + ' ' + s[1] + ' Q' + c[0] + ' ' + c[1] + ' ' + e[0] + ' ' + e[1]; m = [.25 * s[0] + .5 * c[0] + .25 * e[0], .25 * s[1] + .5 * c[1] + .25 * e[1]]; }
    else { d = 'M' + s[0] + ' ' + s[1] + ' L' + e[0] + ' ' + e[1]; m = [(s[0] + e[0]) / 2, (s[1] + e[1]) / 2]; }
    var o = boff[i] || [0, 0]; m = [m[0] + o[0], m[1] + o[1]];
    lines.push(el('path', { d: d, fill: 'none', stroke: '#e07b00', 'stroke-width': 2.2, 'stroke-linecap': 'round', 'marker-end': 'url(#wr-ar)' }));
    el('circle', { cx: m[0], cy: m[1], r: 8, fill: '#fff', stroke: '#c9a77c', 'stroke-width': .8 });
    labels.push(el('text', { x: m[0], y: m[1] + 2.8, 'font-size': 8, 'font-weight': 700, fill: '#243044', 'text-anchor': 'middle', 'font-family': 'Arial,Helvetica,sans-serif' }));
  });
  E.NODE_NAMES.forEach(function (nm, i) {
    el('circle', { cx: pos[i][0], cy: pos[i][1], r: R, fill: '#fff' });
    nodes.push(el('circle', { cx: pos[i][0], cy: pos[i][1], r: R, fill: '#eee', stroke: '#444', 'stroke-width': 1.2 }));
    var t = el('text', { x: pos[i][0] + lab[i][0], y: pos[i][1] + lab[i][1], 'font-size': 14, 'text-anchor': lab[i][2], fill: '#111', stroke: '#fff', 'stroke-width': 3, 'paint-order': 'stroke', 'stroke-linejoin': 'round' }); t.textContent = nm;
  });
  var tg = [{ l: 'RA/LA→AV (caminos 2 y 3)', p: [2, 3] }, { l: 'AV→His (4)', p: [4] }, { l: 'His→RBB (5)', p: [5] },
            { l: 'His→LBB (6)', p: [6] }, { l: 'RA→LA (9)', p: [9] }, { l: 'RV→LV (10)', p: [10] }];
  tg.forEach(function (g) {
    var lb = document.createElement('label'), cb = document.createElement('input');
    cb.type = 'checkbox'; cb.checked = true; lb.style.display = 'inline-block'; lb.style.marginRight = '10px';
    cb.addEventListener('change', function () { g.p.forEach(function (i) { h.paths[i].on = cb.checked; }); });
    lb.appendChild(cb); lb.appendChild(document.createTextNode(' ' + g.l)); $('wr-tg').appendChild(lb);
  });
  var strip = new E.Strip($('wr-cv'), [{ label: 'RA', color: '#1f77b4' }, { label: 'LA', color: '#17a2b8' },
    { label: 'RV', color: '#d62728' }, { label: 'LV', color: '#ff7f0e' }], 6000, 46);
  function sl(id, fn) { var e = $(id); function u() { $(id + '-v').textContent = e.value; fn(+e.value); } e.addEventListener('input', u); u(); }
  sl('wr-hr', function (v) { if (!h.saFailure) h.setHr(v); });
  sl('wr-d4', function (v) { h.paths[4].delay = v; });
  sl('wr-erp', function (v) { h.erp[N.AV] = v; });
  $('wr-n').onclick = function () { h.setRhythm(0); $('wr-hr').disabled = false; $('wr-hr').value = 72; $('wr-hr-v').textContent = 72; };
  $('wr-f').onclick = function () { h.setRhythm(1); $('wr-hr').disabled = true; $('wr-hr-v').textContent = 5; };
  var run = new E.Runner(h, {
    element: $('wr-cv'), speed: function () { return +$('wr-spd').value; },
    after: function (g) { if ((g.tick & 1) === 0) strip.push([g.cells[1].v, g.cells[2].v, g.cells[7].v, g.cells[8].v], g.t); },
    frame: function (g) {
      strip.draw(g.t);
      g.paths.forEach(function (p, i) {
        lines[i].setAttribute('stroke', p.on ? '#e07b00' : '#d62728'); lines[i].setAttribute('stroke-dasharray', p.on ? '0' : '3 4');
        labels[i].textContent = p.on ? p.delay : '✕';
      });
      for (var i = 0; i < 9; i++) {
        var fa = g.t - g.flash[i], ba = g.t - g.block[i], c = nodes[i];
        if (fill[i]) { c.setAttribute('fill', fill[i]); c.setAttribute('fill-opacity', 0.15 + 0.85 * g.cells[i].v / E.VO); }
        else if (fa < 250 && fa < ba) { c.setAttribute('fill', '#2ca02c'); c.setAttribute('fill-opacity', 1 - fa / 300); }
        else { c.setAttribute('fill', rest[i]); c.setAttribute('fill-opacity', 1); }
        if (ba < 300 && ba < fa) { c.setAttribute('stroke', '#d62728'); c.setAttribute('stroke-width', 3); }
        else { c.setAttribute('stroke', '#444'); c.setAttribute('stroke-width', 1.2); }
      }
      var rate = function (a) { return a.length > 1 && g.t - a[a.length - 1] < 4000 ? (60000 / (a[a.length - 1] - a[a.length - 2])).toFixed(0) + ' bpm' : '—'; };
      var nA = g.log.RA.filter(function (x) { return x > g.t - 10000; }).length, nV = g.log.RV.filter(function (x) { return x > g.t - 10000; }).length;
      $('wr-out').innerHTML = 'RA–RA: <b>' + rate(g.log.RA) + '</b> · RV–RV: <b>' + rate(g.log.RV) + '</b> · aurícula : ventrículo (últimos 10 s) = <b>' + nA + ' : ' + nV + '</b><br>' +
        'RA→RV: <b>' + (nV ? g.lastPR.toFixed(0) : '—') + ' ms</b> · retardo extra del AV (RRP): <b>' + g.avExtra.toFixed(0) + ' ms</b> · <span style="color:#2ca02c">verde</span> = token aceptado, <span style="color:#d62728">borde rojo</span> = token aniquilado';
    }
  });
  $('wr-p').onclick = function () { run.running = !run.running; this.textContent = run.running ? 'Pausa' : 'Seguir'; };
  window.addEventListener('resize', function () { strip.draw(h.t); });
})();
</script>

La regla del AV, en el simulador, es corta:

Una aclaración de honestidad: esto produce **conducción decremental y bloqueo 2:1**, pero no un [Wenckebach](https://es.wikipedia.org/wiki/Bloqueo_auriculoventricular_de_segundo_grado) de libro (PR creciente latido a latido hasta que cae uno). El nodo mide el intervalo entre *llegadas* al AV y esas llegadas, en ritmo regular, son equidistantes: el retardo extra queda constante en vez de acumularse. Es una limitación conocida del modelo actual. Además, el firmware acota la frecuencia sinusal desde la GUI a 200 bpm; para llegar a 2:1 hay que usar el CLI (`set hr` acepta hasta 250).

<figure>
<a href="/assets/images/generador_pace/wenckebach_vs_bloqueo_2_1_simulador.png" class="image-popup" title="Wenckebach clásico y bloqueo 2:1 del simulador"><img src="/assets/images/generador_pace/wenckebach_vs_bloqueo_2_1_simulador.png" alt="Comparación esquemática: en Wenckebach el intervalo PR se alarga hasta que una onda P queda bloqueada; en el patrón 2:1 del simulador se bloquea un impulso de cada dos y el PR de los latidos conducidos permanece constante." /></a>
<figcaption>En Wenckebach el PR se alarga antes del bloqueo; en el patrón 2:1 del simulador, el PR conducido se mantiene constante.</figcaption>
</figure>

## De potenciales a electrogramas

Los potenciales que vimos hasta acá pertenecen a cada célula. Un catéter registra otra cosa: la diferencia de voltaje entre sus dos electrodos mientras avanza la activación por el tejido. A ese registro se lo llama electrograma bipolar; su forma cambia según la posición y la dirección del frente.

Para generar los EGM seguimos la idea de representar cada frente como un dipolo en movimiento. El simulador suma lo que ese frente aporta en los dos electrodos y muestra la diferencia entre ambas mediciones.

La geometría de la demostración es esquemática, no anatómica. Poné la simulación en cámara lenta y observá cómo cambia el EGM ventricular cuando el frente pasa frente a los electrodos. También podés bloquear la conducción hacia los ventrículos y comparar el resultado.

<div class="egm-sim" id="w-egm">
<div class="egm-row">
<div class="egm-diagram"><svg id="we-svg" viewBox="0 0 300 360"></svg></div>
<div class="egm-panel">
<div><button id="we-p">Pausa</button></div>
<label>Frecuencia auricular: <b id="we-hr-v"></b> bpm <input type="range" id="we-hr" min="30" max="150" step="1" value="72"></label>
<label><input type="checkbox" id="we-blk"> Bloquear AV→His (camino 4)</label>
<label>Velocidad <select id="we-spd"><option value="0.1">0,1×</option><option value="0.25" selected>0,25×</option><option value="1">1×</option></select></label>
<div class="egm-readout">Flechas: frentes de activación activos (dipolos). ■ punta (tip) y □ anillo (ring) de cada catéter.</div>
</div>
</div>
<canvas id="we-cv"></canvas>
</div>
<script>
(function () {
  var $ = function (i) { return document.getElementById(i); }, E = window.EGM, h = new E.Heart();
  // Geometría 2D ILUSTRATIVA en cm (no son las coordenadas de egm_model.c)
  var POS = [[-1,7],[-2,4.5],[2.5,5],[0,3],[0,2],[-1.2,.5],[1.2,.5],[-2,-2],[2.5,-1.5]];
  var W = [1, 1, 1, .05, .05, .3, .3, 2.5, 3, .8, 2];             // peso de cada camino (masa de tejido)
  var LEAD = [{ tip: [-2.6, 4.0], ring: [-1.8, 4.6] }, { tip: [-1.6, -2.6], ring: [-0.9, -1.9] }];
  var NS = 'http://www.w3.org/2000/svg', svg = $('we-svg');
  var px = function (x) { return 150 + 28 * x; }, py = function (y) { return 240 - 28 * y; };
  function el(n, a) { var e = document.createElementNS(NS, n); for (var k in a) e.setAttribute(k, a[k]); svg.appendChild(e); return e; }
  E.PATHS.forEach(function (p) { var a = POS[p[0]], b = POS[p[1]];
    el('line', { x1: px(a[0]), y1: py(a[1]), x2: px(b[0]), y2: py(b[1]), stroke: '#ccc', 'stroke-width': 2 }); });
  E.NODE_NAMES.forEach(function (n, i) { el('circle', { cx: px(POS[i][0]), cy: py(POS[i][1]), r: 3, fill: '#999' });
    var t = el('text', { x: px(POS[i][0]) + 6, y: py(POS[i][1]) - 5, 'font-size': 9, fill: '#888' }); t.textContent = n; });
  LEAD.forEach(function (l, i) {
    el('circle', { cx: px(l.tip[0]), cy: py(l.tip[1]), r: 5, fill: '#000' });
    el('circle', { cx: px(l.ring[0]), cy: py(l.ring[1]), r: 5, fill: '#fff', stroke: '#000', 'stroke-width': 1.5 });
    el('line', { x1: px(l.tip[0]), y1: py(l.tip[1]), x2: px(l.ring[0]), y2: py(l.ring[1]), stroke: '#000' });
    var t = el('text', { x: px(l.tip[0]) - 14, y: py(l.tip[1]) + 4, 'font-size': 11, 'font-weight': 'bold' }); t.textContent = i ? 'V' : 'A'; });
  var arrows = []; for (var q = 0; q < 10; q++) arrows.push(el('line', { stroke: '#e6550d', 'stroke-width': 3, 'marker-end': '', visibility: 'hidden' }));
  var dots = []; for (q = 0; q < 10; q++) dots.push(el('circle', { r: 4, fill: '#e6550d', visibility: 'hidden' }));
  // potencial de un dipolo (posición p, dirección unitaria d) en un electrodo e:  cos(phi) / r^2
  function pot(p, d, e) { var rx = e[0] - p[0], ry = e[1] - p[1], r = Math.max(0.4, Math.hypot(rx, ry)); return (d[0] * rx + d[1] * ry) / (r * r * r); }
  function egm(g, lead) {                                          // EGM bipolar = Vtip - Vring
    var v = 0, i, f, P, a, b, L, d, s, p;
    for (i = 0; i < g.fronts.length; i++) {
      f = g.fronts[i]; if (g.t < f.t0 || g.t > f.t1) continue;
      P = g.paths[f.path]; a = POS[P.from]; b = POS[P.to]; L = Math.hypot(b[0] - a[0], b[1] - a[1]);
      d = [(b[0] - a[0]) / L, (b[1] - a[1]) / L]; s = (g.t - f.t0) / (f.t1 - f.t0);
      p = [a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s];
      v += W[f.path] * (pot(p, d, lead.tip) - pot(p, d, lead.ring));
    }
    return v;
  }
  var strip = new E.Strip($('we-cv'), [{ label: 'PA local RA (autómata)', color: '#1f77b4' }, { label: 'EGM auricular (tip−ring)', color: '#08306b', min: -6, max: 9 },
    { label: 'PA local RV (autómata)', color: '#d62728' }, { label: 'EGM ventricular (tip−ring)', color: '#7f0000', min: -14, max: 12 }], 2000, 56);
  $('we-hr').addEventListener('input', function () { $('we-hr-v').textContent = this.value; h.setHr(+this.value); }); $('we-hr-v').textContent = 72;
  $('we-blk').addEventListener('change', function () { h.paths[4].on = !this.checked; });
  var run = new E.Runner(h, {
    element: $('we-cv'), speed: function () { return +$('we-spd').value; },
    after: function (g) { if ((g.tick & 1) === 0) strip.push([g.cells[1].v, egm(g, LEAD[0]), g.cells[7].v, egm(g, LEAD[1])], g.t); },
    frame: function (g) {
      strip.draw(g.t); var k = 0, i, f, P, a, b, s, x, y, L;
      for (i = 0; i < g.fronts.length && k < 10; i++) {
        f = g.fronts[i]; if (g.t < f.t0 || g.t > f.t1) continue;
        P = g.paths[f.path]; a = POS[P.from]; b = POS[P.to]; s = (g.t - f.t0) / (f.t1 - f.t0); L = Math.hypot(b[0] - a[0], b[1] - a[1]);
        x = px(a[0] + (b[0] - a[0]) * s); y = py(a[1] + (b[1] - a[1]) * s);
        arrows[k].setAttribute('x1', x); arrows[k].setAttribute('y1', y);
        arrows[k].setAttribute('x2', x + 16 * (b[0] - a[0]) / L); arrows[k].setAttribute('y2', y - 16 * (b[1] - a[1]) / L);
        arrows[k].setAttribute('visibility', 'visible'); dots[k].setAttribute('cx', x); dots[k].setAttribute('cy', y); dots[k].setAttribute('visibility', 'visible'); k++;
      }
      for (; k < 10; k++) { arrows[k].setAttribute('visibility', 'hidden'); dots[k].setAttribute('visibility', 'hidden'); }
    }
  });
  $('we-p').onclick = function () { run.running = !run.running; this.textContent = run.running ? 'Pausa' : 'Seguir'; };
  window.addEventListener('resize', function () { strip.draw(h.t); });
})();
</script>

En la placa, los EGM se convierten en señales eléctricas para conectarlos al circuito de salida y probarlos con el marcapasos.


## Del simulador al banco de pruebas

La red y los electrogramas se ejecutan en una Raspberry Pi Pico 2. La placa actualiza el modelo y entrega las señales al circuito de salida; también recibe por ADC los pulsos del marcapasos conectado.

La interfaz permite cambiar el ritmo, habilitar o bloquear caminos y observar los potenciales celulares y los electrogramas. Las pruebas automatizadas del firmware comprueban la conducción, los bloqueos y la respuesta a los pulsos de estimulación.

### Prueba del circuito y de las señales

Para validar el funcionamiento del sistema antes de conectar el hardware a un marcapasos clínico, dividimos las pruebas en cuatro etapas sucesivas: la simulación eléctrica de la etapa analógica, la generación controlada de los pulsos de estimulación con un generador de funciones, la medición de las formas de onda en el circuito físico con osciloscopio y la verificación de la respuesta del autómata en la interfaz gráfica.

Comenzamos modelando la etapa de acoplamiento y sensado en LTspice. El esquema permite analizar el comportamiento transitorio del circuito frente a los pulsos de estimulación, verificando los márgenes dinámicos y la respuesta temporal antes de ensamblar el hardware definitivo.

<div class="cell-model-grid">
<figure>
<a href="/assets/images/generador_pace/pace_sim.png" class="image-popup" title="Circuito de prueba en LTspice"><img src="/assets/images/generador_pace/pace_sim.png" alt="Esquema del circuito de prueba simulado en LTspice." /></a>
<figcaption><strong>Circuito en LTspice.</strong> Esquema de la etapa analógica diseñada para acondicionar las señales y capturar los pulsos de estimulación.</figcaption>
</figure>
<figure>
<a href="/assets/images/generador_pace/sim.png" class="image-popup" title="Señales simuladas en LTspice"><img src="/assets/images/generador_pace/sim.png" alt="Formas de onda obtenidas en la simulación del circuito en LTspice." /></a>
<figcaption><strong>Simulación.</strong> Respuesta transitoria del circuito calculada en LTspice ante un estímulo de prueba.</figcaption>
</figure>
</div>

Para emular los pulsos de un marcapasos de forma reproducible en el banco de trabajo, sintetizamos el estímulo de prueba en la computadora y lo transferimos por USB a un generador de funciones arbitrarias UNI-T UTG962E. El equipo genera pulsos con amplitudes y anchos temporales calibrados, representativos de una espiga real de marcapasos.

<figure style="max-width: 580px; width: 100%; margin: 1.8em auto; text-align: center;">
<a href="/assets/images/generador_pace/test_generador.bmp" class="image-popup" title="Pulso de prueba del marcapasos" style="display: inline-block; width: 100%;"><img src="/assets/images/generador_pace/test_generador.bmp" alt="Pulso de prueba del marcapasos, generado con un UTG962E y medido con osciloscopio." style="width: 100%; height: auto; display: block; margin: 0 auto; image-rendering: pixelated; border-radius: 4px; box-shadow: 0 1px 6px rgba(0,0,0,0.12);" /></a>
<figcaption style="margin-top: 0.6em; font-size: 0.9em; text-align: center;"><strong>Estímulo generado.</strong> Señal de prueba enviada desde la PC al generador UTG962E para emular la espiga de estimulación, capturada a la salida con el osciloscopio.</figcaption>
</figure>

Inyectando este pulso en la entrada del circuito montado sobre la placa, medimos las respuestas con el osciloscopio para contrastarlas con los resultados de la simulación. La respuesta dinámica y los niveles de tensión medidos confirman que el circuito físico atenúa y acondiciona la señal de acuerdo con lo previsto en el diseño en LTspice.

<figure style="max-width: 580px; width: 100%; margin: 1.8em auto; text-align: center;">
<a href="/assets/images/generador_pace/test_generador_2.bmp" class="image-popup" title="Señales reales medidas con osciloscopio" style="display: inline-block; width: 100%;"><img src="/assets/images/generador_pace/test_generador_2.bmp" alt="Captura de osciloscopio de las señales reales medidas en el circuito." style="width: 100%; height: auto; display: block; margin: 0 auto; image-rendering: pixelated; border-radius: 4px; box-shadow: 0 1px 6px rgba(0,0,0,0.12);" /></a>
<figcaption style="margin-top: 0.6em; font-size: 0.9em; text-align: center;"><strong>Medición en el circuito.</strong> Formas de onda reales registradas con el osciloscopio sobre la placa física, reproduciendo la respuesta observada en la simulación previa.</figcaption>
</figure>

Finalmente, evaluamos la interacción completa en la interfaz de Python que comunica con la Raspberry Pi Pico 2. En una prueba configurada en modo asístole (donde el nodo sinusal no emite latidos espontáneos), la GUI permite verificar en tiempo real que cada potencial de acción y cada electrograma registrado se originan exclusivamente como respuesta a los estímulos externos detectados.

<figure style="max-width: 720px; width: 100%; margin: 1.8em auto; text-align: center;">
<a href="/assets/images/generador_pace/test_generador.png" class="image-popup" title="GUI de Python con estimulación externa" style="display: inline-block; width: 100%;"><img src="/assets/images/generador_pace/test_generador.png" alt="GUI de Python mostrando potenciales celulares y EGM en modo asístole, disparados por un marcapasos externo." style="width: 100%; height: auto; display: block; margin: 0 auto; border-radius: 4px; box-shadow: 0 1px 6px rgba(0,0,0,0.12);" /></a>
<figcaption style="margin-top: 0.6em; font-size: 0.9em; text-align: center;"><strong>Monitoreo en la GUI de Python.</strong> Visualización en tiempo real del modelo celular y los EGM en modo asístole: al no haber ritmo intrínseco, la conducción cardíaca se dispara únicamente al recibir los pulsos de estimulación.</figcaption>
</figure>

## Alcance del modelo

Esta red sirve para probar la interacción entre un generador y un marcapasos, pero representa sólo una parte de la actividad cardíaca. No incluye la conducción retrógrada ni una anatomía detallada. La geometría usada para sintetizar los electrogramas es ilustrativa y puede calibrarse en el banco; no pretende ser una medición anatómica.

> **Uso previsto:** Este desarrollo está pensado exclusivamente para pruebas internas de laboratorio y ensayos en banco. No constituye un instrumento normalizado ni es apto para certificar dispositivos o realizar ensayos de cumplimiento bajo norma.

## De generar a responder

El generador anterior reproducía una señal. Esta versión agrega una respuesta: el marcapasos puede estimular, la red decide si el impulso se propaga y los electrodos virtuales muestran el resultado como electrogramas. Las simulaciones permiten seguir ese recorrido y probar qué cambia al modificar o bloquear un camino.
