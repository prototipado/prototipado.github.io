---
title: "BattLab PPK2: Estimating Battery Life with the Power Profiler Kit II"
author: Prototyping Laboratory Team
date: 2026-12-17
lang: en
page_id: battlab-ppk2
permalink: /developments/battlab-ppk2/
categories:
  - Developments
tags:
  - PPK2
  - batteries
  - power profiling
  - Python
  - instrumentation
layout: single
toc: true
toc_sticky: true
excerpt: "Desktop application adapting BattLab-One's SOC/OCV battery life model to the Nordic Power Profiler Kit II (PPK2), adding voltage discharge sweeps and bench verification."
---

## From an unbuilt custom board to repurposing the PPK2

Simulating batteries has been a recurring need in the lab across projects powered by CR2032 coin cells, LiPo packs, or 9 V batteries. Normally we rely on a benchtop power supply, until some time ago we came across **BattLab-One** by Bluebird Labs (MIT license), an open tool built to emulate battery chemistries and estimate prototype battery life.

At that point we tried designing our own lower-cost hardware variant by reusing components we already had in stock at the lab—shown on the left in the comparison below. However, we never ended up sending that PCB out for fabrication, so the project stalled there.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/pcb_comparativa.png" alt="Comparison between the custom lab PCB redesign on the left and the original BattLab-One board on the right" caption="Left: our attempt at a custom redesign using parts available in the lab; right: the original BattLab One Production Rev A board." class="align-center" %}

