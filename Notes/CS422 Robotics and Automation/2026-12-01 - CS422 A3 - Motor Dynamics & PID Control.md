---
tags: [cs422, robotics, automation, assignment, control, pid, dynamics, octave, matlab]
module: CS422
topic: "Assignment 3 — DC Motor Dynamics & PID Control (Controlling)"
date: 2026-12-01
next: ""
prev: "2026-10-13 - Introduction to ROS"
---

# CS422 A3 — DC Motor Dynamics & PID Control

> [!info] Assignment — 2026-12-01
> CS422 Robotics & Automation (Charles Markham)
> Source: `CS422_A3_2025_V2.pdf` — "CS 422 Robotics Assignment 3"
> Deliverable: an **Excel workbook** (`Surname.xlsx`) covering Task 1–4. Marks: **1 each Task 1–3, 2 for Task 4**. Keep brief, include figures/tables, observations must be your own.

## Big picture

Previous weeks did **kinematics** (motion only). This assignment adds **dynamics** — the **forces/torques** that cause motion. Analogy: kinematics = the skeleton; dynamics = skeleton + muscles.

- **Open-loop control**: motor + return spring passively sets a position. Not immune to *disturbances* (aging spring, magnet drift, bearing wear) → output varies for same input.
- **Closed-loop control**: a sensor measures actual position (potentiometer, LVDT, capacitive). Error = setpoint − measured; drive motor by error. Fixes disturbance problem.

## The DC motor model

Two coupled second-order ODEs (mechanical + electrical):

$$
J\frac{d^2\theta}{dt^2} + b\frac{d\theta}{dt} - k_1 i = 0 \quad\text{(Mechanical)}
$$

$$
L\frac{di}{dt} + Ri + k_2\frac{d\theta}{dt} - V = 0 \quad\text{(Electrical, Kirchhoff)}
$$

Where:

| Symbol | Meaning | Default |
|---|---|---|
| J | armature inertia (kg·m²) | 1.0 |
| b | damping factor (Nms) | 0.01 |
| k1 | torque per current (Nm/A) | 1.0 |
| k2 | back-EMF (Vs/rad) | −0.001 |
| R | winding resistance (Ω) | 1.0 |
| L | inductance (H) | 0.5 |

Write as two first-order ODEs with `w = dθ/dt`:

$$
dw = \frac{k_1 i - b w}{J}\,dt, \qquad di = \frac{V - Ri - k_2 w}{L}\,dt
$$

Integrated with **(modified) Euler / Kramer's method** — uses the *new* value of `w` when updating `θ`, keeps energy constant in lossless systems. Runge–Kutta would be better but out of scope.

Boundary conditions: `t=0, θ=0, w=0, V=0`. Voltage is stepped on at a quarter of the simulation (`if p < n/4 v=0 else v=von`), code runs to `n=1400`, `dt=0.001`.

---

## Task 1 — Motor response to voltage

Sweep `V` from **0 → 14 V in 2 V steps**. The motor accelerates until damping (friction) balances the driving torque → constant **terminal speed** while `θ` keeps increasing.

- Record **terminal speed** per voltage in a table.
- Plot **terminal speed vs input voltage**, add a **linear-regression trendline** (use ≥7 points), with axis titles + units.
- Comment: expected result ≈ terminal velocity ∝ supply potential (sample demonstrates ~111 rad/s per volt).

| Voltage (V) | Terminal Speed (rad/s) |
|---|---|
| 0 | |
| 2 | |
| … | |
| 14 | |

---

## Task 2 — Add a return spring (passive servo)

Add a restoring torque `-S θ` to the mechanical equation:

$$
J\frac{d^2\theta}{dt^2} + b\frac{d\theta}{dt} - k_1 i - S\theta = 0
$$

In code: `S=-1; dw = (S*q + k1*i - b*w)/J;`

Effect: motor settles at a fixed angle but **oscillates** around the set point.

Adjust spring constant (code negative; tabulate positive) and record **terminal angle** + **overshoot** = `max(position) − position(n)`.

| S (Nm/rad) | Terminal Angle (rad) | Overshoot (rad) |
|---|---|---|
| 0.25 | | |
| 0.50 | | |
| 0.75 | | |
| 1.00 | | |

Plot spring constant vs terminal angle. Question: what happens to terminal angle as S increases?

---

## Task 3 — Add damping

Set `S=-1`, raise damping `b` from **0.01 → 0.04**. Damping suppresses the oscillation (on a real motor: dash pot / vane / fan). Measure **response/rise time** and **overshoot**.

Rise time definition: time from power-on until position stays within the **0.90–1.10 × final** band.

| b (Nms) | Time within ±10% & stays | Overshoot (rad) |
|---|---|---|
| 0.01 | 0.3 | 6.37 |
| 0.02 | | |
| 0.03 | | |
| 0.04 | | |

Does changing damping modify the response time? (Also note rise time = time to reach within 10% of final, ignoring settling/overshoot.)

> [!note] Reset
> Set `S = 0.0` (spring off) before Task 4.

---

## Task 4 — Closed-loop PID control

Wrap the motor (black box: V in → θ out) in a feedback loop. `θ_set = 0` for first ¼, then `θ_set = 1`. Error `e = θ_set − θ_measured`; controller output drives V.

PID law:

$$
v = K_p e + K_I \int_0^t e\,dt + K_D \frac{de}{dt}
$$

Discrete form (differentiate, Taylor-expand):

$$
\frac{v_k - v_{k-1}}{dt} = K_p\frac{e_k - e_{k-1}}{dt} + K_I e_k + K_D\frac{e_k - 2e_{k-1} + e_{k-2}}{dt^2}
$$

→ gives nearest `v_k` from `v_{k-1}` and the last errors. Supplied code has **all gains = 0** (motor doesn't respond, error grows); you fill in gains to build an effective servo.

`S` now acts as a **disturbance** pulling the arm away from the desired `θ_set=1`.

Complete the table and use it to justify what "good" control looks like (fast rise, low overshoot, low steady-state error):

| K_P | K_I | K_D | Disturbance S | Steady-State Error | Rise Time | Overshoot |
|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 1 | ∞ | N/A |
| 5 | 0 | 0 | 0 | | | |
| 5 | 0 | 0 | −1 | | | |
| 10 | 0 | 0 | −1 | | | |
| 10 | 20 | 0 | −1 | | | |
| 10 | 20 | 0.08 | −1 | | | |

**Interpretation of each term:**
- **P (Kp)** — proportional to error; big error → big current. Alone leaves **steady-state error** under load (needed to hold position).
- **I (Ki)** — integrates error; drives steady-state error → **zero** over time.
- **D (Kd)** — on rate of change of error; acts as a **brake**, removes overshoot / **hunting** (oscillation from measurement-response delay).

> [!tip] Real world
> In practice the motor is driven via **DAC + amplifier**, position read via **transducer + ADC**; PID can be analogue or digital (microcontroller). Commercial PID controllers exist and can auto-tune (pulse the motor, analyse response).

## Submission

- Excel file: `Surname.xlsx` (template provided), covering Task 1–4 with figures + tables and written observations.
- Octave notes: it is case-sensitive — change MatLab `TITLE` → `title`, etc.
