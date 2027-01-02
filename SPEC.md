# Gear City — SPEC

The design of the city of gears, written before the code and grown step by step.

## Vision

Gear City is a vertical machine-city. Every street, every floor and every shaft of the
city is a gear: the city is built of layers of meshing gears, and the people who live
in it ride the motion of the machine. Nothing floats and nothing is held in place by a
rope — a building stands on a gear, a gear stands on a gear, and the whole tower turns
because a single pinion at the base turns.

The scene is one page, one file, one canvas: `index.html`. It runs on Three.js from a
CDN through an import map, and it carries no asset of its own — every mesh is built
from primitives at run time.

## The tower

The tower stands at the origin and is made of

- a lattice core of eight steel columns standing on a ring of radius 3.2 around a
  central drive shaft,
- horizontal ring braces at the height of every layer,
- five layers, from the base at y = 10 to the top at y = 66, spaced 14 units apart,
- an elevator mast beside the core that carries a car through the whole height.

Every layer is an annular platform, inner radius 15 and outer radius 25, that orbits
the core at a radius of 8. The hole of the platform is wide enough for the core, the
drive shaft and the elevator to pass under it at any angle of the orbit.

## The layers of gears

Each layer carries a horizontal gear truss above its platform, built from three gears
of the same module (0.8 units per tooth), so that the teeth of the three fit each
other exactly:

| gear | teeth | pitch radius | role |
|------|-------|--------------|------|
| sun   | 8 to 14 | 3.2 to 5.6 | on the drive shaft, turns with the shaft |
| planet| 6 to 12 | 2.4 to 4.8 | on the arm of the layer, meshes the sun outside and the ring inside |
| ring  | 26 to 32 | 10.4 to 12.8 | fixed to the core, meshes the planet inside |

The teeth of the three are chosen so that the sun and the ring hold the planet
between them: the pitch radius of the sun plus twice the pitch radius of the
planet is the pitch radius of the ring, layer by layer.

The sun is keyed to the drive shaft. The ring is bolted to the core. The planet rides
on the arm of the layer. The two meshings fix the whole train:

- the planet turns backwards against the sun, at the ratio of the radii,
- the layer orbits the core at the ratio `n_sun / (n_sun + n_ring)` of the shaft.

Because the ring is fixed, the layer is a planet carrier: the arm of the layer walks
the planet around the inside of the ring and the planet rolls on it. The lateral
motion of the city is this orbit.

On the truss of every layer, beside the planet, sits a train of five spur gears of
different sizes that mesh with each other and whose first gear meshes with the planet
gear. The train rides the circle of the orbit of the planet around the core, between
the sun and the ring of the layer, so that it stays inside the hole of the platform and
never reaches the deck. The teeth of the train are chosen layer by layer, from 4 to 10,
so that every gear of the train fits between the sun and the ring. The train is the
visible work of the machine: the shops of the layer are driven by it.

The core of the tower is a single vertical line of gears: spur gears of radius 1.6
and 2.4 that mesh with each other from the base to the top of the tower, the whole
line turning with the base engine. The line ends under a crown gear at the height
of 72, and that crown turns the pinion of the elevator.

## The interlocking motion

Every mesh in the city is a real mesh: two gears whose centres keep their distance
turn against each other at the inverse ratio of their radii, and the phase of their
teeth is chosen so that a tooth of the first always sits in a gap of the second.

The city therefore has two motions, and both come from the gears:

- **lateral** — the layers orbit the core, each at its own rate, because every layer
  has its own tooth counts, and the whole tower turns at the rate of the base engine.
- **vertical** — the pinion of 14 teeth at the top of the core turns on a rack of 30
  teeth, the rack is carried by the elevator car, and the car climbs and descends
  the mast from the height of 6 to the height of 70, through all the layers.

The base engine is the prime mover: a horizontal gear of radius 4.8 at the foot of
the tower meshes with a gear of radius 1.6 whose shaft is the vertical drive shaft.
The drive shaft carries the sun gear of every layer and, at the top, a crown gear
that turns the pinion of the rack.

## The people, the vehicles, the shops and the nightlife

The layers are not empty machines, they are inhabited.

