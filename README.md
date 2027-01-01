# PZL-104 Wilga 35A for FlightGear

![PZL-104 Wilga 35A](Splash/splash1.jpg)

The PZL-104 Wilga 35A is a Polish four-seat utility aircraft with a 260 hp AI-14RA radial engine and a constant-speed propeller. This is a detailed simulation of it for FlightGear, with a JSBSim flight model based on the aircraft's flight manual.

Current version: 0.15

## Requirements

- FlightGear 2024.1.8 or later, stable branch. Development builds (`next`) are not supported.
- About 400 MB of disk space.

## Installation

1. Download this repository and unpack it.
2. Put the folder into your aircraft folder. It must be named `PZL-Wilga-family`; if you downloaded the ZIP file, remove `-master` from the name.
3. In the FlightGear launcher, open *Add-ons* and add your aircraft folder if it is not listed yet.
4. Select *PZL-104 Wilga 35A*.

## Starting

The aircraft loads with the engine off and all switches off.

- **Automatic:** menu *Wilga > Start the engine (automatic)*.
- **By hand:** follow the checklists in the *Aircraft* menu. The engine is started with compressed air from bottles on board. If they are empty, it will not start.

All cockpit controls work with the mouse: left button or wheel up for more or on, middle button or wheel down for less or off.

| Key | Function |
|---|---|
| `s` | Engine start button (hold) |
| `{` `}` | Magnetos |
| `i` | Primer |
| `n` `N` | Propeller lever back, forward |
| `m` `M` | Mixture lean, rich |
| `[` `]` | Flaps 0°, 21°, 44° |
| `d` `D` | Left door, right door |
| `o` | Get out and walk, get in at a door |
| `e` | Inside: wipe the windows. Outside: work at the nearest place |

| Phase | Setting |
|---|---|
| Take-off | Flaps 21°, full throttle, 95 km/h |
| Climb | 115 km/h |
| Approach | 120 km/h |
| Touchdown | 95 km/h, flaps 44° |

## Features

- **Flight model:** propeller slipstream over wing and tail, ailerons that droop with the flaps, tail-wheel ground handling, separate mass and balance for each seat, baggage, oil and fuel.
- **Engine:** nine individually simulated cylinders, oil and temperature model, carburettor icing, flooding, fouled spark plugs, oil collecting in the lower cylinders, and wear from wrong handling.
- **Systems:** air start, electrics, fuel, pitot-static system, cabin heating, window fogging, ice and frost.
- **Failures and damage:** eight faults to practise. Damage from hard landings, excessive speed and overload can be switched off.
- **Radios:** King KY 195B and KR 85 with KI 225 indicator, or the original set; every knob works.
- **Stall warner:** red lamp, bell and tone in the headset.
- **Outside:** walk around the aircraft, check the oil with the dipstick and top it up under the hatch in front of the windscreen, refuel, drain water from the fuel, turn the propeller by hand, remove frost.
- **Checklists:** eleven, from the walk-round to engine failure in flight.
- **Variants:** standard, parachuting, silencers, fixed skis, retractable skis, Russian or later Polish instrument panel, and two versions of SP-EBK.

Choose paint, instruments and equipment under *Wilga > Paint, instruments, equipment*. To add your own airframe with its own mass and equipment, see [Airframes/README.md](Airframes/README.md).

## Accuracy

The flight model was compared with 42 performance points, including stall speeds, level speeds, climb, glide, take-off and fuel consumption. 39 are within tolerance. The other three are climb rates on skis and in glider tow. Glider towing is not available in this version.

Where the manuals give no data, values come from handbooks for related engines or are estimates. The rate of engine wear, icing speed and the loads at which parts break are estimates.

## Known limitations

- Spin behaviour has not been compared with real data.
- The original ADF and the GB-1 have no working system behind them. The King KR 85 works.
- In the 3D model the wing is set at 4.5°. The manual gives 8°, which the flight model uses.
- Chocks, tie-downs and covers are not available.
- Testing so far consists of automated checks and scripted flights. Reports from pilots are welcome.

## Reporting problems

Open an issue with your FlightGear version, operating system, graphics card, what you did, and what happened. Attach `fgfs.log` if possible.

## Authors

SP-NTX, POLSKY1, ADAMEQ11 and FlightGear Polska Contributors

## Licence

GNU General Public License, version 2 or later. See [LICENSE](LICENSE).

For simulation only. Not for real-world flight training or flight planning.
