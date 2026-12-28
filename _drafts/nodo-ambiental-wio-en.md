---
title: "Wio Terminal Dashboard for the Environmental Node (and What We Learned Testing AI CAD Agents)"
author: Prototyping Laboratory Team
date: 2026-12-10
lang: en
page_id: nodo-ambiental-wio
permalink: /tutorial/environmental-node-wio/
categories:
  - Project
  - Tutorial
tags:
  - Wio Terminal
  - air quality
  - environmental monitoring
  - ESP32-C6
  - Arduino
layout: single
toc: true
toc_sticky: true
excerpt: "Implementation of a Seeed Wio Terminal desktop display connected over Wi-Fi to the lab's environmental node. We also document our initial tests exploring AI agents and tools to design its 3D-printed stand before finalizing a manually modeled version."
---

## A dedicated display on the workbench

In our [previous post on the environmental node](https://prototipado.github.io/tutorial/nodo-ambiental/), we covered building an air quality monitor for the laboratory. While the device hosts a local web dashboard, in practice that interface is much better suited for changing settings or downloading logs than checking room conditions throughout the day: when working beside the 3D printers or laser cutter, you rarely open a browser tab just to glance at CO₂ levels.

To keep readings visible without relying on a PC or phone, we built a benchtop display around a **[Seeed Wio Terminal](https://www.seeedstudio.com/Wio-Terminal-p-4509.html)**. Because it already packs a 320×240 color LCD, Wi-Fi, a joystick, buttons, and a buzzer into a compact enclosure, it works well sitting on a workbench while the sensor node remains mounted at its sampling point.

## Overall architecture and communication

The main design goal was to avoid complicating the environmental node or risking continuous microSD logging. The sensor node keeps sampling as usual and simply maintains recent history in RAM (a fast buffer for the last hour and a coarser one covering up to 24 hours), exposing read-only data over the laboratory's local network.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/arquitectura_sistema_red_nodo_visor.png" alt="Overall system architecture between the ESP32-C6 environmental node and the Wio Terminal display" caption="System architecture: the environmental node keeps primary logging running and serves read-only HTTP data polled by the Wio Terminal over Wi-Fi." class="align-center" %}

Communication is always initiated by the Wio Terminal via HTTP polling over the 2.4 GHz Wi-Fi network. The node never opens connections to the display or tracks connected clients; it simply responds to individual requests using the same basic credentials as the web interface.

Every five seconds the Wio requests the latest reading to keep live values updated, and every thirty seconds it fetches historical series or daily summaries depending on which screen is active. If the node stops responding or data becomes stale, the screen displays *"Sin datos..."* without freezing physical controls, and if Wi-Fi drops, it automatically attempts to reconnect every ten seconds.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/diagrama_secuencia_protocolo.png" alt="Sequence diagram of the HTTP polling protocol between Wio Terminal and environmental node" caption="Communication sequence: periodic queries for live data, history, and stats, along with timeout and disconnect recovery." class="align-center" %}

## Screens, controls, and display behavior

On the Wio Terminal, readings are organized into four screens navigated left or right with the joystick: a live overview (CO₂, temperature, humidity, particulate matter, VOC, and NOₓ), a CO₂ trend chart with warning thresholds, temperature and humidity charts, and a 24-hour min/current/max summary.

| Screen | Content | Refresh rate |
|---|---|---|
| 0 | Live readings (CO₂, T, RH, PM1/2.5/4/10, VOC, and NOₓ) | Every 5 s |
| 1 | CO₂ trend chart with thresholds and min/max bounds | Every 30 s |
| 2 | Temperature and humidity trend charts | Every 30 s |
| 3 | Up to 24-hour summary (min / current / max) | Every 30 s |

{% include figure popup=true image_path="/assets/images/env_node_dashboard/todas_las_pantallas_x2.png" alt="Mockup of the four Wio Terminal dashboard screens: live view, CO₂ chart, temperature and humidity charts, and daily summary" caption="Mockup of the four screens designed for the Wio Terminal: live readout, CO₂ trend with warning thresholds, temperature/humidity curves, and 24-hour summary table." class="align-center" %}

Tilting the joystick up or down steps through chart time spans (15 minutes, 1 hour, 6 hours, or 24 hours). The three top buttons handle quick actions: muting the audible alarm, forcing an immediate refresh, and toggling the screen backlight. We also included a simulated test mode so we could tweak fonts, colors, and alerts on the desk without needing a live node connected.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/diagrama_flujo_firmware.png" alt="Firmware flowchart for the Wio Terminal display" caption="Display firmware flow: reading physical controls on every loop, periodic polling against the node, and fault recovery." class="align-center" %}

Since the buffers feeding the quick charts live exclusively in the node's RAM, rebooting the sensor node clears that chart history (though full CSV records remain safe on the microSD card). Likewise, the header clock only appears once the node syncs time over the network, and all traffic stays over plain HTTP inside the lab's local Wi-Fi.

## First tests on AI-assisted stand design

Putting the display on a desk quickly reveals a practical drawback: lying flat on a table, the screen is hard to read from across the room, and the USB-C power cord easily drags the enclosure or leaves the plug exposed. We needed a tilted stand to hold it steady, leave clearance underneath for the USB-C connector, and keep the joystick, top buttons, and buzzer opening unobstructed.

In many of the projects we undertake at the lab, the finished device is not necessarily the end goal in itself—we will likely repurpose or adapt it for something else down the line. Rather, it serves as a means to an end: learning and adopting new technologies, workflows, and fabrication techniques. In this case, a desktop stand looked bounded and simple enough to start exploring AI-assisted mechanical design tools.

We started by sending Gemini four photos of the Wio Terminal alongside our basic constraints (~30° tilt from vertical, bottom USB-C clearance, and access to controls), asking for a few printable concepts.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/pompt_gemini.png" alt="Initial prompt sent to Gemini along with four reference views of the Wio Terminal" caption="Initial Gemini prompt including four reference photos of the Wio Terminal and constraints for tilt angle, cable clearance, and control access." class="align-center" %}

Gemini returned four distinct conceptual designs—an open wedge, an A-frame skeleton, a raised pedestal, and a modular backplate—which helped compare proportions before opening any CAD tool.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_propuesta_1.png" alt="Four conceptual 3D-printable stand designs generated by Gemini" caption="First four conceptual stand options generated by Gemini." class="align-center" %}

Picking an elevated 30° open-cradle hybrid with rear cable routing and support-free printing, we asked Gemini to refine the front and rear views and also generate a dimensioned drawing as a geometric reference.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_propuesta_2.png" alt="Refined hybrid stand concept showing front and rear views and cable routing" caption="Selected concept: 30° open cradle with ~45 mm bottom clearance for the USB-C plug and rear cable routing." class="align-center" %}

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_plano.jpg" alt="Dimensioned technical drawing generated by Gemini with orthographic and isometric views" caption="Dimensioned drawing generated by Gemini as an initial guide for CAD modeling." class="align-center" %}

To go from concept images to a printable solid, we tested five paths. First, we asked Gemini for detailed specification prompts and iterated on them inside Autodesk Fusion 360's built-in chat; after a couple of refinement rounds, it produced a solid quite close to the target design.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/Geminis_Autodesk.png" alt="Stand generated using Autodesk Fusion 360 built-in chat from detailed prompts" caption="Result inside Autodesk Fusion 360 using its built-in chat driven by detailed specification prompts from Gemini." class="align-center" %}

The Gemini model used here was Hydrogen 4. Autodesk Assistant does not rely on a single standalone LLM; instead, it uses an Autodesk AI orchestration layer that dynamically distributes tasks between Autodesk's own models—such as neural CAD models and models specialized in geometry or simulation—and third-party LLMs, including OpenAI models.

We also tried having Gemini write a Python script to run directly inside Fusion 360. Even after multiple rounds of fixes, it never produced anything better than a broken, disconnected, non-functional part.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/gemini_fusion_script.png" alt="Broken geometry generated in Fusion 360 via a Gemini-authored Python script" caption="Result from running a Gemini-generated Fusion 360 Python script: after several attempts, the geometry remained broken." class="align-center" %}

Next, we tested OpenCode paired with DeepSeek V4.1 and **[SolidCraft](https://solidcraft.io/)** starting from the same detailed specification prompt. That produced a solid, functional stand capable of holding the Wio Terminal, though visually far removed from the intended aesthetic.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/opencode_DeepSeek_solidcraft.png" alt="Functional stand generated using OpenCode, DeepSeek, and SolidCraft" caption="Stand generated via OpenCode, DeepSeek, and SolidCraft: functional for holding the unit, but far from the original aesthetic." class="align-center" %}

When we subsequently fed Gemini's generated concept images to DeepSeek so it could adapt the geometry toward that aesthetic, the model set out to build a second A-frame variant (`Soporte_Wio_v2`). During that round, a recurring issue in this workflow surfaced: circular reasoning by the agent. Before issuing a single CAD command, it chained self-checks, doubts about coordinate frames, and repeated redesigns in circles. Beyond stalling progress on the part, that back-and-forth creates another practical problem: it burns through tokens and causes unrestricted context growth, which ends up degrading subsequent responses:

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

Once it finally moved past the planning loop, it produced this slightly more stylized second version closer to the reference A-frame shape, though still short of the target finish.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/opencode_DeepSeek_solidcraft_v2.png" alt="Slightly more stylized second version generated by DeepSeek in SolidCraft after receiving Gemini's concept images" caption="Second iteration with OpenCode, DeepSeek, and SolidCraft (`Soporte_Wio_v2`) after providing Gemini's reference concept images." class="align-center" %}

As a fourth option, we connected OpenCode (running DeepSeek) directly to a Fusion 360 MCP server. This produced a clean, rounded, functional stand that holds the Wio Terminal at the target tilt angle with bottom clearance for the USB-C cable, though its open two-arm base still departs from the closed A-frame geometry of the original concept.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/DeekSeek_opencode_MCP.png" alt="Stand generated by connecting OpenCode and DeepSeek to a Fusion 360 MCP server" caption="Model built in Fusion 360 by connecting OpenCode (DeepSeek) through an MCP server: clean and functional, though structurally different from the original A-frame concept." class="align-center" %}

As a fifth approach, taking advantage of how well LLMs write code, we asked Claude Sonnet 5.5, Gemini 4 Hydrogen, and ChatGPT GPT-6 to generate **[OpenSCAD](https://openscad.org/)** scripts for the stand. All three required several rounds of back-and-forth adjustments; the resulting parts look functional, though getting them to keep the intended aesthetic proved difficult. Another practical drawback is that OpenSCAD outputs STL meshes, so further solid-CAD editing requires converting them to STEP first. The comparison renders below were produced in Fusion 360.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/Claude_sonnet5.5_Gemini_4_hydrogen_ChatGpt_GPT-6.png" alt="Fusion 360 renders of OpenSCAD stands generated by Claude Sonnet 5.5, Gemini 4 Hydrogen, and ChatGPT GPT-6" caption="From left to right, Fusion 360 renders of the stands generated in OpenSCAD using Claude Sonnet 5.5, Gemini 4 Hydrogen, and ChatGPT GPT-6." class="align-center" %}

Finally, we modeled the finished stand manually in Fusion 360, using Gemini's dimensioned drawing and renders as direct visual guides.

{% include figure popup=true image_path="/assets/images/env_node_dashboard/propio.png" alt="Final stand design modeled manually in Fusion 360" caption="Final design modeled manually in Fusion 360 guided by Gemini's dimensioned drawing and renders." class="align-center" %}

Once the geometry was finalized, we printed the stand on the Prusa XL and fitted the Wio Terminal into place:

<p align="center">
  <video controls playsinline preload="metadata" width="80%">
    <source src="/assets/images/env_node_dashboard/print.mp4" type="video/mp4">
  </video>
</p>

{% include figure popup=true image_path="/assets/images/env_node_dashboard/foto.jpg" alt="Photograph of the 3D-printed stand holding the Wio Terminal" caption="Stand printed on the Prusa XL with the Wio Terminal seated in its cradle." class="align-center" %}

With the unit assembled on the workbench, the video below shows the dashboard running live while cycling through all four screens with the joystick:

<p align="center">
  <video controls playsinline preload="metadata" width="80%">
    <source src="/assets/images/env_node_dashboard/video.mp4" type="video/mp4">
  </video>
</p>

## Conclusion

With the Wio Terminal display running on the workbench, checking air quality at a glance no longer requires keeping a PC browser open or modifying the node's main logging pipeline. On the mechanical side, every AI-assisted stand experiment relied strictly on free models and tools; none delivered a ready-to-print optimal part on its own, though Autodesk Fusion 360's built-in assistant came noticeably close to the target design. While we did not formally track the time spent on each trial, these AI tools did not noticeably reduce the overall effort compared with modeling the stand manually—and although several produced functional parts, none matched the aesthetic finish achieved by hand. For people like us with solid 3D design experience, it is still faster and simpler to model the part directly rather than wrestle with an LLM, at least given the models we tested and the results we observed; yet it is undeniable that these tools allow someone with no prior CAD experience to reach functional parts with minimal effort. It remains an open area to keep investigating, testing other models and workflows.

## Repository

The node extension, Wio Terminal firmware, and UI mockups are all available in the `wio-dashboard/` folder of the [ENV_Node repository](https://github.com/prototipado/ENV_Node).

<!---->

---

[![Hits](https://hits.sh/prototipado.github.io/tutorial/environmental-node-wio/.svg)](https://hits.sh/prototipado.github.io/tutorial/environmental-node-wio/)