**The shops.** Every layer carries eight to twelve shops around its platform, each a
small building with a body, a roof, an awning in a painted colour, a window that
lights up at night and a sign whose letters are written on a canvas and glow with a
neon colour when the sun is down. The shops stand on the platform and follow it, so
the street of a layer turns around the core of the tower.

**The people.** Twenty-four people walk on every layer, on circular paths between the
shops, in small groups that keep their distance. A person is a body and a head; the
body bobs with the step and sways with the walk. At night the people of the party
layers stop walking and dance, faster, under the coloured lights.

**The vehicles.** Three to five vehicles drive on every layer on circular tracks at
different radii and different speeds, with a body, a cabin, four wheels and two
headlights that come on at dusk. They pass the shops and the people, and they turn
with the platform that carries them.

**The nightlife.** Two layers carry a club: a dance floor of glowing tiles, a booth
with a sign, coloured spotlights that sweep the floor and a rig of neon signs above
it. The club is dark in the day, with the neon off, and it comes alive at dusk.

## The day and the night

The cycle runs for 150 seconds and runs for ever. The sun turns around the tower on
a tilted path; the moon follows it on the opposite side. From the height of the sun
the city reads the phase of the day:

- **day** — a hard white sun, a blue sky, the fog thin and pale, the windows of the
  shops dark, the neon of the clubs off.
- **dusk** — the sun low and orange, the horizon on fire, the fog warm and thick, the
  windows coming on one by one, the street lamps burning.
- **night** — a dim blue moonlight, a deep sky with stars, the windows of the shops
  lit, the neon of the signs and of the clubs at full strength, the headlights of the
  vehicles on the road.

The change is a change of light, not a change of scene: the same city, read in a
different colour. The neon strength, the windows, the street lamps, the headlights
and the bloom of the glow follow the phase of the cycle.

## The look

The materials are metal: brass, steel and painted iron, all with roughness and metal
maps from the environment. The light is a sun that moves and a sky that follows it,
with fog that thickens at dusk.

The renderer draws with soft shadows, an environment map for the metal, the tone
mapping of the film and a bloom pass for the neon of the night. The scene is drawn
in one loop: the clock of the cycle, the gears, the people, the vehicles and the
lights all read the same time. The camera orbits the tower on its own, slowly, and
the user can take it over with the mouse; the button that changes the point of view
brings it down to the street of a layer, where it rides with the layer as the layer
turns around the core.

The teeth of the gears carry a rim light: a light that follows the camera and is anchored in a fixed point of the world beside the tower, so that it sweeps over the metal while the camera moves around the city. The rim is a fresnel edge that only stays on the hard edges of the teeth, where the surface turns away from the eye, and its strength follows the cycle of the day: it is weak in the day and strong in the night.

## The interface

The page carries a small panel in the corner: the name of the city, the hour of the
cycle, a button that stops and starts the machine, a button that changes the speed
of the cycle and a button that changes the point of view between the tower and the
street of a layer. Every button is reachable with the keyboard and carries a label
that a screen reader can read.

## New Features

- **Dust at the mesh of the gears.** Every one of the fifty-three pairs of meshing gears of the city throws a small cloud of dust where the teeth of the two turn into each other. The cloud is eighteen puffs, born clear of the metal on the outer face of the gear that drives the mesh, so that it is seen at the mesh and never inside the body of a gear. The puffs ride the rim of that driving gear, a little ahead and a little behind the contact point, so the dust turns with the teeth and follows the path of a tooth around the axis of the gear. The drift of the cloud is given in world space, so the dust of the horizontal layers and the dust of the vertical core train both rise up in the city, whatever the plane of their gears.
- **Stars in the night sky.** The sky of the night carries a cloud of 1600 stars, drawn as a single point cloud on a sphere of radius 470 around the city. Four tenths of the stars fall into a band tilted against the horizon, which crosses the sky once above it, and the rest are spread over the whole dome above the horizon. Every star carries a magnitude that shrinks its size and its brightness, a tint that runs from warm to cool, and a phase that makes it twinkle. The cloud fades in with the dusk and is gone in the day: its opacity follows the elevation of the sun of the cycle and reaches its full strength in the night.
