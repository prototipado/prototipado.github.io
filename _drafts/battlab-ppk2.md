---
title: "BattLab PPK2: estimación de autonomía de batería con el Power Profiler Kit II"
author: Equipo del Laboratorio de Prototipado
date: 2026-12-17
lang: es
page_id: battlab-ppk2
permalink: /desarrollos/battlab-ppk2/
categories:
  - Desarrollos
tags:
  - PPK2
  - baterías
  - consumo
  - Python
  - instrumentación
layout: single
toc: true
toc_sticky: true
excerpt: "Aplicación de escritorio que adapta la lógica de perfiles SOC/OCV de BattLab-One al Nordic Power Profiler Kit II (PPK2), sumando barridos de descarga por voltaje y verificación en banco."
---

## De una placa propia inconclusa a reutilizar el PPK2

La necesidad de simular baterías la arrastramos desde hace bastante tiempo en el laboratorio, con múltiples proyectos alimentados por pilas botón CR2032, celdas LiPo o baterías de 9 V. Habitualmente resolvemos las pruebas con una fuente de banco, pero hace tiempo nos cruzamos con **BattLab-One** de Bluebird Labs (licencia MIT), un instrumento abierto pensado para emular distintas químicas de batería y estimar la autonomía de un prototipo.

En aquel momento intentamos hacer una versión propia del hardware reutilizando componentes disponibles en el laboratorio para bajar costos —la placa de la izquierda en la comparativa de abajo—. Sin embargo, nunca llegamos a mandar a fabricar la PCB y el proyecto quedó en pausa.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/pcb_comparativa.png" alt="Comparativa entre la PCB rediseñada en el laboratorio a la izquierda y la placa original BattLab-One a la derecha" caption="A la izquierda, el intento de rediseño propio para aprovechar componentes disponibles en el laboratorio; a la derecha, la placa original BattLab One Production Rev A." class="align-center" %}

