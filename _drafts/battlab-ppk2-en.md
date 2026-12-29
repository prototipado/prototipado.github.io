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
excerpt: "Desktop application for measuring current with the PPK2 and estimating battery life using battery profiles and voltage sweeps."
---

## Project origins

Our lab uses coin cells, LiPo cells, and other batteries in wireless prototypes. We came across **BattLab-One** by Bluebird Labs, an MIT-licensed project for emulating battery profiles and estimating life. We attempted a board redesign using parts available in the lab, but never fabricated it.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/pcb_comparativa.png" alt="PCB redesign and original board" caption="Left: the unbuilt redesign. Right: the original BattLab-One board." class="align-center" %}

After acquiring a [Nordic Power Profiler Kit II](https://www.nordicsemi.com/Products/Development-hardware/Power-Profiler-Kit-2), we adapted the estimation workflow to the instrument. **BattLab PPK2** combines a Python desktop GUI with SOC/OCV profiles and PPK2 current measurements.

## Measurement and estimation in the GUI

In **Source Meter** mode the PPK2 powers the device under test (DUT). In **Ampere Meter** mode it measures current from an external supply. The app captures activity and sleep separately, supports active triggers on current thresholds or digital inputs, and displays traces and statistics. It also offers hardware-free simulation, light and dark themes, and Spanish and English interfaces.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_captura_activa.png" alt="Active capture in the GUI" caption="Activity capture in the interface, shown in a GUI demonstration." class="align-center" %}

The estimate combines captures with configured cycle durations. For two states, the weighted mean is `I_avg = (I_act · t_act + I_sleep · t_sleep) / (t_act + t_sleep)`. The battery profile relates state of charge (SOC), open-circuit voltage (OCV), and equivalent series resistance (ESR). Usable capacity depends on the configured cutoff.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_resultados.png" alt="Capture and life results" caption="Results and battery-life panel from a GUI demonstration." class="align-center" %}

The **Optimized** column lets users explore changes to timing and current. Profiles can be saved, loaded, compared, and exported. Built-in help explains controls and formulas.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_comparacion.png" alt="Profile comparison in the GUI" caption="Comparison of saved profiles in the demonstration interface." class="align-center" %}

## Discharge sweep and brownout search

The current sweep measures **one mean current per voltage level**. The GUI does not identify the DUT's internal state or put it to sleep or wake it. To compare activity and sleep, prepare each state, run a separate sweep, and save the results.

Settings include start and end voltage, target speed in mV/s, maximum step in mV, capture duration, and settling time. The maximum step limits the setpoint change between levels. Settling allows transients to pass before measurement. Capture and settling can extend the sweep beyond the target timing. Automatic settling is also available.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/barrido_niveles.png" alt="Illustration of voltage levels" caption="Illustrative voltage levels in a sweep." class="align-center" %}

{% include figure popup=true image_path="/assets/images/battlab_ppk2/barrido_tiempos.png" alt="Settling and capture timing example" caption="Timing example per level. A 25 mV change at 5 mV/s corresponds to a 5 s target, subject to settling and capture times." class="align-center" %}

Integration divides the charge in each SOC interval by its measured current and sums the resulting hours. The results window displays current versus voltage, accumulated life versus SOC, and a table of points. Results can be saved as JSON or CSV and sent to Optimized.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/barrido_corriente.png" alt="Example current versus voltage" caption="Illustrative current-versus-voltage curve for integration." class="align-center" %}

**Find brownout** lowers the setpoint in steps to detect a relative current drop and propose a cutoff. A drop can have other causes, so verify the DUT behavior. Avoid this test during nonvolatile memory writes.

## Bench verification

### Resistive loads

The sweeps contain 41 points per load from 4.2 to 3.2 V setpoint. We compare current with I = V/R using nominal resistance.

| Load | Mean error | Error range |
|---|---:|---:|
| 100 Ω | +0.92% | −0.44 to +2.02% |
| 1 kΩ | +3.20% | +2.50 to +4.02% |
| 10 kΩ | −0.78% | −1.37 to −0.03% |
| 50 kΩ | +1.81% | +1.44 to +2.37% |
| 70 kΩ | +4.08% | +3.66 to +4.81% |
| 100 kΩ | −0.62% | −0.92 to −0.39% |

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ensayo_resistencias-en.png" alt="Error and apparent resistance by load" caption="Error and apparent resistance calculated using the PPK2 setpoint." class="align-center" %}

Voltage is the PPK2 setpoint and resistance is nominal. Absolute accuracy requires independent references.

### MAX17303 test

The sweep covers 4.2 to 2.5 V with a target speed of 50 mV/s, a maximum step of 15 mV, and 2 s settling. The history records discharge FET deactivation at 13:19:43 and UVP at 13:19:46. The sample before UVP reports 2.6184 V and −27.1875 mA, followed by 2.6544 V and −0.3125 mA.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ensayo_gauge_uvp-en.png" alt="Gauge voltage and current at UVP" caption="Gauge time series and UVP event." class="align-center" %}

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ensayo_lipo_corriente-en.png" alt="PPK2 and gauge currents" caption="Current versus voltage and estimated SOC." class="align-center" %}

PPK2 current stays below 1 mA from a 2.625 V setpoint onward. Integrated life is 60.22 h and simple life 51.19 h with 2600 mAh nominal capacity and a 3.20 V configured cutoff. These are model estimates. The logs lack a shared timestamp for exact synchronization. The reproducible analysis is in `test/analisis.md`.

## Limitations and setup

The displayed voltage is the regulator setpoint, which can differ from DUT voltage due to drops in cables and shunts. Additional ground paths through UART or a debugger can bypass the PPK2. Check terminal voltage and wiring before interpreting results. The project remains under development and needs further validation across equipment and loads.

## Repository

Source code, profiles, manual, and test data are available in [PPK2_BatLife](https://github.com/prototipado/PPK2_BatLife), under the MIT license with attribution to Bluebird Labs LLC for BattLab-One.

---

[![Hits](https://hits.sh/prototipado.github.io/developments/battlab-ppk2/.svg)](https://hits.sh/prototipado.github.io/developments/battlab-ppk2/)
