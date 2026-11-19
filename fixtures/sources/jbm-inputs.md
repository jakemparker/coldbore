# JBM Ballistics: inputs to enter (for Jake)

JBM's online calculator is a web form that doesn't allow automated use, so these cases are entered by hand.
Use the **Trajectory** calculator at <https://www.jbmballistics.com/cgi-bin/jbmtraj-5.1.cgi> (or the current
"Trajectory" link on jbmballistics.com).

## Settings for every case

| Field | Value |
|---|---|
| Drag function | as listed per case (G1 or G7) |
| Sight height | 1.5 in |
| Sight offset, zero height, zero offset | 0 |
| Chronograph distance | 0 ft |
| Wind speed | 10 mph |
| Wind angle | full value **from the right** (JBM uses degrees; 90° is a right-to-left crosswind, but check the note below) |
| Cant angle, target speed | 0 |
| Range | min 100, max 1000, increment 100 yd |
| Humidity | 0 % |
| Pressure | as listed, **station pressure**, with "Corrected pressure" / "Std. atmosphere at altitude" **unchecked** and altitude 0 |
| Spin drift, Coriolis, aerodynamic jump | **all off** (unchecked) |

**Wind direction check:** in the output, wind drift should push the bullet **left** (usually shown as negative
or "L"). If it goes right, change the wind angle to 270° and run again.

## Cases

| # | Name | Drag | BC | Weight | Caliber | Velocity | Zero | Temp | Pressure | Line-of-sight angle |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 6.5 CM, standard air | G7 | 0.315 | 140 gr | 0.264 in | 2710 fps | 100 yd | 59 °F | 29.92 inHg | 0° |
| 2 | .308, standard air | G1 | 0.446 | 165 gr | 0.308 in | 2650 fps | 100 yd | 59 °F | 29.92 inHg | 0° |
| 3 | 6.5 CM, thin air | G7 | 0.315 | 140 gr | 0.264 in | 2710 fps | 100 yd | 40 °F | 22.22 inHg | 0° |
| 4 | 6.5 CM, 30° downhill | G7 | 0.315 | 140 gr | 0.264 in | 2710 fps | 100 yd | 59 °F | 29.92 inHg | **−30°** |

Case 3 is zeroed in the same thin air (JBM zeroes in the stated conditions unless told otherwise). Case 4 is
zeroed on level ground; JBM's line-of-sight angle only tilts the shot, not the zero.

Case 4 matters most: it's the only incline reference we have, because py-ballisticcalc's incline results
turned out not to be trustworthy.

## What to send back

For each case, the output table rows for 100–1000 yd: **range, drop (in), windage (in), velocity (fps),
time (s)**. A copy-paste of the table text, a saved page or a screenshot all work. Also note the JBM page
version shown at the top (for example "JBM Trajectory 5.1"), so the fixture can cite it.
