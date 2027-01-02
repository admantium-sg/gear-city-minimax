#!/usr/bin/env bash
set -uo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 1

failed=0

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

[ -s README.md ] || { echo "FAIL: README.md is missing"; failed=1; }
grep -q '^# ' README.md || { echo "FAIL: README.md has no title"; failed=1; }

node <<'NODE' || failed=1
const fs = require("node:fs");
const readme = fs.readFileSync("README.md", "utf8");
for (const [, ref] of readme.matchAll(/\]\(([^)]+)\)/g)) {
  if (/^(https?:|mailto:|#)/.test(ref)) continue;
  const path = ref.split("#")[0];
  if (path && !fs.existsSync(path)) {
    console.error(`README.md names the missing file ${path}`);
    process.exit(1);
  }
}
NODE

shopt -s nullglob
pages=(*.html)
shopt -u nullglob

if [ ${#pages[@]} -eq 0 ]; then
  [ "$failed" -eq 0 ] && echo "OK: the repository holds no page — the README of the challenge is there and its references resolve"
  exit "$failed"
fi

for page in "${pages[@]}"; do
  awk '/<script type="module">/{f=1;next} /<\/script>/{f=0} f' "$page" > "$tmp/app.mjs"
  [ -s "$tmp/app.mjs" ] || { echo "FAIL: the module script of $page is empty"; failed=1; }
  node --check "$tmp/app.mjs" || { echo "FAIL: the module script of $page does not parse"; failed=1; }

  node - "$page" <<'NODE' || failed=1
const fs = require("node:fs");
const page = process.argv[2];
const html = fs.readFileSync(page, "utf8");

const map = html.match(/<script type="importmap">([\s\S]*?)<\/script>/);
if (!map) {
  console.error(`the page ${page} has no import map`);
  process.exit(1);
}
const imports = JSON.parse(map[1]).imports || {};
if (!imports.three) {
  console.error(`the import map of ${page} does not map three`);
  process.exit(1);
}

const local = (ref) => ref.startsWith("./") || ref.startsWith("../");
for (const target of Object.values(imports)) {
  if (local(target) && !fs.existsSync(target)) {
    console.error(`the import map of ${page} names the missing file ${target}`);
    process.exit(1);
  }
}
for (const [, ref] of html.matchAll(/(?:src|href)="([^"]+)"/g)) {
  if (/^(https?:|data:|#|mailto:)/.test(ref)) continue;
  if (!fs.existsSync(ref)) {
    console.error(`the page ${page} names the missing file ${ref}`);
    process.exit(1);
  }
}
NODE

  node - "$page" <<'NODE' || failed=1
const fs = require("node:fs");
const page = process.argv[2];
const html = fs.readFileSync(page, "utf8");
const source = html.match(/<script type="module">([\s\S]*?)<\/script>/);
if (!source) {
  console.error(`the page ${page} has no module script`);
  process.exit(1);
}

const math = source[1].match(/const GEAR_MATH = \{[\s\S]*?\n\};/);
if (!math) {
  console.error(`the page ${page} has no GEAR_MATH block`);
  process.exit(1);
}
const GEAR_MATH = new Function(`${math[0]}\nreturn GEAR_MATH;`)();

const layers = source[1].match(/const LAYERS = \[[\s\S]*?\n\];/);
if (!layers) {
  console.error(`the page ${page} has no LAYERS table`);
  process.exit(1);
}
const LAYERS = new Function(`${layers[0]}\nreturn LAYERS;`)();

const constant = (name) => {
  const found = source[1].match(new RegExp(`const ${name} = ([^;]+);`));
  if (!found) {
    console.error(`the page ${page} has no constant ${name}`);
    process.exit(1);
  }
  return Number(found[1]);
};

const pageFunction = (name) => {
  const found = source[1].match(new RegExp(`function ${name}\\([^)]*\\) \\{([\\s\\S]*?)\\n\\}`));
  if (!found) {
    console.error(`the page ${page} has no function ${name}`);
    process.exit(1);
  }
  return found[1];
};

const rimMaterial = pageFunction("withRimLight");
for (const point of ["#include <common>", "#include <emissivemap_fragment>"]) {
  if (!new RegExp(`\\.replace\\(\\s*"${point}"`).test(rimMaterial)) {
    console.error(`the rim light of the page ${page} does not inject at ${point}`);
    process.exit(1);
  }
}
for (const uniform of ["uRimStrength", "uRimColor", "uRimDirection"]) {
  if (!rimMaterial.includes(uniform)) {
    console.error(`the rim light of the page ${page} has no uniform ${uniform}`);
    process.exit(1);
  }
  if (!new RegExp(`uniforms\\.${uniform} = \\w+\\.\\w+;`).test(source[1])) {
    console.error(`the rim light of the page ${page} does not wire the uniform ${uniform}`);
    process.exit(1);
  }
}
if (!/totalEmissiveRadiance \+= uRimColor[^;]*uRimStrength/.test(rimMaterial)) {
  console.error(`the rim light of the page ${page} does not add its term to the emissive radiance`);
  process.exit(1);
}
if (!/\.strength\.value = [^;]*nightFactor/.test(pageFunction("updateRimLight"))) {
  console.error(`the strength of the rim light of the page ${page} does not follow the cycle`);
  process.exit(1);
}

const MODULE = 0.8;
const CORE_HEIGHT = 80;
const PLATFORM_INNER_RADIUS = 15;

const offset = (value, pitch) => {
  let rest = value % pitch;
  if (rest > pitch / 2) rest -= pitch;
  if (rest < -pitch / 2) rest += pitch;
  return rest;
};

const meshError = (alpha, parentTeeth, childTeeth) => {
  const childPitch = (2 * Math.PI) / childTeeth;
  const childAngle =
    -(parentTeeth / childTeeth) * alpha + GEAR_MATH.meshPhase(alpha, parentTeeth, childTeeth);
  return Math.abs(offset(childAngle + childPitch / 2 - (alpha + Math.PI), childPitch));
};

const meshRate = (alpha, parentTeeth, childTeeth) => {
  const step = 0.25;
  const first =
    -(parentTeeth / childTeeth) * alpha + GEAR_MATH.meshPhase(alpha, parentTeeth, childTeeth);
  const second =
    -(parentTeeth / childTeeth) * (alpha + step) + GEAR_MATH.meshPhase(alpha, parentTeeth, childTeeth);
  return Math.abs(second - first - (-(parentTeeth / childTeeth) * step));
};

const meshes = [
  [0, 10, 12],
  [0.7, 10, 12],
  [2.4, 6, 4],
  [-1.2, 26, 8],
  [0.3, 4, 14],
  [1.9, 4, 6]
];
for (const [alpha, parentTeeth, childTeeth] of meshes) {
  const error = meshError(alpha, parentTeeth, childTeeth);
  if (!(error < 1e-9)) {
    console.error(
      `the mesh of ${parentTeeth} and ${childTeeth} teeth is off by ${error} radians at ${alpha}`
    );
    process.exit(1);
  }
  const rate = meshRate(alpha, parentTeeth, childTeeth);
  if (!(rate < 1e-9)) {
    console.error(`the mesh of ${parentTeeth} and ${childTeeth} teeth turns at the wrong rate`);
    process.exit(1);
  }
}

for (const layer of LAYERS) {
  const rSun = (MODULE * layer.sun) / 2;
  const rPlanet = (MODULE * layer.planet) / 2;
  const rRing = (MODULE * layer.ring) / 2;
  const rate = GEAR_MATH.carrierRate(layer.sun, layer.ring);
  if (Math.abs(rate - layer.sun / (layer.sun + layer.ring)) > 1e-12) {
    console.error(`the carrier rate of the layer at ${layer.y} is not n_sun / (n_sun + n_ring)`);
    process.exit(1);
  }
  if (Math.abs(rate - rSun / (rSun + rRing)) > 1e-12) {
    console.error(`the carrier rate of the layer at ${layer.y} does not follow the radii`);
    process.exit(1);
  }
  if (Math.abs(rSun + 2 * rPlanet - rRing) > 1e-12) {
    console.error(`the planet of the layer at ${layer.y} does not mesh the ring`);
    process.exit(1);
  }

  const orbit = rSun + rPlanet;
  const layout = GEAR_MATH.trainLayout(MODULE, layer.sun, layer.planet);
  if (layout.length !== 5) {
    console.error(`the train of the layer at ${layer.y} is not a train of five gears`);
    process.exit(1);
  }
  for (let i = 0; i < layout.length; i++) {
    const r = (MODULE * layout[i].teeth) / 2;
    const tip = r + MODULE * 0.46;
    if (orbit + tip > rRing - MODULE * 0.46) {
      console.error(`the train of the layer at ${layer.y} reaches the ring`);
      process.exit(1);
    }
    if (orbit - tip < rSun + MODULE * 0.46) {
      console.error(`the train of the layer at ${layer.y} reaches the sun`);
      process.exit(1);
    }
    if (orbit + tip > PLATFORM_INNER_RADIUS) {
      console.error(`the train of the layer at ${layer.y} leaves the hole of the platform`);
      process.exit(1);
    }
    const distance =
      i > 0
        ? Math.hypot(layout[i].x - layout[i - 1].x, layout[i].y - layout[i - 1].y)
        : Math.hypot(layout[0].x - orbit, layout[0].y);
    const expected = i > 0 ? (MODULE * layout[i - 1].teeth) / 2 + r : rPlanet + r;
    if (Math.abs(distance - expected) > 1e-9) {
      console.error(`the gear ${i} of the train of the layer at ${layer.y} does not mesh its neighbour`);
      process.exit(1);
    }
  }
}

const bottom = constant("ELEVATOR_BOTTOM");
const top = constant("ELEVATOR_TOP");
const period = constant("ELEVATOR_PERIOD");
if (bottom < 0 || top > CORE_HEIGHT || top <= bottom) {
  console.error("the travel of the elevator is not inside the core");
  process.exit(1);
}
for (let step = 0; step <= 2000; step++) {
  const time = (step / 2000) * period;
  const travel = GEAR_MATH.elevatorTravel(time, bottom, top, period);
  if (travel < -1e-9 || travel > top - bottom + 1e-9) {
    console.error(`the travel of the elevator leaves the core at ${time} seconds`);
    process.exit(1);
  }
  const car = bottom + travel;
  if (car < 0 || car > CORE_HEIGHT) {
    console.error(`the car of the elevator leaves the core at ${time} seconds`);
    process.exit(1);
  }
}
if (
  Math.abs(GEAR_MATH.elevatorTravel(0, bottom, top, period)) > 1e-9 ||
  Math.abs(GEAR_MATH.elevatorTravel(period, bottom, top, period)) > 1e-9
) {
  console.error("the travel of the elevator is not closed over a period");
  process.exit(1);
}

const extractFunction = (name) => {
  const found = source[1].match(new RegExp(`function ${name}\\([^)]*\\) \\{[\\s\\S]*?\\n\\}`));
  if (!found) {
    console.error(`the page ${page} has no function ${name}`);
    process.exit(1);
  }
  return found[0];
};

const dustHelpers = ["baseGearLayout", "coreChainLayout", "layerGearLayout", "dustContact"];
const dustApi = new Function(
  "MODULE",
  "GEAR_MATH",
  `${dustHelpers.map(extractFunction).join("\n")}\nreturn { baseGearLayout, coreChainLayout, layerGearLayout, dustContact };`
)(constant("MODULE"), GEAR_MATH);

const dustMeshes = [];
const baseLayout = dustApi.baseGearLayout();
dustMeshes.push([baseLayout.engine, baseLayout.shaft]);
const coreLayout = dustApi.coreChainLayout();
for (let i = 1; i < coreLayout.length; i++) {
  dustMeshes.push([coreLayout[i - 1], coreLayout[i]]);
}
for (const layer of LAYERS) {
  const layout = dustApi.layerGearLayout(layer);
  dustMeshes.push([layout.sun, layout.planet]);
  let previous = layout.planet;
  for (const gear of layout.train) {
    dustMeshes.push([previous, gear]);
    previous = gear;
  }
  dustMeshes.push([layout.planet, layout.ring]);
}

const declaredDustMeshes = constant("DUST_MESH_COUNT");
if (dustMeshes.length !== declaredDustMeshes) {
  console.error(
    `the city meshes ${dustMeshes.length} pairs of gears but the page declares ${declaredDustMeshes} dust emitters`
  );
  process.exit(1);
}
for (const [driver, child] of dustMeshes) {
  const contact = dustApi.dustContact(driver, child);
  const driverGap = Math.abs(Math.hypot(contact.x - driver.x, contact.y - driver.y) - driver.r);
  if (driverGap > 1e-9) {
    console.error(
      `the dust of the gears of ${driver.teeth} and ${child.teeth} teeth misses the pitch circle of the first by ${driverGap}`
    );
    process.exit(1);
  }
  const childGap = Math.abs(Math.hypot(contact.x - child.x, contact.y - child.y) - child.r);
  if (childGap > 1e-9) {
    console.error(
      `the dust of the gears of ${driver.teeth} and ${child.teeth} teeth misses the pitch circle of the second by ${childGap}`
    );
    process.exit(1);
  }
}

const starCount = constant("STAR_COUNT");
const starBandShare = constant("STAR_BAND_SHARE");
const starBandSpread = constant("STAR_BAND_SPREAD");
if (!(starCount > 0)) {
  console.error(`the page ${page} declares no star`);
  process.exit(1);
}
if (!(starBandShare > 0 && starBandShare < 1)) {
  console.error(`the share of the star band of the page ${page} is no share`);
  process.exit(1);
}
if (!(starBandSpread > 0)) {
  console.error(`the page ${page} declares no spread for the star band`);
  process.exit(1);
}
if (!/setAttribute\("aTint", new THREE\.BufferAttribute\(starTints, 3\)\)/.test(source[1])) {
  console.error(`the page ${page} does not set the tint of the stars with three components`);
  process.exit(1);
}
if (!/attribute vec3 aTint;/.test(source[1])) {
  console.error(`the shader of the stars of the page ${page} does not read the tint as a vec3`);
  process.exit(1);
}
if (!/1\.0 - smoothstep\([\d.]+, [\d.]+, distanceToCenter\)/.test(source[1])) {
  console.error(`the shader of the stars of the page ${page} does not ramp the core and the halo upwards`);
  process.exit(1);
}
const fadeSource = source[1].match(/starMaterial\.uniforms\.uOpacity\.value = (smooth\([^;]*\));/);
if (!fadeSource || !/elevation/.test(fadeSource[1])) {
  console.error(`the opacity of the stars of the page ${page} does not follow the elevation of the cycle`);
  process.exit(1);
}
const smoothApi = new Function(`${extractFunction("smooth")}\nreturn smooth;`)();
const phaseApi = new Function(`${extractFunction("phaseName")}\nreturn phaseName;`)();
const fade = new Function("smooth", "elevation", `return ${fadeSource[1]};`);
const nightElevation = Math.sin(((0 - 6) / 12) * Math.PI);
const dayElevation = Math.sin(((12 - 6) / 12) * Math.PI);
if (phaseApi(0) !== "night") {
  console.error(`the phase of the cycle of the page ${page} is no night at midnight`);
  process.exit(1);
}
if (phaseApi(12) !== "day") {
  console.error(`the phase of the cycle of the page ${page} is no day at noon`);
  process.exit(1);
}
if (Math.abs(fade(smoothApi, nightElevation) - 1) > 1e-9) {
  console.error(`the stars of the page ${page} do not shine at night`);
  process.exit(1);
}
if (Math.abs(fade(smoothApi, dayElevation)) > 1e-9) {
  console.error(`the stars of the page ${page} do not go out in the day`);
  process.exit(1);
}
NODE
done

[ "$failed" -eq 0 ] && echo "OK: the README of the challenge is there, its references resolve, every page parses and the gear math of the city holds"

exit "$failed"
