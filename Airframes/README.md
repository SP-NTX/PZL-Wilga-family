# Your own Wilga
Copy `before-1981.xml`, give the copy any name, change the numbers. No program code has to change.

| Entry | Meaning |
|---|---|
| `name` | what the menu shows |
| `look` | paint, panel and fittings: name of a file in `Variants/`, without `.xml` |
| `empty-kg`, `empty-kgm` | mass and moment from the weighing sheet; moment from the front edge of the mean chord |
| `max-kg`, `fuel-limit-l` | greatest mass; fuel |
| `equipment` | `rs-6102`, `arl-1601`, `kr-85`, `ky-195b`, `r-860`: true if fitted and not in the empty mass |

The stall warner is chosen in the window "Airframe, load and balance", for every airframe.
Dual controls, silencers, skis, GB-1 and ARK-9 follow the look, so what you see is also what is weighed.
Start with one: `--prop:/systems/airframe/key=from-1981`
