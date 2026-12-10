---
title: "Developing a Monitoring Node for Laboratory Air Quality"
author: Prototyping Laboratory Team
date: 2026-12-10
lang: en
page_id: nodo-ambiental
permalink: /tutorial/environmental-node/
categories:
  - Project
  - Tutorial
tags:
  - air quality
  - environmental monitoring
  - 3D printing
  - laboratory
layout: single
toc: true
toc_sticky: true
excerpt: "Design and development of a sensor node to monitor air quality in a laboratory equipped with FDM 3D printers and a CO₂ laser cutter."
---

## Introduction

At the Prototyping Laboratory, we work alongside several open-frame FDM 3D printers that can run for hours, a resin printer, and a CO₂ laser cutter. Digital fabrication expands what we can design and build, but it also raised questions about what happens to the air in our workspace while these machines are running. We lacked a continuous way to observe how particulate matter, volatile compounds, and other environmental conditions fluctuated during daily activities.

This is not a particularly disruptive or novel development, and there is extensive literature available. In the field study [*The Impact of 3D Printing on Indoor Air Quality in a University Maker Center*](https://chemicalinsights.org/wp-content/uploads/2023/05/Chemical-Insights_3D-Makerspace_Technical-Report_Final.pdf), the Chemical Insights Research Institute monitored a university workspace operating over twenty FFF printers, resin equipment, and laser cutters. Their report documents emissions of ultrafine particles and volatile organic compounds (VOCs) associated with printing, showing that observed concentrations depend heavily on equipment type, materials, operating procedures, and room ventilation. Its value for our setup lies in the context: a shared workshop with multiple machines operating simultaneously, much closer to a makerspace than a single printer isolated in a room.

Khaki, Rio, and Marin [analyzed various technologies in a Fab Lab](https://doi.org/10.3390/su14052900), including PLA, ABS, and TPE printers alongside PMMA laser cutting. They identified distinct emission profiles depending on the technology-material pairing and observed that filtration systems exerted a significant influence on particle concentrations. Beyond real-time measurements, they characterized VOCs via gas chromatography and mass spectrometry. This highlights that "air quality" is not a single parameter: different processes generate distinct pollutant mixtures, requiring appropriate measurement methods for each target.

[Miguel Melgosa Valls' study](https://uvadoc.uva.es/handle/10324/60369) on a prototyping laboratory tackled another practical challenge: where to measure. Combining CFD airflow simulations with distributed CO₂ measurements across the room, the author demonstrated that critical zones can be identified for permanent sensor placement. Sensor placement is therefore an integral part of the design problem; a single-point reading only represents the conditions in its immediate vicinity.

These works guided the development of our monitoring node, designed to log environmental trends during everyday laboratory operations and make data easy to inspect. The device is not intended to identify specific chemical compounds or certify occupational exposure limits; instead, its sensors provide environmental indicators useful for identifying patterns, comparing periods of activity, and framing questions about ventilation and equipment usage.

## Hardware development

The node is built around an [ESP32-C6](https://docs-espressif-com.translate.goog/projects/esp-dev-kits/en/latest/esp32c6/esp32-c6-devkitc-1/user_guide.html?_x_tr_sl=en&_x_tr_tl=es&_x_tr_hl=es&_x_tr_pto=tc) board and two digital sensors communicating over I²C. A Sensirion [SCD41](https://sensirion.com/products/catalog/SCD41) measures carbon dioxide, temperature, and relative humidity; a [SEN55](https://sensirion.com/products/catalog/SEN55) measures particulate matter (PM1, PM2.5, PM4, and PM10) and outputs VOC and NOₓ index values. The board also incorporates an SD card slot for local logging, an RGB status LED, and a PWM output for an external piezoelectric buzzer. Regarding sensor costs (reference December 2026), the [SEK-SCD41](https://sensirion.com/products/catalog/SEK-SCD41) evaluation kit is around 77 USD and the [SEN55](https://sensirion.com/products/catalog/SEN55) is around 34 USD. The SEN55 is currently listed as *NRND* (Not Recommended for New Designs) in Sensirion's catalog; for new designs, a direct alternative is the [SEN69C](https://sensirion.com/products/catalog/SEN69C), which integrates PM, RH, T, VOC, NOₓ, HCHO, and CO₂ into a single module for about 72 USD.

{% include figure popup=true image_path="/assets/images/env_node/foto_dispositivo.jpg" alt="Open environmental node prototype showing the ESP32-C6 board, SEN55 sensor, and wiring" caption="Open prototype during assembly. The photograph shows the placement of the board, sensor, and wiring inside the 3D-printed enclosure." class="align-center" %}

## CAD design and enclosure assembly

The enclosure design must securely mount the board and sensors, provide mechanical protection, and ensure unrestricted airflow to the sensing elements. Air inlets and exhausts must not be obstructed by the casing or adjacent surfaces. The starting point was Sensirion's [SEN55 mechanical integration guidelines](https://sensirion.com/products/catalog/SEN55), which specify clearance requirements, recommended sensor orientation, and inlet/outlet placement. For the SCD41, we followed the [SCD4x design-in guide](https://sensirion.com/media/documents/0D0C9129/623B1183/Sensirion_CO2_Sensors_SCD4x_design-in_guide.pdf), which outlines ventilation requirements and thermal isolation guidelines to minimize board heat dissipation from skewing CO₂ and temperature readings.

{% include figure popup=true image_path="/assets/images/env_node/enclosure_1.png" alt="Semi-transparent CAD render of the enclosure with internal components visible" caption="Concept rendering of the enclosure showing internal component arrangement." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/enclosure_2.png" alt="Second perspective view of the semi-transparent enclosure" caption="Perspective view highlighting internal layout and clearances." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/enclosure_3.png" alt="Exterior render of the environmental monitoring station" caption="Exterior design featuring a vented front panel and cutouts for external connections." class="align-center" %}

## Placement and installation in the laboratory

To choose an effective installation spot for the node, we considered the spatial layout and the primary emission sources across the room. The laboratory integrates an additive manufacturing area (with FDM and resin 3D printers), a CO₂ laser cutter station, and shared workstations.

{% include figure popup=true image_path="/assets/images/env_node/plano_laboratorio.png" alt="Laboratory floor plan showing equipment layout and sensor node placement" caption="Laboratory floor plan: top-down view indicating work areas, 3D printers, the CO₂ laser cutter, and the sensor node's installation location." class="align-center" %}

The device was mounted at an intermediate position within the room, fixed on a side wall column at working height to sample representative ambient air without obstructing daily workflow. This location avoids direct drafts from exterior doors and windows, while maintaining an appropriate distance from digital fabrication machines to capture meaningful variations in particulate matter and volatile compounds.

{% include figure popup=true image_path="/assets/images/env_node/nodo_lab.jpg" alt="Photograph of the environmental monitoring node installed in the laboratory" caption="Environmental monitoring node installed and operational at its assigned position in the laboratory." class="align-center" %}

## Firmware

The firmware is developed with ESP-IDF and structured in layers: application logic orchestrates board support components, which encapsulate sensors and storage, while a HAL layer maps these routines to the ESP32-C6 peripherals. Official Sensirion drivers handle communication with the SCD41 and SEN55. Since the SCD41 updates every five seconds, sampling intervals can be configured in multiples of this baseline period.

Sampling and local logging begin immediately at boot without waiting for network connectivity. When an SD card is present, data is stored there; otherwise, the firmware falls back to SPIFFS on internal flash. Upon connecting to Wi-Fi, the device syncs its clock via NTP and serves the web dashboard over the local network. Each CSV row logs local timestamp (when available), sensor measurements, and an event annotation column. If network time synchronization has not yet occurred, an elapsed-time counter since startup preserves temporal ordering and sample spacing.

A demo mode with simulated sensor values is also available, allowing the web interface and data pipelines to be evaluated without physical sensors attached.

## Web dashboard

The node hosts a web interface accessible from any browser on a phone or computer connected to the same local network. The dashboard displays real-time readings and historical charts for CO₂, temperature, humidity, and particulate matter, alongside VOC and NOₓ indices and sensor diagnostic statuses. From this interface, users can change the sampling rate, pause acquisition, toggle logging, and manage files: listing, downloading, uploading, and deleting records.

{% include figure popup=true image_path="/assets/images/env_node/sitio_1.png" alt="Web monitor overview displaying air quality readings and charts" caption="Web monitor showing current readings and recent trend charts for CO₂ and particulate matter." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_2.png" alt="Data acquisition controls and event logging form on the dashboard" caption="Acquisition controls and form for annotating environmental events." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_3.png" alt="Audible alarm threshold configuration panel" caption="Alarm thresholds and recurrence interval configuration." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_4.png" alt="File manager showing available storage and data logs" caption="File manager and internal flash status when no SD card is mounted." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node/sitio_5.png" alt="System settings page showing firmware updates and device actions" caption="Firmware management and system controls." class="align-center" %}

The **Event Log** feature allows operators to mark occurrences such as laser cutting jobs, extended 3D prints, or opening windows. The note is appended to the next recorded sample, helping explain observed variations during post-analysis. The interface also supports a configurable audible buzzer alarm with adjustable thresholds for CO₂, PM2.5, PM10, VOC/NOₓ indices, temperature, and humidity, as well as a buzzer test button. All settings persist across device reboots.

At a sampling rate of 1 sample every 10 seconds, the daily CSV log reaches roughly 650 KB. At this rate, the ESP32 internal flash (with nearly 11 MB free) provides about 16 days of standalone buffer, while an 8 GB SD card can store over 30 years of continuous data.

## People counting to interpret CO₂ readings

The CO₂ level measured by the SCD41 depends primarily on two factors: room occupancy and ventilation rate. Relying on CO₂ curves alone makes it impossible to decouple the two effects; a spike could indicate a busy group meeting or simply a door left shut for an hour. To complement manual event annotations, we built a secondary device to count room occupants and provide an independent ground truth.

The counter is based on an ESP32-CAM module (OV2640 sensor) configured to take a 1600×1200 snapshot every five minutes during working hours. Each image is saved to the microSD card and transmitted over Wi-Fi to a local server running a YOLO object detector (`yolo11n`, inference resolution 960 px) on a workstation on the same network. The server returns the detected person count, which the camera logs into a daily CSV file.

{% include figure popup=true image_path="/assets/images/env_node/foto_anonimizada.jpg" alt="ESP32-CAM capture with anonymized human detections" caption="Example capture processed by the local server. Faces and bodies have been blurred for publication; bounding boxes show detections and confidence scores." class="align-center" %}

```csv
timestamp,archivo,personas,confianza_media,confianza_min,confianza_max,procesado
2026-11-09 19:05:00,19-05-00.jpg,3,87.3,81.2,94.1,1
```

Inference runs on the workstation rather than on the microcontroller: the ESP32 only captures, saves, and uploads the frame, allowing YOLO to run at full resolution. If the workstation is powered down, the image remains stored on the SD card with `procesado=0` and is retried in subsequent cycles, completing the log later without losing data. Both logging systems—the environmental node and the counter—use local timestamps and sample on five-minute boundaries (or multiples), making time-series alignment straightforward. There is no live video streaming or cloud dependency: images reside only on device storage and the local network. The counter device also serves its own web interface showing the latest processed frame, detection boxes, camera settings, and a manual capture trigger.

The main limitation is that the camera captures a single static snapshot per interval, restricted to its field of view. Occlusions, people with their backs turned, and varying lighting conditions can lead to undercounting. Furthermore, the visual count is instantaneous, whereas CO₂ integrates exhalation dynamics over preceding minutes. As such, the visual count serves as an approximate benchmark for cross-referencing rather than rigorous ground truth.

### From counting to CO₂: estimating occupancy without cameras

If the relationship between CO₂ and room occupancy proves consistent, the next step is to invert it: estimating occupancy directly from CO₂ readings and phasing out the camera entirely, or retaining it only for periodic calibration. Jiang et al. [proposed a CO₂-based occupancy estimator](https://arxiv.org/pdf/1607.05962) leveraging existing ventilation sensors without requiring dedicated wearable hardware. Kim et al. [combined CO₂, ventilation status, and differential pressure](https://doi.org/10.3390/s23020585) with machine learning models, demonstrating that knowing the ventilation operating state significantly improves occupancy estimation accuracy. Another study in educational buildings [monitored classroom CO₂](https://doi.org/10.1016/j.jobe.2020.101714) for occupancy estimation targeted at energy efficiency; a recurring challenge noted across studies is sensor noise and transient spikes, typically addressed by rolling window smoothing.

In our setup, the natural starting point is a room CO₂ mass balance: concentration rate of change depends on human exhalation emissions minus losses through air exchange. Using camera counts, model parameters (effective volume, air exchange rate, and per-person emission rates) can be fitted and subsequently used in reverse. Alternatively, the camera counts can serve as supervised training labels for machine learning models using CO₂, its time derivative, and time-of-day as features.

Reliable occupancy estimates would enable practical automations: triggering forced ventilation when occupancy demands it rather than simply when printers are running in an empty room, decoupling occupant contributions when analyzing particle and VOC data, or estimating occupancy in rooms where cameras cannot be deployed. We plan to explore these approaches in upcoming measurement runs.

### Preliminary results

With the environmental node, camera counter, and manual event log operating concurrently, we evaluated data from November 11.

During the overnight and early morning hours, the laboratory remained sealed, showing a flat baseline CO₂ reading around 450 ppm. Under these steady-state conditions, each entrance produced a clearly discernible step: a jump of ~+22 ppm when cleaning staff emptied trash bins, followed by increments of +25 ppm and +38 ppm as the first two lab members arrived. Between the logged event timestamp and the resulting step, there was a latency of one to several minutes; the second step took noticeably longer to register, likely because the sensor measures its immediate micro-environment and the second occupant sat farther away.

{% include figure popup=true image_path="/assets/images/env_node/co2_manana_eventos.png" alt="Morning CO₂ concentration with event annotations" caption="Morning CO₂ dynamics: steps are visible following cleaning staff entry and the arrival of early team members." class="align-center" %}

Between 08:18 and 11:56, with windows open and 2 to 5 occupants present, CO₂ stabilized between 450 and 600 ppm with no clear correlation to occupancy. With open windows, outdoor airflow is high and constantly fluctuating; each person adds only tens of ppm, which falls within the background noise band of the curve. Once windows were closed at 11:56, CO₂ rose at an average rate of 7 ppm/min up to ~840 ppm. The camera recorded 2 occupants during this window while manual logs noted 3 to 4. When the camera recorded an empty room between 12:45 and 13:05, CO₂ stopped climbing and decayed from ~840 to ~740 ppm in just over thirty minutes; this midday break was not recorded in manual notes.

{% include figure popup=true image_path="/assets/images/env_node/co2_dia_eventos.png" alt="Daily CO₂ concentration timeline with logged events" caption="Full-day CO₂ trajectory alongside event, ventilation, and occupancy logs." class="align-center" %}

Continuous camera counting also explained an otherwise unexplained drop in CO₂ around 11:08: it coincided with the camera recording a decrease from 4 to 3 and then 2 people. However, camera and manual counts diverged by 1 to 2 occupants at several points (5 logged manually vs. 3 detected around 11:06; 4 vs. 2 around 12:28), likely due to people moving outside the camera's field of view or imprecise manual notes.

{% include figure popup=true image_path="/assets/images/env_node/co2_dia_eventos_y_camara.png" alt="CO₂ concentration and automatic people count over the day" caption="Comparison between CO₂ concentration, automated camera people counts, and logged events." class="align-center" %}

During a second day of recording with sustained higher occupancy, CO₂ variations tracked camera count changes much more closely. With low occupancy (one or two individuals), CO₂ fluctuations caused by internal drafts or opening doors have the same order of magnitude as the occupancy signal itself. With four or more people in a closed room, the respiratory signal scales up and clearly dominates. The method exhibits a practical threshold: it is considerably more reliable when multiple people occupy the space than when the lab is nearly empty.

{% include figure popup=true image_path="/assets/images/env_node/co2_dia_eventos_y_camara_2.png" alt="Second test day: CO₂ and automatic people counts" caption="Second multi-source recording day. With sustained higher occupancy, CO₂ dynamics track changes in camera occupant counts with greater fidelity." class="align-center" %}

The lab has a floor area of roughly 62 m² and a ceiling height of 2.45 m, yielding an internal volume of approximately 150 m³. Applying data from the first recording session—windows closed between 11:57 and 12:25—and assuming typical sedentary exhalation of ~18 L/h of CO₂ per person, the 7 ppm/min rise rate corresponds to approximately 4 people. This aligns well with the 3 to 4 occupants recorded in manual notes and exceeds the 2 detected by the camera, which likely missed partially occluded individuals. With the room empty and closed (12:45 to 13:15), the decay rate corresponds to roughly 0.3 air changes per hour (~45 m³/h). These are order-of-magnitude estimates assuming well-mixed room air.

Estimating occupancy from CO₂ appears feasible under steady ventilation conditions, such as periods with closed windows. When windows are open or people frequently enter and leave, the output will represent a broad range rather than a precise count. Ventilation must therefore be treated as a key quantitative parameter rather than an informal note.

## Scope and future work

The monitoring node enables tracking environmental trends and correlating them with laboratory activities, but readings must be interpreted within the limitations of each sensor. The SEN55 does not identify or quantify individual organic compounds: its VOC output is an empirical index. Nor does it function as an ultrafine condensation particle counter with nanometer-scale resolution like the research-grade instruments used in academic literature. Similarly, CO₂ provides contextual insight into occupancy and air exchange, but does not reflect specific airborne pollutants emitted by 3D printers or laser processing.

Future work will focus on controlled measurement campaigns across defined operating scenarios: baseline measurements with equipment off, FDM printing with specific filaments, laser cutting sessions, and varying ventilation regimes. Evaluating multi-point sensor topologies and characterizing the laboratory's active extraction and filtration systems will also be essential. This will help identify repeatable emission patterns within our workspace and determine what specialized instrumentation may be needed for deeper characterization.

## Repository

The complete hardware, firmware, and analysis resources for this project are available in the [ENV_Node repository](https://github.com/prototipado/ENV_Node), including CAD models, ESP-IDF firmware source code, and data processing utilities.

<!---->

---

[![Hits](https://hits.sh/prototipado.github.io/tutorial/environmental-node/.svg)](https://hits.sh/prototipado.github.io/tutorial/environmental-node/)
