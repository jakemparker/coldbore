# Generates the py-ballisticcalc numbers in fixtures/solver-accuracy.json.
# Run: python3 -m venv venv && venv/bin/pip install py-ballisticcalc==2.2.2 && venv/bin/python py_ballisticcalc_generate.py
# Not part of the app or the test suites; kept so the numbers can be reproduced.
# The incline case is generated but not used: py-ballisticcalc 2.2.2 has the bullet arriving slower downhill
# than level (and faster uphill), which is backwards, so its incline numbers are not trusted.

import json, sys, py_ballisticcalc as P
from py_ballisticcalc import *
RANGES=list(range(100,1001,100))
CASES=[
 dict(name="G7 6.5 Creedmoor 140 gr, standard air", drag="G7", bc=0.315, wt=140, dia=0.264, mv=2710, sh=1.5, zero=100, temp=59, press=29.92, look=0, zeroSameAir=False),
 dict(name="G1 .308 Win 165 gr, standard air",       drag="G1", bc=0.446, wt=165, dia=0.308, mv=2650, sh=1.5, zero=100, temp=59, press=29.92, look=0, zeroSameAir=False),
 dict(name="G7 6.5 Creedmoor 140 gr, thin air (about 8,000 ft)", drag="G7", bc=0.315, wt=140, dia=0.264, mv=2710, sh=1.5, zero=100, temp=40, press=22.22, look=0, zeroSameAir=True),
 dict(name="G7 6.5 Creedmoor 140 gr, 30 degrees downhill", drag="G7", bc=0.315, wt=140, dia=0.264, mv=2710, sh=1.5, zero=100, temp=59, press=29.92, look=-30, zeroSameAir=False),
]
WIND_MPH=10  # full value from the right
def atmo(t,p): return Atmo(altitude=Distance.Foot(0), pressure=Pressure.InHg(p), temperature=Temperature.Fahrenheit(t), humidity=0)
out=[]
for c in CASES:
    dm=DragModel(c["bc"], TableG7 if c["drag"]=="G7" else TableG1, Weight.Grain(c["wt"]), Distance.Inch(c["dia"]), Distance.Inch(0))
    am=Ammo(dm, Velocity.FPS(c["mv"]))
    w=Weapon(sight_height=Distance.Inch(c["sh"]), twist=Distance.Inch(0))
    za=atmo(c["temp"],c["press"]) if c["zeroSameAir"] else atmo(59,29.92)
    calc=Calculator(config={"cMinimumAltitude": -100000.0, "cMaximumDrop": -100000.0})
    calc.set_weapon_zero(Shot(weapon=w, ammo=am, atmo=za), Distance.Yard(c["zero"]))
    # py-ballisticcalc: wind direction_from 0 = from behind, 90 = from the left, so "from the right" is 270.
    shot=Shot(weapon=w, ammo=am, atmo=atmo(c["temp"],c["press"]), look_angle=Angular.Degree(c["look"]), winds=[Wind(Velocity.MPH(WIND_MPH), Angular.Degree(270))])
    import math
    horiz=1010*math.cos(math.radians(c["look"]))
    rows=calc.fire(shot, Distance.Yard(horiz), Distance.Foot(1)).trajectory
    pts=[]
    for R in RANGES:
        key=lambda t: t.slant_distance.get_in(Unit.Yard)
        for a,b in zip(rows,rows[1:]):
            if key(a)<=R<=key(b):
                f=(R-key(a))/(key(b)-key(a)); L=lambda g,u: g(a).get_in(u)+f*(g(b).get_in(u)-g(a).get_in(u))
                pts.append(dict(r=R,
                    drop=round(L(lambda t:t.slant_height,Unit.Inch),3),
                    wind=round(L(lambda t:t.windage,Unit.Inch),3),
                    v=round(L(lambda t:t.velocity,Unit.FPS),2),
                    tof=round(a.time+f*(b.time-a.time),5)))
                break
    out.append(dict(case=c, points=pts))
print(json.dumps(out, indent=1))