Later on, we acquired a [Nordic Power Profiler Kit II (PPK2)](https://www.nordicsemi.com/Products/Development-hardware/Power-Profiler-Kit-2) to measure power draw on wireless devices—such as during the electrical characterization of the [ANGi helmet sensor](/developments/specialized-angi-reverse-engineering/). While Nordic's official software is great for inspecting waveforms at 100 kSPS from hundreds of nanoamps up to 1 A, turning captures into expected life on a specific cell still meant moving numbers into a separate spreadsheet. That sparked the idea to repurpose the PPK2 hardware for this job: we built **BattLab PPK2**, a desktop application that preserves BattLab-One's battery profiles and estimation workflow while adapting it to run on the PPK2 in either **Source Meter** mode (powering the DUT) or **Ampere Meter** mode (inline with an external supply).

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_verificacion_mixto.png" alt="BattLab PPK2 main interface connected to a physical PPK2 measuring 100 ohm active and 10 kohm sleep loads" caption="BattLab PPK2 connected to the physical PPK2: active capture on a 100 Ω resistor (36.858 mA over 4 s) paired with sleep capture on 10 kΩ (0.374 mA over 10 s) at 3.7 V, estimating 231.15 h (9.63 days) on a Li-Ion profile." class="align-center" %}

## Active/sleep cycle and battery profiles

The workflow splits device consumption into two stages: an **active** phase (boot, sampling, radio burst, or memory write) and a **sleep** baseline. Using both captures, the app computes the cycle-weighted average current as `I_avg = (I_act · t_act + I_sleep · t_sleep) / (t_act + t_sleep)`, avoiding the need to sit through hours of idle time when duty cycles are periodic.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ciclo_activo_sleep.png" alt="Diagram of the two-phase active and sleep measurement cycle and weighted average current formula" caption="Two-phase duty-cycle model: active bursts and low-power sleep current are captured separately and combined analytically." class="align-center" %}

To turn average current into estimated hours and days, the tool uses open-circuit voltage (OCV) and Equivalent Series Resistance (ESR) discharge curves across common chemistries (`LiIon`, `LiFePO4`, `CR2032`, `CR123`, `AA_AAA`, `NiMH`). Given the device cutoff voltage, it determines what fraction of the curve sits below that threshold and subtracts it from nominal capacity. In our bench run on a 2600 mAh Li-Ion profile with a 3.20 V cutoff, usable capacity comes out to 2496.0 mAh; combining the real active capture on 100 Ω at 3.7 V (36.858 mA over 4.00 s) with 10 kΩ in sleep (0.374 mA over 10.00 s) yields `I_avg = 10.798 mA` and **231.15 hours** (**9.63 days**).

{% include figure popup=true image_path="/assets/images/battlab_ppk2/curva_ocv_soc.png" alt="OCV vs. State of Charge (SOC) curve showing cutoff voltage and usable capacity" caption="Mapping the selected chemistry's OCV curve against the cutoff voltage to isolate usable battery capacity." class="align-center" %}

To evaluate firmware tweaks without repeating hardware measurements, any interval on the active waveform can be dragged and sent straight into the **Optimized** column, adjusting sleep current or active duration to preview battery-life impact right away. Profiles can also be saved, exported, and compared side by side across two revisions.

## Differences from the original BattLab-One

Moving to the PPK2 introduces three practical differences in measurement. First, the PPK2 handles auto-ranging automatically across five internal scales, eliminating the manual shunt selector and offset calibration; to skip switching transients, statistics discard a leading margin (50 ms in active mode, 100 ms in sleep). Second, since the PPK2 lacks BattLab-One's external BNC trigger input, active capture triggers via a configurable rising-edge current threshold.

The third consideration is electrical: if the device under test stays wired to the host PC through an unisolated programmer (J-Link/SWD) or UART adapter while powered by the PPK2, part of the return current can leak through the PC USB ground path and bypass the meter, underreporting sleep draw.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/aislacion_medicion.png" alt="Diagram illustrating unintended current return paths when debugger or UART lines are not isolated" caption="Bench wiring precaution: shared ground paths through an unisolated debugger or UART adapter divert current away from the PPK2." class="align-center" %}

Improving this setup is one of our planned next steps, specifically adding a USB isolation module capable of isolating PC data lines while still supplying enough current for the test setup. For now, we work around it on the bench either by running the PPK2 from an unplugged laptop on battery while debugging from a second machine, or by connecting only the PPK2 during capture without simultaneous serial or SWD monitoring. Looking ahead, we also plan to use the PPK2's digital input pins to monitor state transitions and event markers directly from the device without introducing external ground loops.

## Discharge sweeps, ramps, and brownout search

Estimating battery life at a single nominal voltage assumes current draw remains constant as the cell drops from 4.2 V to 3.2 V, which rarely holds for linear regulators, DC-DC converters, or RF stages. To capture voltage dependence, we added a **Discharge sweep** built around the PPK2's programmable supply (800–5000 mV): it computes terminal voltage along the SOC/OCV/ESR curve for series/parallel cell configurations, measures active and sleep at each step, and integrates runtime piecewise.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/integracion_barrido.png" alt="Piecewise battery life integration across the SOC/OCV discharge curve" caption="Piecewise integration during a discharge sweep: each charge slice ΔQ is divided by the average current measured at that voltage step." class="align-center" %}

Three sweep modes target different trade-offs: **Stepped** walks through selected curve points, **Fast** trims sleep capture windows to ~3 s per step while computing with the real sleep period (without reproducing slow effects such as thermal drift or cell recovery), and **Compressed ramp** sweeps supply voltage continuously without halting acquisition to log each cycle and flag resets or behavioral shifts. Optionally, **Find brownout** steps voltage downward until current drops abruptly, reporting the last stable rail as a candidate cutoff voltage (after confirming a warning regarding non-volatile memory writes during brownout).

{% include figure popup=true image_path="/assets/images/battlab_ppk2/rampa_ciclos_100ohm-en.png" alt="Real hardware captures of modulated ramp cycles (18 detected) and brownout search routine on a 100 ohm load" caption="Real PPK2 captures on a 100 Ω resistor: left shows a descending ramp (4.00 → 3.85 V) modulating output power to validate 18-cycle segmentation; right shows the descending brownout routine triggering at 2.20 V (last stable step at 2.30 V)." class="align-center" %}

## Bench verification on 100 Ω and 10 kΩ loads

Before testing active microcontroller boards, we verified the instrument and application end to end on a physical PPK2 (100 kSPS, 2600 mAh Li-Ion profile) across pure resistive loads of **100 Ω** (~37 mA at 3.7 V, active-current range) and **10 kΩ** (~0.37 mA at 3.7 V, sleep-current range).

| Bench test (BattLab PPK2) | 100 Ω Load | 10 kΩ Load |
|---|---|---|
| Ohm's Law (800–3700 mV) | Error ≤ 1.7% (8.119–37.431 mA) | Error ≤ 1.4% (0.081–0.372 mA) |
| Ohm's Law (5000 mV) | 52.459 mA vs 50.000 mA (+4.92%) | 0.615 mA vs 0.500 mA (+23.00%) |
| Linear I–V fit | `R = 94.9 Ω` | `R = 8117 Ω` (skewed by ≥3.95 V) |
| Stepped Li-Ion sweep | 65.97 h integrated vs 59.40 h simple (+11.07%) | 6322.5 h integrated vs 4948.0 h simple (+27.78%) |
| Fast Li-Ion sweep | 65.90 h (+10.97%) | 6322.9 h (+27.71%) |
| Modulated ramp cycles | 18 cycles detected | 7 cycles detected |
| Brownout & voltage restore | Last stable 2300 mV / event 2200 mV → restores to 37.646 mA | Last stable 2100 mV / event 2000 mV → restores to 0.371 mA |

To benchmark our readings against Nordic's official **Power Profiler** application, we stepped through the same resistive loads in the official app while monitoring the USB supply rail:

| Vout (V) | 100 Ω — Avg (mA) | 100 Ω — Max (mA) | 10 kΩ — Avg (µA) | 10 kΩ — Max (µA) | USB under 100 Ω (V) |
|---:|---:|---:|---:|---:|---:|
| 1 | 9.79 | 10.19 | 100 | 104 | 4.85 |
| 2 | 19.71 | 20.10 | 198 | 202 | 4.84 |
| 3 | 30.02 | 30.41 | 299 | 303 | 4.80 |
| 4 | 40.76 | 41.26 | 492 | 525 | 4.71 |
| 5 | 52.53 | 53.06 | 612.1 | 646.9 | 4.62 |

{% include figure popup=true image_path="/assets/images/battlab_ppk2/verificacion_ohm_ppk2-en.png" alt="Experimental comparison between BattLab PPK2, the official Nordic app, and theoretical Ohm's law for 100 ohm and 10 kohm loads" caption="I–V comparison across 100 Ω (left) and 10 kΩ (right): BattLab PPK2 matches Nordic's official application point for point, including the +23% sub-mA range jump above ~0.39 mA and the 5 V USB rail droop." class="align-center" %}

Benchmarking against the official application rules out a bug in our GUI and points to a hardware edge case. Under the PPK2's published accuracy spec, automatic ranges `R1–R4` (`100 nA` to `50 mA`) are rated at `±10%` typical (plus `±2%` typical offset), while `R5` (`50 mA` to `1000 mA`) is rated at `±15%` (`±5%` offset). On **100 Ω**, every point stays comfortably within spec (peaking at `+5.06%` at `5 V` in `R5`, even as the USB rail sags from `4.85 V` to `4.62 V`). On **10 kΩ**, however, readings are accurate up to `3 V` (`≤ 1.4%`), then jump to `+23%` at `4 V` (`492 µA`, peaking at `525 µA`) and `+22.4%` at `5 V` (`612.1 µA`), right at the `500 µA` boundary between ranges `R2` and `R3`. Because both applications show the exact same step, the offset stems from `R3` auto-ranging or gain calibration (alongside real terminal voltage and resistor tolerance to be isolated with a multimeter) rather than our software. Naturally, with passive resistors the brownout routine triggered from ohmic current drop (`I = V/R`) rather than a microcontroller reset; validating the full flow on an active target board is the next bench step.

## Repository

The source code, SOC profiles, and Windows build scripts are available in the [PPK2_BatLife repository](https://github.com/prototipado/PPK2_BatLife) under the MIT license, preserving attribution to Bluebird Labs LLC (`BattLab-One`).

<!---->

---

[![Hits](https://hits.sh/prototipado.github.io/developments/battlab-ppk2/.svg)](https://hits.sh/prototipado.github.io/developments/battlab-ppk2/)