Más adelante incorporamos un [Nordic Power Profiler Kit II (PPK2)](https://www.nordicsemi.com/Products/Development-hardware/Power-Profiler-Kit-2) para medir consumos en dispositivos inalámbricos —como en la caracterización eléctrica del [sensor ANGi](/desarrollos/angi_ing_inv/#parte-4-caracterización-eléctrica-y-consumo)—. Aunque la aplicación oficial de Nordic es muy buena para inspeccionar trazas a 100 kSPS desde cientos de nanoamperes hasta 1 A, estimar cuánto dura una batería específica seguía requiriendo pasar los datos por planilla aparte. De ahí surgió la idea de reutilizar el hardware del PPK2 para esta tarea: armamos **BattLab PPK2**, una aplicación de escritorio que conserva los perfiles de batería y la lógica original de BattLab-One, adaptada al PPK2 para trabajar tanto en modo *Source Meter* (alimentando al dispositivo) como *Ampere Meter* (en serie con una fuente externa).

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_verificacion_mixto.png" alt="Interfaz principal de BattLab PPK2 conectada al PPK2 real midiendo 100 ohm en activo y 10 kohm en reposo" caption="Vista principal de BattLab PPK2 conectada al PPK2 físico: fase activa sobre 100 Ω (36,858 mA durante 4 s) y reposo sobre 10 kΩ (0,374 mA durante 10 s) a 3,7 V, arrojando 231,15 h (9,63 días) de autonomía sobre perfil Li-Ion." class="align-center" %}

## Ciclo activo/sleep y perfiles de batería

El flujo de trabajo separa el consumo del dispositivo en dos etapas: una fase **activa** (arranque, muestreo, transmisión de radio o escritura en memoria) y una fase de **sleep** o bajo consumo. Con ambas mediciones se pondera la corriente media de un ciclo completo mediante `I_prom = (I_act · t_act + I_sleep · t_sleep) / (t_act + t_sleep)`, evitando tener que esperar horas reales durante la prueba cuando el ciclo de reposo es periódico.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ciclo_activo_sleep.png" alt="Esquema del ciclo de medición en dos etapas (activa y sleep) y cálculo de corriente promedio" caption="Modelo de ciclo en dos fases: el evento activo y el consumo en reposo se capturan por separado para ponderar la corriente media." class="align-center" %}

Para traducir esa corriente promedio en horas y días de autonomía, el programa utiliza las curvas de tensión en circuito abierto (OCV) y resistencia serie equivalente (ESR) de distintas químicas (`LiIon`, `LiFePO4`, `CR2032`, `CR123`, `AA_AAA`, `NiMH`). Al fijar el voltaje de corte del equipo, se calcula qué fracción de la curva queda por debajo de ese umbral y se descuenta de la capacidad nominal. En nuestro ensayo con perfil Li-Ion de 2600 mAh y corte en 3,20 V, la capacidad utilizable queda en 2496,0 mAh; combinando la captura real sobre 100 Ω a 3,7 V en fase activa (36,858 mA durante 4,00 s) con 10 kΩ en reposo (0,374 mA durante 10,00 s), el promedio ponderado da `10,798 mA` y estima **231,15 h** (**9,63 días**).

{% include figure popup=true image_path="/assets/images/battlab_ppk2/curva_ocv_soc.png" alt="Curva OCV en función del estado de carga (SOC) mostrando el voltaje de corte y la capacidad utilizable" caption="Relación entre la curva OCV de la química elegida y el voltaje de corte para descontar la capacidad que no llega a aprovecharse." class="align-center" %}

Para evaluar cambios de firmware sin repetir mediciones, se puede seleccionar directamente un tramo sobre la gráfica activa y enviarlo a la columna **Optimizado**, ajustando tiempos o corrientes de reposo para ver el impacto al instante. Los perfiles se pueden guardar, exportar y comparar lado a lado para cuantificar la mejora entre dos revisiones.

## Particularidades frente al BattLab-One original

Pasar al PPK2 introduce tres diferencias prácticas en la medición. Primero, el PPK2 realiza autorango automático entre cinco escalas internas, por lo que ya no hace falta seleccionar manualmente una resistencia *shunt* ni calibrar offsets; para evitar picos al conmutar de escala, el cálculo estadístico descarta los primeros milisegundos de cada captura (50 ms en activo y 100 ms en sleep). Segundo, como el PPK2 no tiene la entrada BNC de disparo externo de BattLab-One, la captura activa se dispara por umbral de corriente configurable en flanco ascendente.

La tercera precaución es eléctrica: si el dispositivo bajo prueba queda conectado a la PC mediante un programador (J-Link/SWD) o adaptador UART mientras el PPK2 lo alimenta, parte de la corriente puede retornar por la masa común del USB y evadir el medidor, subestimando el consumo de reposo.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/aislacion_medicion.png" alt="Diagrama que muestra el retorno parásito de corriente cuando el debugger o UART no están aislados" caption="Precaución de montaje: si el DUT comparte referencia a través de un programador o UART conectado a la PC, parte de la corriente evade el PPK2." class="align-center" %}

Es uno de los puntos a mejorar a futuro: incorporar un módulo de aislamiento USB que permita aislar las líneas de datos respecto de la PC entregando suficiente corriente para alimentar el ensayo. Por ahora lo resolvemos en el banco usando una laptop desenchufada (a batería) exclusivamente para el PPK2 y otra computadora para el depurado, o bien conectando únicamente el PPK2 durante la captura sin monitoreo adicional por serie o SWD. Otra alternativa prevista a implementar más adelante es aprovechar los pines digitales de entrada del propio PPK2 para recibir señalización de eventos y estados directamente desde el dispositivo sin introducir lazos de masa externos.

## Barrido de descarga, rampa y brownout

Estimar la autonomía a un único voltaje nominal asume que el consumo del equipo no cambia cuando la batería cae de 4,2 V a 3,2 V, algo que rara vez se cumple en placas con reguladores lineales, convertidores DC-DC o etapas de radio. Para contemplar esa variación incorporamos un **Barrido de descarga** que aprovecha la salida programable del PPK2 (800–5000 mV): calcula la tensión en bornes esperada a lo largo de la curva SOC/OCV/ESR según las celdas en serie y paralelo, mide activo y sleep en cada escalón e integra la autonomía tramo por tramo.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/integracion_barrido.png" alt="Integración por tramos de la autonomía sobre la curva SOC/OCV durante el barrido" caption="Integración por tramos en el barrido de descarga: en lugar de usar un único promedio nominal, cada intervalo ΔQ se divide por la corriente medida en ese escalón de tensión." class="align-center" %}

El barrido admite tres modos: **Escalonado** (recorre los puntos elegidos de la curva), **Rápido** (acorta la ventana de captura en reposo a ~3 s por escalón manteniendo el período real en las ecuaciones, aunque sin reproducir efectos lentos como temperatura o recuperación química) y **Rampa comprimida**, que varía la tensión de salida de forma continua sin detener la captura para registrar cada ciclo y señalar caídas por reinicio o cambios de consumo. Como complemento opcional, **Buscar brownout** desciende el voltaje en pasos configurables hasta detectar una caída abrupta de corriente y propone el último nivel estable como voltaje de corte (previo aviso por el riesgo de corromper memoria no volátil si el equipo escribe durante el apagón).

{% include figure popup=true image_path="/assets/images/battlab_ppk2/rampa_ciclos_100ohm.png" alt="Capturas reales de rampa modulada con 18 ciclos detectados y rutina de brownout sobre carga de 100 ohm" caption="Capturas reales sobre 100 Ω en el PPK2: a la izquierda, rampa descendente (4,00 → 3,85 V) modulando la salida para validar la segmentación de 18 ciclos activo/sleep; a la derecha, barrido descendente de brownout con disparo a 2,20 V (último escalón estable en 2,30 V)." class="align-center" %}

## Verificación en banco con 100 Ω y 10 kΩ

Antes de pasar a placas con microcontroladores reales verificamos el funcionamiento completo del equipo y de la aplicación sobre un PPK2 físico (muestreo a 100 kSPS y perfil Li-Ion de 2600 mAh) usando cargas resistivas puras de **100 Ω** (~37 mA a 3,7 V, representando consumo activo) y **10 kΩ** (~0,37 mA a 3,7 V, representando consumo en reposo).

| Prueba en banco (BattLab PPK2) | Carga 100 Ω | Carga 10 kΩ |
|---|---|---|
| Ley de Ohm (800–3700 mV) | Error ≤ 1,7 % (8,119–37,431 mA) | Error ≤ 1,4 % (0,081–0,372 mA) |
| Ley de Ohm (5000 mV) | 52,459 mA vs 50,000 mA (+4,92 %) | 0,615 mA vs 0,500 mA (+23,00 %) |
| Ajuste lineal I–V | `R = 94,9 Ω` | `R = 8117 Ω` (arrastrado por ≥3,95 V) |
| Barrido escalonado Li-Ion | 65,97 h integrada vs 59,40 h simple (+11,07 %) | 6322,5 h integrada vs 4948,0 h simple (+27,78 %) |
| Barrido rápido Li-Ion | 65,90 h (+10,97 %) | 6322,9 h (+27,71 %) |
| Ciclos en rampa modulada | 18 ciclos detectados | 7 ciclos detectados |
| Brownout y restauración | Último estable 2300 mV / evento 2200 mV → restaura a 37,646 mA | Último estable 2100 mV / evento 2000 mV → restaura a 0,371 mA |

Para contrastar las lecturas de nuestra aplicación frente al software oficial de Nordic, repetimos los escalones de tensión con la app **Power Profiler** sobre las mismas resistencias mientras medíamos la tensión real del bus USB:

| Vout (V) | 100 Ω — Promedio (mA) | 100 Ω — Máx. (mA) | 10 kΩ — Promedio (µA) | 10 kΩ — Máx. (µA) | USB bajo 100 Ω (V) |
|---:|---:|---:|---:|---:|---:|
| 1 | 9,79 | 10,19 | 100 | 104 | 4,85 |
| 2 | 19,71 | 20,10 | 198 | 202 | 4,84 |
| 3 | 30,02 | 30,41 | 299 | 303 | 4,80 |
| 4 | 40,76 | 41,26 | 492 | 525 | 4,71 |
| 5 | 52,53 | 53,06 | 612,1 | 646,9 | 4,62 |

{% include figure popup=true image_path="/assets/images/battlab_ppk2/verificacion_ohm_ppk2.png" alt="Comparativa experimental entre corriente medida con BattLab PPK2, app oficial de Nordic y ley de Ohm teórica para cargas de 100 ohm y 10 kohm" caption="Comparación I–V sobre cargas de 100 Ω (izquierda) y 10 kΩ (derecha): BattLab PPK2 coincide punto a punto con la aplicación oficial de Nordic, incluyendo el salto de +23 % en el rango sub-mA a partir de ~0,39 mA y la desviación a 5 V por caída del bus USB." class="align-center" %}

El contraste con la aplicación oficial descarta un error de nuestra interfaz y apunta a un caso límite propio del hardware. Según la especificación de precisión del PPK2, los rangos automáticos `R1–R4` (`100 nA` a `50 mA`) tienen una tolerancia típica de `±10 %` (más `±2 %` de offset típico), y `R5` (`50 mA` a `1000 mA`) de `±15 %` (`±5 %` de offset). Con **100 Ω**, todas las mediciones cumplen holgadamente dentro de especificación (máximo `+5,06 %` a `5 V`, ya en `R5`, aun con el bus USB cayendo de `4,85 V` a `4,62 V`). Con **10 kΩ**, en cambio, la lectura es muy precisa hasta `3 V` (`≤ 1,4 %`), pero salta a `+23 %` en `4 V` (`492 µA`, con picos de `525 µA`) y `+22,4 %` en `5 V` (`612,1 µA`), justo en el cruce entre los rangos `R2` y `R3` (`500 µA`). Como ambas aplicaciones reproducen exactamente el mismo salto, el desvío responde a la conmutación o ganancia del rango `R3` (o a la tensión real en bornes medida con multímetro, descontando tolerancia de la resistencia) y no al software. Como es lógico al ensayar resistencias puras, el disparo de brownout se produjo por caída óhmica (`I = V/R`) y no por el reinicio de un microcontrolador; el siguiente paso en banco es repetir esta caracterización sobre una placa activa real.

## Repositorio

El código fuente, los perfiles SOC y el instalador para Windows están disponibles en el repositorio [PPK2_BatLife](https://github.com/prototipado/PPK2_BatLife) bajo licencia MIT, manteniendo la atribución original de Bluebird Labs LLC (`BattLab-One`).

<!---->

---

[![Hits](https://hits.sh/prototipado.github.io/desarrollos/battlab-ppk2/.svg)](https://hits.sh/prototipado.github.io/desarrollos/battlab-ppk2/)
