---
title: "Desarrollo de un nodo para monitorear el ambiente del laboratorio"
author: Equipo del Laboratorio de Prototipado
date: 2026-11-04
lang: es
page_id: nodo-ambiental
permalink: /tutorial/nodo-ambiental/
categories:
  - Proyecto
  - Tutorial
tags:
  - calidad del aire
  - monitoreo ambiental
  - impresión 3D
  - laboratorio
layout: single
toc: true
toc_sticky: true
excerpt: "Diseño y desarrollo de un nodo sensor para observar la calidad del aire en un laboratorio con impresoras FDM y corte láser CO₂."
---

## Introducción

En el Laboratorio de Prototipado convivimos con varias impresoras FDM abiertas que pueden trabajar durante horas, una impresora de resina y un cortador láser de CO₂. La fabricación digital amplía lo que podemos diseñar y producir, pero también nos hizo preguntarnos qué ocurre con el aire del espacio mientras los equipos están en uso. No contábamos con una forma continua de observar cómo variaban las partículas, los compuestos volátiles y otras condiciones ambientales durante las actividades habituales.

No se trata de un desarrollo particularmente disruptivo ni novedoso, hay mucha bibliografía disponible. En el estudio de campo [*The Impact of 3D Printing on Indoor Air Quality in a University Maker Center*](https://chemicalinsights.org/wp-content/uploads/2023/05/Chemical-Insights_3D-Makerspace_Technical-Report_Final.pdf), Chemical Insights Research Institute monitoreó un espacio universitario con más de veinte impresoras FFF, equipos de resina y cortadoras láser. El informe describe emisiones de partículas ultrafinas y compuestos orgánicos volátiles (COV) asociadas a la impresión, y muestra que los niveles observados dependen de los equipos, los materiales, la operación y las condiciones del espacio. Su valor para nuestro caso está también en el contexto: un taller con varios equipos funcionando a la vez, más parecido a un makerspace que a una impresora aislada en una habitación.

Khaki, Rio y Marin [analizaron distintas tecnologías en un Fab Lab](https://doi.org/10.3390/su14052900), incluidas impresoras PLA, ABS y TPE y cortadoras láser de PMMA. Detectaron perfiles de emisión diferentes según la combinación de tecnología y material, y observaron que los sistemas de filtración influían de manera marcada en las concentraciones de partículas. Además de medirlas en tiempo real, caracterizaron COV mediante cromatografía de gases y espectrometría de masas. Esto subraya que "calidad del aire" no es una sola variable: los procesos pueden producir mezclas distintas y requieren métodos de medición adecuados para cada contaminante.

El [trabajo de Miguel Melgosa Valls](https://uvadoc.uva.es/handle/10324/60369) sobre un laboratorio de prototipado abordó otra cuestión práctica: dónde medir. Combinó simulación CFD del flujo de aire con mediciones de CO₂ distribuidas en el recinto y confirmó que podían identificarse zonas críticas para instalar un sensor permanente. La ubicación del nodo, por lo tanto, forma parte del problema de diseño; una lectura puntual solo representa las condiciones de su entorno inmediato.

Estos trabajos orientaron el desarrollo de un nodo de monitoreo para registrar tendencias durante el uso cotidiano del laboratorio y facilitar su consulta. El dispositivo no pretende identificar sustancias químicas específicas ni certificar condiciones de exposición: sus sensores ofrecen indicadores ambientales útiles para explorar patrones, contrastar momentos de actividad y formular nuevas preguntas sobre ventilación y uso de los equipos.

## Desarrollo del hardware

El nodo se diseñó alrededor de una placa [ESP32-C6](https://docs-espressif-com.translate.goog/projects/esp-dev-kits/en/latest/esp32c6/esp32-c6-devkitc-1/user_guide.html?_x_tr_sl=en&_x_tr_tl=es&_x_tr_hl=es&_x_tr_pto=tc) y dos sensores digitales conectados por I²C. Un Sensirion [SCD41](https://sensirion.com/products/catalog/SCD41) aporta dióxido de carbono, temperatura y humedad relativa; un [SEN55](https://sensirion.com/products/catalog/SEN55) mide material particulado (PM1, PM2.5, PM4 y PM10) y entrega índices de VOC y NOₓ. La placa también contempla una tarjeta SD para el registro local, un LED RGB de estado y una salida PWM para un buzzer piezoeléctrico externo. Respecto al costo de los sensores (referencia diciembre de 2026), el kit de evaluación [SEK-SCD41](https://sensirion.com/products/catalog/SEK-SCD41) ronda los 77 USD y el [SEN55](https://sensirion.com/products/catalog/SEN55) los 34 USD. El SEN55 figura actualmente como *NRND* (Not Recommended for New Designs) en el catálogo de Sensirion; para nuevos diseños una alternativa directa es el [SEN69C](https://sensirion.com/products/catalog/SEN69C), que integra PM, HR, T, VOC, NOₓ, HCHO y CO₂ en un único módulo por unos 72 USD.

{% include figure popup=true image_path="/assets/images/env_node/foto_dispositivo.jpg" alt="Prototipo abierto del nodo ambiental, con la placa ESP32-C6, el SEN55 y el cableado de conexión" caption="Prototipo abierto durante el montaje. La fotografía muestra la disposición de la placa, el sensor y las conexiones dentro de la carcasa impresa." class="align-center" %}

## Diseño CAD y montaje

El diseño CAD debe resolver el soporte de la placa y los sensores, la protección mecánica y el acceso al aire ambiente. Las entradas de aire no deberían quedar obstruidas por la carcasa ni por una superficie cercana. El punto de partida fue el [ejemplo de integración mecánica del SEN55](https://sensirion.com/products/catalog/SEN55) que provee Sensirion, que ilustra las holguras mínimas alrededor del sensor, la orientación recomendada y la ubicación de las entradas y salidas de aire. Para el SCD41 se siguió la [guía de diseño del SCD4x](https://sensirion.com/media/documents/0D0C9129/623B1183/Sensirion_CO2_Sensors_SCD4x_design-in_guide.pdf), que detalla los requerimientos de ventilación y las recomendaciones de montaje para minimizar la influencia de la temperatura de la placa en la lectura de CO₂.

{% include figure popup=true image_path="/assets/images/env_node/enclosure_1.png" alt="Render semitransparente de la carcasa con los componentes internos visibles" caption="Vista del concepto de carcasa con los componentes internos." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/enclosure_2.png" alt="Segunda vista en perspectiva de la carcasa semitransparente" caption="Vista en perspectiva que permite apreciar la distribución interior." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/enclosure_3.png" alt="Render exterior de la estación de monitoreo ambiental" caption="Propuesta exterior con frente ventilado y aberturas para conexiones." class="align-center" %}

## Ubicación e instalación en el laboratorio

Para definir el punto de instalación del nodo consideramos la distribución física del espacio y las fuentes potenciales de emisión. En el laboratorio conviven la zona de fabricación aditiva (con impresoras FDM y de resina), el área de corte láser de CO₂ y las mesas de trabajo de los integrantes.

{% include figure popup=true image_path="/assets/images/env_node/plano_laboratorio.png" alt="Plano de distribución del laboratorio con la ubicación de los equipos y del nodo ambiental" caption="Distribución del laboratorio: vista superior que muestra las áreas de trabajo, la disposición de las impresoras 3D y la cortadora láser, y la posición elegida para el nodo sensor." class="align-center" %}

El dispositivo se montó en una posición intermedia del recinto, fijado sobre una columna lateral a una altura que permite muestrear el aire ambiente representativo de la sala sin interferir con las tareas cotidianas. Esta ubicación evita la proximidad inmediata a puertas o ventanas para no registrar corrientes directas de aire exterior, pero mantiene una distancia adecuada respecto a los equipos de fabricación para detectar variaciones en partículas y compuestos volátiles.

{% include figure popup=true image_path="/assets/images/env_node/nodo_lab.jpg" alt="Fotografía del nodo ambiental instalado en el laboratorio" caption="Nodo de monitoreo ambiental instalado y operativo en su ubicación dentro del laboratorio." class="align-center" %}

## Firmware

El firmware está desarrollado con ESP-IDF y organizado en capas: la aplicación integra los componentes de soporte de placa, estos encapsulan sensores y almacenamiento, y una capa HAL conecta las funciones con los periféricos de la ESP32-C6. Los controladores de Sensirion permiten obtener mediciones del SCD41 y SEN55. Como el SCD41 actualiza cada cinco segundos, el intervalo de muestreo puede configurarse en múltiplos de ese período.

El muestreo y el registro local comienzan sin esperar a que la red esté disponible. Si hay una tarjeta SD, los datos se guardan allí; si no, el firmware utiliza SPIFFS en la flash interna. Al conectarse a Wi-Fi sincroniza el reloj y ofrece el tablero web en la red local. Cada archivo CSV conserva fecha y hora local cuando están disponibles, mediciones y una columna para eventos. Si todavía no hay hora sincronizada por red, un contador de tiempo transcurrido desde el encendido permite mantener el orden temporal y la distancia entre muestras.

También se implementó una variante de demostración con mediciones simuladas que permite probar la interfaz sin conectar los sensores físicos.

## El tablero web

El nodo aloja una interfaz web para consultar y operar el dispositivo desde un teléfono o computadora conectados a la misma red. El tablero presenta valores actuales y gráficas de CO₂, temperatura, humedad y partículas, junto con los índices VOC y NOₓ y el estado de los sensores. Desde ahí se puede ajustar el intervalo de muestreo, pausar la adquisición, activar o detener el registro, y gestionar los archivos: listar, descargar, subir y borrar.

{% include figure popup=true image_path="/assets/images/env_node/sitio_1.png" alt="Vista general del monitor web con lecturas y gráficas de calidad ambiental" caption="Monitor web con lecturas actuales y tendencias recientes de CO₂ y partículas." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_2.png" alt="Controles de adquisición y registro de eventos en el tablero" caption="Controles de adquisición y formulario para anotar eventos del entorno." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_3.png" alt="Configuración de umbrales de la alarma sonora" caption="Configuración de los umbrales y del intervalo de repetición de la alarma." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_4.png" alt="Gestor de archivos que muestra almacenamiento disponible y registros" caption="Gestor de archivos y estado de la flash interna cuando no hay una SD montada." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_5.png" alt="Página de sistema con actualización de firmware y acciones del dispositivo" caption="Administración del firmware y acciones del dispositivo." class="align-center" %}

El **Registro de eventos** permite anotar situaciones como el uso del corte láser, una impresión prolongada o la apertura de ventanas. La nota se asocia a la próxima muestra que se guarde, lo que ayuda a interpretar las variaciones observadas al revisar los datos. La interfaz también ofrece una alarma sonora configurable por umbrales de CO₂, PM2.5, PM10, índices VOC y NOₓ, temperatura y humedad, con un botón para probar el buzzer. La configuración se conserva tras reiniciar el nodo.

A una tasa de 1 muestra cada 10 segundos se genera un archivo CSV diario de unos 650 KB. Con ese ritmo, la flash interna del ESP32 (casi 11 MB libres) alcanza para unos 16 días de respaldo, mientras que una SD de 8 GB puede almacenar más de 30 años de datos continuos.

## Conteo de personas para interpretar el CO₂

El CO₂ que mide el SCD41 depende de dos cosas: cuánta gente hay en el espacio y cuánto se está ventilando. Con solo la curva de CO₂ no se pueden separar ambos efectos; un pico puede deberse a una reunión numerosa o a una puerta cerrada durante una hora. Por eso, además del registro de eventos manual, armamos un segundo dispositivo que cuenta cuántas personas hay en el laboratorio para disponer de una referencia independiente.

El contador es una ESP32-CAM (sensor OV2640) que toma una foto de 1600×1200 cada cinco minutos, solo en horario de trabajo. La foto se guarda en la microSD y se envía por Wi-Fi a un servidor local que corre un detector YOLO (`yolo11n`, resolución de inferencia 960 px) en una PC de la misma red. El servidor responde con la cantidad de personas detectadas y la cámara lo registra en un CSV diario.

{% include figure popup=true image_path="/assets/images/env_node/foto_anonimizada.jpg" alt="Captura de la ESP32-CAM con detecciones de personas anonimizadas" caption="Ejemplo de captura procesada por el servidor. Los rostros y cuerpos se difuminaron para esta publicación; las cajas muestran las detecciones y sus niveles de confianza." class="align-center" %}

```csv
timestamp,archivo,personas,confianza_media,confianza_min,confianza_max,procesado
2026-11-09 19:05:00,19-05-00.jpg,3,87.3,81.2,94.1,1
```

La detección corre en la PC, no en el microcontrolador: el ESP32 solo captura, guarda y sube la foto, lo que permite usar YOLO a resolución completa. Si la PC está apagada, la foto queda en la SD con `procesado=0` y se reintenta en los ciclos siguientes, de modo que el CSV se completa después sin perder muestras. Ambos registros —el del nodo ambiental y el del contador— usan hora local y períodos de cinco minutos o múltiplos, lo que facilita alinear las series al analizarlas. No hay transmisión en vivo ni nube: las fotos viven en la tarjeta del dispositivo y en la red local. El dispositivo también ofrece una web propia con la última captura y sus detecciones, controles de imagen y un botón de captura manual.

La limitación principal es que la cámara captura una foto por intervalo y solo dentro de su campo visual. Las oclusiones, las personas de espaldas y la iluminación pueden generar subconteos, y el valor es instantáneo mientras que el CO₂ integra lo ocurrido en los minutos previos. Por eso el conteo es una referencia aproximada, útil para contrastar, no para validar.

### Del conteo al CO₂: estimar ocupación sin cámara

Si la relación entre CO₂ y personas resulta estable, el paso siguiente es invertirla: estimar cuántas personas hay a partir del CO₂ y prescindir de la cámara, o usarla solo para calibrar. Jiang y colaboradores [propusieron un estimador de ocupación basado en CO₂](https://arxiv.org/pdf/1607.05962) que usa los sensores ya presentes en los sistemas de ventilación, sin hardware adicional ni dispositivos que las personas deban portar. Kim y colaboradores [combinaron CO₂, estado de la ventilación y presión diferencial](https://doi.org/10.3390/s23020585) con modelos de aprendizaje automático y mostraron que incorporar el modo de operación de la ventilación mejora la exactitud. Un estudio en edificios educativos [midió CO₂ en aulas](https://doi.org/10.1016/j.jobe.2020.101714) para estimar ocupación con fines de eficiencia energética; una dificultad que mencionan varios trabajos es que la señal tiene ruido y picos momentáneos, por lo que suele suavizarse en ventanas de tiempo antes de usarla.

Para nuestro caso, el enfoque natural es un balance de masa del CO₂ en la sala: la variación de concentración depende de lo que emiten las personas presentes y de lo que se pierde por la renovación de aire. Con el conteo de la cámara se pueden ajustar los parámetros del modelo (volumen efectivo, tasa de renovación y emisión por persona) y luego usarlo en sentido inverso. Como alternativa, la serie de personas sirve como etiqueta para entrenar un modelo de aprendizaje automático con el CO₂, su derivada y la hora del día como entradas.

Tener esa estimación abriría varias posibilidades: activar la extracción cuando la ocupación lo justifique y no cuando las impresoras están encendidas pero la sala vacía, descontar el efecto de las personas al analizar partículas y VOC, o reemplazar la cámara en otras salas sin capturar imágenes. Lo vamos a explorar con las próximas campañas de datos.

### Primeros resultados

Con el nodo ambiental, la cámara y el registro de eventos funcionando en paralelo, comparamos las tres fuentes durante la jornada del 11 de noviembre.

Durante la madrugada y la mañana el laboratorio estaba cerrado, con el CO₂ plano cerca de 450 ppm. En esas condiciones cada ingreso deja un escalón visible: unos +22 ppm cuando la persona de limpieza retira la basura y escalones de +25 y +38 ppm con la llegada de los dos primeros integrantes. Entre la anotación y el escalón pasan de uno a pocos minutos, y el segundo escalón aparece bastante más tarde que la entrada anotada, probablemente porque el sensor mide el aire de su entorno inmediato y depende de dónde se siente cada persona.

{% include figure popup=true image_path="/assets/images/env_node/co2_manana_eventos.png" alt="Concentración de CO₂ durante la mañana con marcas de eventos" caption="CO₂ durante la mañana: se distinguen los cambios tras retirar la basura y la llegada de los primeros integrantes." class="align-center" %}

Entre las 08:18 y las 11:56, con ventanas abiertas y entre 2 y 5 personas, el CO₂ se mantuvo entre 450 y 600 ppm sin una relación clara con la ocupación. Con ventanas abiertas el caudal de aire exterior es alto y cambia todo el tiempo; cada persona agrega unas decenas de ppm, del mismo orden que las fluctuaciones de la curva. Al cerrar las ventanas a las 11:56, el CO₂ subió a un ritmo promedio de 7 ppm/min hasta llegar a ~840 ppm. La cámara informó 2 personas en ese tramo y las notas 3 a 4. Cuando la cámara registra la sala vacía, entre las 12:45 y las 13:05, el CO₂ deja de subir y baja de ~840 a ~740 ppm en poco más de media hora; esa pausa del mediodía no figuraba en las notas manuales.

{% include figure popup=true image_path="/assets/images/env_node/co2_dia_eventos.png" alt="CO₂ a lo largo del día con eventos anotados" caption="Evolución diaria del CO₂ con las anotaciones de eventos, ventilación y ocupación." class="align-center" %}

El conteo continuo explica una caída del CO₂ cerca de las 11:08 que las notas dejaban sin causa: coincide con que la cámara pasa de 4 a 3 y luego a 2 personas. Sin embargo, el conteo de la cámara y el de las notas difieren en una o dos personas en varios momentos (5 anotadas contra 3 detectadas hacia las 11:06, 4 contra 2 hacia las 12:28), lo que puede deberse a personas fuera de cuadro o a notas aproximadas.

{% include figure popup=true image_path="/assets/images/env_node/co2_dia_eventos_y_camara.png" alt="Concentración de CO₂ y conteo automático de personas durante el día" caption="Comparación de la concentración de CO₂ con el conteo de personas de la cámara y los eventos registrados." class="align-center" %}

En un segundo día de registro, con mayor ocupación sostenida, el CO₂ siguió los cambios de la cámara de forma más reconocible. Con pocas personas (una o dos), el ruido del CO₂ por movimientos de aire o apertura de puertas es del mismo orden que la señal de ocupación. Con cuatro o más en sala cerrada, la señal escala y se distingue con más claridad. El método parece tener un umbral práctico: es más útil cuando hay varios ocupantes que cuando el laboratorio está casi vacío.

{% include figure popup=true image_path="/assets/images/env_node/co2_dia_eventos_y_camara_2.png" alt="Segunda jornada: CO₂ y conteo automático de personas" caption="Segunda jornada de registro simultáneo. Con mayor ocupación sostenida, las variaciones de CO₂ siguen con más claridad los cambios en el conteo de la cámara." class="align-center" %}

El espacio tiene unos 62 m² de planta y el cielo raso a 2,45 m, lo que da un volumen de unos 150 m³. Usando los datos de la primera jornada —ventanas cerradas entre las 11:57 y las 12:25— y una emisión típica de ~18 L/h de CO₂ por persona sedentaria, el ritmo de subida de 7 ppm/min corresponde a unas 4 personas, lo que coincide con las 3 a 4 anotadas y supera las 2 de la cámara, que probablemente subcontó. Con la sala vacía y cerrada (12:45 a 13:15), el CO₂ decae a una tasa equivalente a unas 0,3 renovaciones de aire por hora (~45 m³/h). Son estimaciones de orden de magnitud que suponen mezcla perfecta del aire.

La estimación de personas desde el CO₂ parece viable cuando la ventilación es constante, como en los tramos con ventanas cerradas. Con ventanas abiertas, o con gente que entra y sale seguido, el resultado será más bien un rango que un número exacto. Por eso la ventilación pasa a ser una variable más a registrar, y no solo una nota.

## Alcance y próximos pasos

El nodo permite observar tendencias y relacionarlas con actividades del laboratorio, pero las mediciones deben interpretarse de acuerdo con las capacidades de cada sensor. El SEN55 no identifica ni cuantifica compuestos orgánicos individuales: su VOC es un índice. Tampoco equivale a un contador de partículas ultrafinas con resolución nanométrica como los instrumentos empleados en los estudios citados. El CO₂ sirve como indicador contextual de ocupación y ventilación, pero no mide los contaminantes emitidos por las impresoras o el láser.

La siguiente etapa es registrar campañas comparables en distintos escenarios: fondo con equipos apagados, impresión FDM con materiales definidos, uso del láser y períodos de ventilación. También será importante contrastar mediciones en distintos puntos del recinto y caracterizar el sistema de extracción y filtrado. Así podremos evaluar qué patrones aparecen en nuestro laboratorio y qué mediciones especializadas serían necesarias para investigarlos con mayor detalle.

## Repositorio

El diseño completo del proyecto se encuentra disponible en el repositorio [ENV_Node](https://github.com/prototipado/ENV_Node), donde encontrarán los archivos de diseño CAD, el código fuente del firmware y las herramientas de visualización y análisis de los datos.

<!---->

---

[![Hits](https://hits.sh/prototipado.github.io/tutorial/nodo-ambiental/.svg)](https://hits.sh/prototipado.github.io/tutorial/nodo-ambiental/)