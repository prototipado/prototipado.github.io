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
excerpt: "Aplicación de escritorio para medir consumo con el PPK2 y estimar autonomía mediante perfiles de batería y barridos de voltaje."
---

## Origen del proyecto

En el laboratorio usamos pilas botón, celdas LiPo y otras baterías para prototipos inalámbricos. Conocimos **BattLab-One** de Bluebird Labs, un proyecto abierto bajo licencia MIT para emular perfiles de batería y estimar autonomía. Intentamos rediseñar su placa con componentes disponibles en el laboratorio, pero no llegamos a fabricarla.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/pcb_comparativa.png" alt="Rediseño de PCB y placa original" caption="A la izquierda, el rediseño que quedó sin fabricar; a la derecha, la placa original BattLab-One." class="align-center" %}

Al incorporar un [Nordic Power Profiler Kit II](https://www.nordicsemi.com/Products/Development-hardware/Power-Profiler-Kit-2), surgió la idea de adaptar el flujo de estimación al instrumento disponible. **BattLab PPK2** combina una GUI de escritorio en Python con perfiles SOC/OCV y mediciones de corriente del PPK2.

## Medición y estimación en la GUI

En **Source Meter** el PPK2 alimenta el dispositivo bajo prueba (DUT); en **Ampere Meter** mide corriente con una fuente externa. La aplicación permite capturar actividad y reposo por separado, disparar la captura activa por umbral de corriente o entrada digital y visualizar las trazas y estadísticas. También incluye simulación sin hardware, temas claro y oscuro e interfaz en español e inglés.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_captura_activa.png" alt="Captura activa en la GUI" caption="Captura de actividad en la interfaz. Imagen de demostración de la GUI." class="align-center" %}

La estimación combina las capturas con las duraciones configuradas del ciclo. Para dos estados, el promedio ponderado es `I_prom = (I_act · t_act + I_sleep · t_sleep) / (t_act + t_sleep)`. El perfil de batería aporta la relación entre estado de carga (SOC), tensión en circuito abierto (OCV) y resistencia serie equivalente (ESR). La capacidad utilizable depende del corte configurado.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_resultados.png" alt="Resultados de captura y estimación" caption="Panel de resultados y autonomía de una demostración de la interfaz." class="align-center" %}

La columna **Optimizado** permite explorar cambios de tiempos y corrientes. Los perfiles se pueden guardar, cargar, comparar y exportar. La ayuda integrada explica los controles y las fórmulas.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/gui_comparacion.png" alt="Comparación de perfiles en la GUI" caption="Comparación de perfiles guardados en la interfaz de demostración." class="align-center" %}

## Barrido de descarga y búsqueda de brownout

El barrido actual mide **una corriente media por nivel de voltaje**. La GUI no identifica el estado interno del DUT ni lo pone a dormir o despertar. Para comparar actividad y reposo, prepara cada estado, ejecuta un barrido independiente y guarda sus resultados.

Se configuran voltajes de inicio y fin, velocidad objetivo en mV/s, paso máximo en mV, tiempo de captura y estabilización. El paso máximo limita cuánto cambia la consigna entre niveles. La estabilización deja pasar el transitorio antes de medir. La captura y la espera pueden alargar el barrido respecto a la velocidad objetivo. Existe una opción de estabilización automática.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/barrido_niveles.png" alt="Esquema de niveles de voltaje" caption="Esquema ilustrativo de los niveles de voltaje de un barrido." class="align-center" %}

{% include figure popup=true image_path="/assets/images/battlab_ppk2/barrido_tiempos.png" alt="Ejemplo de tiempos de estabilización y captura" caption="Ejemplo temporal por nivel. Una variación de 25 mV a 5 mV/s corresponde a 5 s de objetivo, sujeto a los tiempos de espera y captura." class="align-center" %}

La integración divide la carga de cada tramo de SOC por la corriente medida en ese tramo y suma las horas. La ventana de resultados muestra corriente frente a voltaje, vida acumulada frente a SOC y una tabla de puntos. Se pueden guardar resultados en JSON o CSV y enviarlos a Optimizado.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/barrido_corriente.png" alt="Ejemplo de corriente frente a voltaje" caption="Curva ilustrativa de corriente por voltaje usada para la integración." class="align-center" %}

**Buscar brownout** reduce la consigna en pasos para detectar una caída relativa de corriente y proponer un corte. Una caída puede tener otras causas, por lo que conviene verificar el comportamiento del DUT. Evita hacer esta prueba durante escrituras a memoria no volátil.

## Verificación en banco

### Cargas resistivas

Los barridos contienen 41 puntos por carga entre 4,2 y 3,2 V de consigna. Comparamos la corriente con I = V/R usando la resistencia nominal.

| Carga | Error medio | Rango de error |
|---|---:|---:|
| 100 Ω | +0,92 % | −0,44 a +2,02 % |
| 1 kΩ | +3,20 % | +2,50 a +4,02 % |
| 10 kΩ | −0,78 % | −1,37 a −0,03 % |
| 50 kΩ | +1,81 % | +1,44 a +2,37 % |
| 70 kΩ | +4,08 % | +3,66 a +4,81 % |
| 100 kΩ | −0,62 % | −0,92 a −0,39 % |

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ensayo_resistencias.png" alt="Error y resistencia aparente por carga" caption="Error y resistencia aparente calculados con la consigna del PPK2." class="align-center" %}

La tensión es la consigna del PPK2 y las resistencias son nominales. Para evaluar precisión absoluta hacen falta referencias independientes.

### Ensayo con MAX17303

El barrido recorre 4,2 a 2,5 V con velocidad objetivo de 50 mV/s, paso máximo de 15 mV y estabilización de 2 s. El historial registra la desactivación del FET de descarga a las 13:19:43 y UVP a las 13:19:46. La muestra anterior a UVP registra 2,6184 V y −27,1875 mA; la siguiente, 2,6544 V y −0,3125 mA.

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ensayo_gauge_uvp.png" alt="Tensión y corriente del gauge con UVP" caption="Registro temporal del gauge y evento UVP." class="align-center" %}

{% include figure popup=true image_path="/assets/images/battlab_ppk2/ensayo_lipo_corriente.png" alt="Corrientes del PPK2 y del gauge" caption="Corriente frente a tensión y SOC estimado." class="align-center" %}

En el PPK2 la corriente permanece por debajo de 1 mA desde 2,625 V de consigna. La estimación integrada es 60,22 h y la simple 51,19 h con 2600 mAh nominales y corte configurado de 3,20 V. Son estimaciones del modelo. Los registros carecen de una marca temporal común para sincronizar exactamente ambos equipos. El análisis reproducible está en `test/analisis.md`.

## Limitaciones y montaje

El voltaje mostrado es la consigna del regulador, que puede diferir de la tensión en el DUT por las caídas en cables y shunts. Las conexiones adicionales de masa por UART o un depurador pueden desviar corriente del PPK2. Verifica la tensión en bornes y revisa las conexiones antes de interpretar los resultados. El proyecto sigue en desarrollo y requiere más validación con equipos y cargas diferentes.

## Repositorio

Código, perfiles, manual y datos de prueba en [PPK2_BatLife](https://github.com/prototipado/PPK2_BatLife), bajo licencia MIT y con atribución a Bluebird Labs LLC por BattLab-One.

---

[![Hits](https://hits.sh/prototipado.github.io/desarrollos/battlab-ppk2/.svg)](https://hits.sh/prototipado.github.io/desarrollos/battlab-ppk2/)
