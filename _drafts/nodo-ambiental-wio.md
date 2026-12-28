---
title: "Dashboard en Wio Terminal para el nodo ambiental (y qué aprendimos probando agentes de IA en CAD)"
author: Equipo del Laboratorio de Prototipado
date: 2026-12-10
lang: es
page_id: nodo-ambiental-wio
permalink: /tutorial/nodo-ambiental-wio/
categories:
  - Proyecto
  - Tutorial
tags:
  - Wio Terminal
  - calidad del aire
  - monitoreo ambiental
  - ESP32-C6
  - Arduino
layout: single
toc: true
toc_sticky: true
excerpt: "Implementación de una pantalla de escritorio en Seeed Wio Terminal conectada por Wi-Fi al nodo ambiental del laboratorio. Además, documentamos nuestras primeras pruebas explorando agentes y herramientas de IA para idear su soporte 3D, antes de cerrar la versión definitiva modelada a mano para imprimir."
---

## Una pantalla dedicada en el banco de trabajo

En el [post anterior sobre el nodo ambiental](https://prototipado.github.io/tutorial/nodo-ambiental/) contamos cómo armamos el monitor de calidad del aire para el laboratorio. Aunque el dispositivo incluye un tablero web accesible desde la red local, en la práctica sirve más para configurar parámetros o bajar los registros que para mirar el estado del aire en el día a día: cuando uno está trabajando con las impresoras o el cortador láser, rara vez abre una pestaña en el navegador solo para chequear el CO₂.

Para tener esa información a la vista sin depender de una PC o del celular, armamos un visor de escritorio usando una **[Seeed Wio Terminal](https://www.seeedstudio.com/Wio-Terminal-p-4509.html)**. Como ya trae pantalla LCD a color (320×240), Wi-Fi, joystick, botones y buzzer en una sola carcasa, encajaba bien para dejarla sobre una mesa mientras el nodo sensor sigue montado en su lugar de medición.

## Arquitectura general y comunicación

La idea fue no complicar el funcionamiento del nodo ambiental ni poner en riesgo el registro continuo en tarjeta SD. El nodo sigue midiendo normalmente y guarda en memoria RAM un historial reciente (un buffer rápido para la última hora y otro más espaciado que alcanza hasta 24 horas) que publica como consultas de solo lectura en la red local del laboratorio.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/arquitectura_sistema_red_nodo_visor.png" alt="Arquitectura general del sistema entre el nodo ambiental ESP32-C6 y el visor Wio Terminal" caption="Arquitectura general: el nodo ambiental mantiene el registro principal y expone lecturas por HTTP local que el Wio Terminal consulta por Wi-Fi." class="align-center" %}

La comunicación funciona siempre por iniciativa del Wio Terminal mediante *polling* HTTP sobre la red Wi-Fi de 2,4 GHz. El nodo nunca abre conexiones hacia la pantalla ni lleva registro de qué visores están conectados: simplemente responde pedidos puntuales con las mismas credenciales básicas que usa la interfaz web.

Cada cinco segundos el Wio pide la última medición para mantener actualizados los valores en vivo, y cada treinta segundos solicita los datos históricos o el resumen del día según la pantalla que esté abierta. Si el nodo deja de contestar o los datos quedan viejos, la pantalla muestra *"Sin datos..."* sin trabar los botones, y si se corta el Wi-Fi reintenta reconectarse cada diez segundos por su cuenta.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/diagrama_secuencia_protocolo.png" alt="Diagrama de secuencia del protocolo de polling HTTP entre Wio Terminal y nodo ambiental" caption="Secuencia de comunicación: consultas periódicas de datos en vivo, historial y estadísticas, junto con el manejo de desconexiones." class="align-center" %}

## Pantallas, controles y comportamiento del visor

En el Wio Terminal la información se reparte en cuatro pantallas que se recorren con el joystick hacia izquierda o derecha: una vista principal en vivo (CO₂, temperatura, humedad, material particulado, VOC y NOₓ), una gráfica de CO₂ con umbrales de alerta, gráficas de temperatura y humedad, y un resumen con mínimos, actuales y máximos de las últimas 24 horas.

| Pantalla | Contenido | Actualización |
|---|---|---|
| 0 | Mediciones en vivo (CO₂, T, HR, PM1/2.5/4/10, VOC y NOₓ) | Cada 5 s |
| 1 | Gráfica temporal de CO₂ con umbrales y extremos | Cada 30 s |
| 2 | Gráficas de temperatura y humedad | Cada 30 s |
| 3 | Resumen de hasta 24 h (mínimo, actual y máximo) | Cada 30 s |

{% include figure popup=true image_path="/assets/images/env_node_dashboard/todas_las_pantallas_x2.png" alt="Mockup de las cuatro pantallas del dashboard en el Wio Terminal: vista en vivo, gráfica de CO₂, gráficas de temperatura y humedad, y resumen diario" caption="Mockup de las cuatro vistas diseñadas para el Wio Terminal: lecturas en vivo, curva de CO₂ con umbrales, evolución de temperatura y humedad, y tabla resumen de 24 h." class="align-center" %}

Con el joystick hacia arriba o abajo se cambia la ventana de tiempo de las gráficas (15 minutos, 1 hora, 6 horas o 24 horas). Los tres botones superiores quedan para funciones rápidas: silenciar la alarma sonora, forzar una actualización inmediata y apagar o encender la luz de la pantalla. También dejamos un modo de prueba con datos simulados que nos permitió ajustar colores, tipografías y alertas en el escritorio sin depender de tener el nodo conectado.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/diagrama_flujo_firmware.png" alt="Diagrama de flujo del firmware del visor Wio Terminal" caption="Flujo general del visor en el Wio Terminal: lectura de controles en cada ciclo, refresco periódico contra el nodo y recuperación ante fallas." class="align-center" %}

Como todo el historial que alimenta las gráficas rápidas vive únicamente en la RAM del nodo, si el equipo se reinicia esas curvas arrancan de cero (aunque los archivos CSV completos siguen a salvo en la microSD). Además, el reloj en la barra superior aparece recién cuando el nodo logra sincronizar la hora por red, y toda la comunicación corre por HTTP dentro de la red local del laboratorio.

## Primeras pruebas de diseño del soporte asistido por IA

Tener el visor funcionando sobre la mesa deja evidente otro problema práctico: apoyado horizontalmente es incómodo de leer desde lejos, y el cable USB-C tira de la carcasa o queda expuesto a golpes. Necesitábamos un soporte inclinado que lo mantenga estable, deje espacio abajo para el conector USB-C y no tape ni el joystick, ni los botones superiores, ni la salida del buzzer.

En muchos de los proyectos que encaramos en el laboratorio, el dispositivo terminado no es necesariamente el fin último: es probable que más adelante lo reconvirtamos o reutilicemos para otra cosa. Funciona más bien como una excusa para aprender e incorporar nuevas tecnologías, herramientas o técnicas de fabricación. En esta oportunidad, un soporte de escritorio parecía lo suficientemente acotado y sencillo como para empezar a explorar el diseño mecánico asistido por IA.

Empezamos pasándole a Gemini cuatro fotos del Wio Terminal junto con las restricciones básicas del soporte (inclinación de unos 30°, paso para el cable y acceso a los controles) y pidiéndole algunas ideas posibles.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/pompt_gemini.png" alt="Prompt inicial enviado a Gemini junto con cuatro vistas de referencia del Wio Terminal" caption="Prompt inicial en Gemini con las fotos de referencia del Wio Terminal y las restricciones de inclinación, cableado y acceso a controles." class="align-center" %}

Gemini devolvió cuatro propuestas conceptuales bastante distintas —cuna abierta, estructura tipo marco en A, pedestal elevado y placa trasera— que sirvieron para comparar proporciones antes de abrir el CAD.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_propuesta_1.png" alt="Cuatro propuestas conceptuales de soporte generadas por Gemini" caption="Primeras cuatro alternativas conceptuales propuestas por Gemini para el soporte." class="align-center" %}

A partir de una combinación de cuna abierta elevada a 30° con paso trasero para el cable e impresión sin soportes, le pedimos refinar las vistas frontal y trasera y generar también un plano acotado como referencia geométrica.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_propuesta_2.png" alt="Concepto híbrido refinado con vistas frontal y trasera y guía de cableado" caption="Concepto elegido: cuna abierta a 30° con ~45 mm de despeje inferior para el USB-C y guía trasera para el cable." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_plano.jpg" alt="Plano técnico acotado generado por Gemini con vistas ortogonales e isométrica" caption="Plano acotado generado por Gemini como guía de partida para llevar el diseño al CAD." class="align-center" %}

Para pasar de las imágenes a un sólido imprimible probamos cinco caminos distintos. Primero le pedimos a Gemini prompts detallados de especificaciones y los fuimos iterando dentro del chat que incluye Autodesk Fusion 360; después de un par de idas y vueltas para afinar el diseño, terminó generando una pieza bastante cercana a lo buscado.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/Geminis_Autodesk.png" alt="Soporte generado mediante el chat integrado de Autodesk Fusion 360 a partir de prompts detallados" caption="Resultado en Autodesk Fusion 360 usando su chat integrado a partir de los prompts detallados generados con Gemini." class="align-center" %}

El modelo de Gemini es Hydrogen 4. El Asistente de Autodesk no depende de un único LLM independiente. En su lugar, emplea una capa de orquestación de IA de Autodesk que distribuye las tareas de forma dinámica entre los modelos propios de Autodesk —como modelos CAD neuronales y modelos especializados en geometría o simulación— y LLM de terceros, incluidos modelos de OpenAI.

También intentamos generar con Gemini un script en Python para correrlo directamente en Fusion 360. Incluso después de varias rondas de correcciones, no se logró nada mejor que una pieza rota, con partes desconectadas y no funcional.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_fusion_script.png" alt="Pieza rota generada en Fusion 360 mediante script en Python creado con Gemini" caption="Prueba con script de Python en Fusion 360 generado por Gemini: tras múltiples intentos siguió dando una pieza rota." class="align-center" %}

Luego probamos OpenCode combinado con DeepSeek V4.1 y **[SolidCraft](https://solidcraft.io/)** partiendo del mismo prompt detallado de especificaciones. En ese caso sí se llegó a un soporte sólido y funcional, aunque estéticamente bastante lejos del concepto original.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/opencode_DeepSeek_solidcraft.png" alt="Soporte funcional generado con OpenCode, DeepSeek y SolidCraft" caption="Soporte generado con OpenCode, DeepSeek y SolidCraft: funcional para apoyar el Wio Terminal, pero lejos de la estética buscada." class="align-center" %}

Al pasarle después a DeepSeek las imágenes que había generado Gemini para que intentara acercarse a esa estética, el modelo planteó una segunda versión tipo marco en A (`Soporte_Wio_v2`). Durante esa iteración apareció un problema típico de este tipo de flujo: el razonamiento circular del agente. Antes de ejecutar una operación en el CAD, encadenaba verificaciones, dudas sobre sistemas de coordenadas y replanteos sucesivos sobre esa nueva versión. Más allá de no avanzar sobre la pieza, ese ir y venir trae otro problema concreto: dispara el consumo de tokens y provoca un crecimiento irrestricto del contexto, que termina penalizando la calidad de las respuestas siguientes:

```text
Let me confirm with the second box to be safe...
So: design V2 in the local frame with all functional surfaces...
But the user's viewport: ...
Hmm, so the design ...
Let me sanity-check the Wio's current lowest point in world:...
Now, the plan is solid. ...
However, there's a subtlety...
But wait: ...
Hmm, but is the Wio's rotation exactly 60°?...
Hmm wait, that doesn't make sense...
Wait, but the device's bottom edge relative to the desk:...
Actually, wait....
But given the complexity and risk, maybe a smarter approach: keep v1's proven functional core...
Let me now verify the current clearance and then start building...
One more consideration:...
Hmm, wait: the earlier measure after the move:...
Let me now check...
Let me also plan the parameters: should I use the user parameters...
Wait, I was going to ...
But hold on: since the final world frame IS the (X,t,s+56.663) frame...
Hold on: is the front wall blocking the device's front (screen)?...
But the wall's top edge at Z=0 local:...
```

Cuando finalmente avanzó con la construcción, generó esta segunda variante algo más estilizada y cercana a la forma en A de referencia, aunque todavía lejos del acabado deseado.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/opencode_DeepSeek_solidcraft_v2.png" alt="Segunda versión más estilizada generada por DeepSeek en SolidCraft tras recibir las imágenes de Gemini" caption="Segunda iteración con OpenCode, DeepSeek y SolidCraft (`Soporte_Wio_v2`) luego de pasarle las imágenes conceptuales generadas por Gemini." class="align-center" %}

Como cuarta alternativa, conectamos OpenCode (usando DeepSeek) directamente a un servidor MCP de Fusion 360. Con ese enfoque se logró un soporte limpio, de bordes redondeados y funcional para sostener el Wio Terminal con el ángulo de inclinación buscado y paso libre para el cable inferior, aunque con una base abierta en dos brazos que todavía difiere de la estructura triangular cerrada del concepto original.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/DeekSeek_opencode_MCP.png" alt="Soporte generado conectando OpenCode y DeepSeek con un servidor MCP de Fusion 360" caption="Modelo obtenido en Fusion 360 conectando OpenCode (DeepSeek) mediante un servidor MCP: estructura limpia y funcional, aunque distinta de la geometría en A del concepto inicial." class="align-center" %}

Como quinta alternativa, aprovechando la facilidad que tienen los LLM para escribir código, les pedimos directamente scripts en **[OpenSCAD](https://openscad.org/)** para generar el soporte con Claude Sonnet 5.5, Gemini 4 Hydrogen y ChatGPT GPT-6. Los tres requirieron varias idas y vueltas para corregir medidas y encastres; las piezas resultan funcionales, aunque costó bastante que respetaran la estética buscada. Otra desventaja práctica frente a los flujos nativos es que la salida queda en formato STL: si después se quiere editar la geometría en un CAD paramétrico, hay que convertir la malla a STEP.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/Claude_sonnet5.5_Gemini_4_hydrogen_ChatGpt_GPT-6.png" alt="Renders en Fusion 360 de los soportes generados en OpenSCAD por Claude Sonnet 5.5, Gemini 4 Hydrogen y ChatGPT GPT-6" caption="De izquierda a derecha, renders hechos en Fusion 360 de los modelos generados en OpenSCAD con Claude Sonnet 5.5, Gemini 4 Hydrogen y ChatGPT GPT-6." class="align-center" %}

Finalmente modelamos la versión definitiva a mano en Fusion 360, guiándonos directamente con el plano acotado y las imágenes que había generado Gemini. 

{% include figure popup=true image_path="/assets/images/env_node_dashboard/propio.png" alt="Diseño final del soporte modelado manualmente en Fusion 360" caption="Diseño final hecho a mano en Fusion 360 tomando como guía el plano y los renders generados por Gemini." class="align-center" %}

Con la geometría cerrada, imprimimos la pieza en la Prusa XL y montamos el Wio Terminal sobre el soporte definitivo:

<p align="center">
  <video controls playsinline preload="metadata" width="80%">
    <source src="/assets/images/env_node_dashboard/print.mp4" type="video/mp4">
  </video>
</p>

{% include figure popup=true image_path="/assets/images/env_node_dashboard/foto.jpg" alt="Fotografía del soporte impreso en 3D con el Wio Terminal montado" caption="Soporte impreso en la Prusa XL con el Wio Terminal colocado en su alojamiento." class="align-center" %}

Con el conjunto armado sobre el banco, en el siguiente video se ve el dispositivo funcionando mientras recorremos las cuatro pantallas del dashboard con el joystick:

<p align="center">
  <video controls playsinline preload="metadata" width="80%">
    <source src="/assets/images/env_node_dashboard/video.mp4" type="video/mp4">
  </video>
</p>

## Conclusión

Con el visor en el Wio Terminal quedó resuelta la lectura continua de calidad de aire en el banco sin depender de una PC ni alterar el registro principal del nodo. En cuanto al diseño mecánico del soporte, todas las pruebas se hicieron usando únicamente modelos y herramientas gratuitas; ninguna entregó por sí sola una pieza óptima lista para imprimir, aunque el asistente integrado de Autodesk Fusion 360 fue el que más se acercó al resultado buscado. Si bien no llevamos un registro exacto del tiempo invertido en cada prueba, estas herramientas no redujeron sensiblemente el tiempo frente a modelar la pieza directamente a mano, y aunque varias consiguieron resultados funcionales, ninguna alcanzó el acabado estético logrado de forma manual. Para quienes ya tenemos bastante experiencia en diseño 3D, todavía resulta más rápido y directo modelar la pieza desde cero que pelear con un LLM —al menos con los modelos que probamos y los resultados obtenidos—; sin embargo, es innegable que estas herramientas le permiten a alguien sin experiencia previa llegar a piezas funcionales sin mayor esfuerzo. Sigue siendo una línea abierta para seguir explorando: queda pendiente probar otros modelos y flujos de trabajo.

## Repositorio

Tanto la extensión del nodo como el firmware del Wio Terminal y los bocetos de interfaz están disponibles en la carpeta `wio-dashboard/` del repositorio [ENV_Node](https://github.com/prototipado/ENV_Node).

<!---->

---

[![Hits](https://hits.sh/prototipado.github.io/tutorial/nodo-ambiental-wio/.svg)](https://hits.sh/prototipado.github.io/tutorial/nodo-ambiental-wio/)
