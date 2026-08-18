#!/usr/bin/env node

import fs from "node:fs/promises";
import path from "node:path";

const DEFAULT_WOW_ROOT = "/Applications/World of Warcraft/_anniversary_/WTF/Account";
const ENCOUNTER_ROOT = "TbcRaidCoach/Encounters";
const OUTPUT_LIMIT = Number(process.env.TRC_RECORDER_LIMIT || 8);

const ignoredNpcIds = new Set([
  1964, 2630, 5913, 5923, 5924, 5925, 7555, 10467, 10557, 15430, 15438, 15439,
  15447, 15463, 15464, 15474, 15479, 15480, 15488, 15489, 15496, 15497, 17539,
  19668, 22486, 22487, 24025, 24780, 25305,
  21218, 21220, 21221, 21225, 21226, 21228, 21229, 21230, 21231, 21232, 21246,
  21251, 21253, 21263, 21298, 21299, 21301, 21339, 21863, 21934, 21987, 22207,
  22238, 22250, 22335, 22347, 22352, 19389, 21350,
  570, 1122, 1123, 1124, 1125, 1127, 1128, 1131, 1134, 1135, 1138, 1201, 1211,
  1260, 1397, 14822, 17901, 18136, 18137, 18214, 18282, 18912, 19947, 21508,
  22144, 4973, 5143, 5618, 8720, 11053, 173754,
]);

const ignoredSpellIds = new Set([
  1604,
  2062,
  2893,
]);

const ignoredNamePatterns = [
  "totem",
  "shadowfiend",
  "treant",
  "fire elemental",
  "earth elemental",
  "dancing flames",
  "field repair bot",
  "firework helper",
  "theramore",
  "combat dummy",
  "practicing guard",
  "archery target",
  "a'dal",
];

function repoRoot() {
  return path.resolve(path.dirname(new URL(import.meta.url).pathname), "..");
}

async function walk(dir, predicate, acc = []) {
  let entries;
  try {
    entries = await fs.readdir(dir, { withFileTypes: true });
  } catch {
    return acc;
  }
  for (const entry of entries) {
    const fullPath = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      await walk(fullPath, predicate, acc);
    } else if (predicate(fullPath)) {
      acc.push(fullPath);
    }
  }
  return acc;
}

function extractBalancedTable(source, key) {
  const marker = `["${key}"]`;
  const markerIndex = source.indexOf(marker);
  if (markerIndex === -1) {
    return "";
  }
  const start = source.indexOf("{", markerIndex);
  if (start === -1) {
    return "";
  }

  let depth = 0;
  let quote = null;
  let escaped = false;
  for (let index = start; index < source.length; index += 1) {
    const char = source[index];
    if (quote) {
      if (escaped) {
        escaped = false;
      } else if (char === "\\") {
        escaped = true;
      } else if (char === quote) {
        quote = null;
      }
      continue;
    }
    if (char === "\"" || char === "'") {
      quote = char;
    } else if (char === "{") {
      depth += 1;
    } else if (char === "}") {
      depth -= 1;
      if (depth === 0) {
        return source.slice(start, index + 1);
      }
    }
  }
  return "";
}

function splitTopLevelTables(tableSource) {
  const entries = [];
  let current = "";
  let depth = 0;
  let quote = null;
  let escaped = false;
  let collecting = false;

  for (let index = 1; index < tableSource.length - 1; index += 1) {
    const char = tableSource[index];
    if (quote) {
      current += char;
      if (escaped) {
        escaped = false;
      } else if (char === "\\") {
        escaped = true;
      } else if (char === quote) {
        quote = null;
      }
      continue;
    }
    if (char === "\"" || char === "'") {
      quote = char;
      current += char;
    } else if (char === "{") {
      depth += 1;
      collecting = true;
      current += char;
    } else if (char === "}") {
      depth -= 1;
      current += char;
      if (depth === 0 && collecting) {
        entries.push(current);
        current = "";
        collecting = false;
      }
    } else if (collecting) {
      current += char;
    }
  }
  return entries;
}

function parseScalar(raw) {
  if (raw == null) {
    return undefined;
  }
  const trimmed = raw.trim();
  if (trimmed.startsWith("\"")) {
    return trimmed.slice(1, -1).replace(/\\"/g, "\"").replace(/\\\\/g, "\\");
  }
  if (trimmed === "true") {
    return true;
  }
  if (trimmed === "false") {
    return false;
  }
  const numeric = Number(trimmed);
  return Number.isFinite(numeric) ? numeric : trimmed;
}

function parseRecorderEntries(tableSource) {
  if (!tableSource) {
    return [];
  }
  return splitTopLevelTables(tableSource).map((entry) => {
    const row = {};
    const outerKey = entry.match(/^\s*\[(\d+)\]\s*=/);
    if (outerKey) {
      row.mapKey = Number(outerKey[1]);
    }
    for (const match of entry.matchAll(/\["([^"]+)"\]\s*=\s*("[^"]*"|[-\d.]+|true|false)/g)) {
      row[match[1]] = parseScalar(match[2]);
    }
    return row;
  });
}

function addMappedName(map, npcId, name) {
  npcId = Number(npcId);
  if (!Number.isFinite(npcId)) {
    return;
  }
  if (!map.has(npcId)) {
    map.set(npcId, new Set());
  }
  if (name) {
    map.get(npcId).add(String(name).trim().toLowerCase());
  }
}

async function mappedNpcs() {
  const root = repoRoot();
  const files = await walk(path.join(root, ENCOUNTER_ROOT), (file) => file.endsWith(".lua"));
  const ids = new Map();
  for (const file of files) {
    const source = await fs.readFile(file, "utf8");
    const encounterName = source.match(/\bname\s*=\s*"([^"]+)"/)?.[1];
    for (const match of source.matchAll(/\bnpcId\s*=\s*(\d+)/g)) {
      addMappedName(ids, match[1], encounterName);
    }
    for (const match of source.matchAll(/\bnpcIds\s*=\s*\{([^}]*)\}/g)) {
      for (const idMatch of match[1].matchAll(/\d+/g)) {
        addMappedName(ids, idMatch[0], encounterName);
      }
    }
    for (const match of source.matchAll(/\{[^{}]*?\bname\s*=\s*"([^"]+)"[^{}]*?\bnpcId\s*=\s*(\d+)/gs)) {
      addMappedName(ids, match[2], match[1]);
    }
    for (const match of source.matchAll(/\{[^{}]*?\bname\s*=\s*"([^"]+)"[^{}]*?\bnpcIds\s*=\s*\{([^}]*)\}/gs)) {
      for (const idMatch of match[2].matchAll(/\d+/g)) {
        addMappedName(ids, idMatch[0], match[1]);
      }
    }
  }
  return ids;
}

async function mappedSpellIds() {
  const root = repoRoot();
  const files = await walk(path.join(root, ENCOUNTER_ROOT), (file) => file.endsWith(".lua"));
  const ids = new Set();
  for (const file of files) {
    const source = await fs.readFile(file, "utf8");
    for (const match of source.matchAll(/\bspellId\s*=\s*(\d+)/g)) {
      ids.add(Number(match[1]));
    }
    for (const match of source.matchAll(/\bspellIds\s*=\s*\{([^}]*)\}/g)) {
      for (const idMatch of match[1].matchAll(/\d+/g)) {
        ids.add(Number(idMatch[0]));
      }
    }
  }
  return ids;
}

function ignoredByName(name) {
  const normalized = String(name || "").trim().toLowerCase();
  return ignoredNamePatterns.some((pattern) => normalized.includes(pattern));
}

function isActionableNpc(item, mappedIds) {
  const npcId = Number(item.npcId ?? item.mapKey);
  if (item.encounterId == null) {
    return false;
  }
  if (!Number.isFinite(npcId)) {
    return false;
  }
  if (mappedIds.has(npcId)) {
    return false;
  }
  if (ignoredNpcIds.has(npcId)) {
    return false;
  }
  return !ignoredByName(item.name);
}

function mappedNpcNameMatches(item, mappedIds) {
  const sourceNpcId = Number(item.sourceNpcId);
  if (!mappedIds.has(sourceNpcId)) {
    return false;
  }
  const sourceName = String(item.sourceName || "").trim().toLowerCase();
  if (!sourceName) {
    return true;
  }
  const names = mappedIds.get(sourceNpcId) || new Set();
  return names.has(sourceName);
}

function isActionableSpell(item, mappedIds, mappedSpells) {
  const spellId = Number(item.spellId ?? item.mapKey);
  const sourceNpcId = Number(item.sourceNpcId);
  if (!Number.isFinite(spellId) || spellId <= 20 || ignoredSpellIds.has(spellId) || typeof item.spellName !== "string" || item.spellName === "-1") {
    return false;
  }
  if (mappedSpells.has(spellId)) {
    return false;
  }
  if (!Number.isFinite(sourceNpcId)) {
    return false;
  }
  if (ignoredNpcIds.has(sourceNpcId) || ignoredByName(item.sourceName)) {
    return false;
  }
  if (mappedIds.has(sourceNpcId)) {
    return mappedNpcNameMatches(item, mappedIds);
  }
  return item.encounterId != null;
}

function topRows(rows, limit) {
  return rows
    .slice()
    .sort((left, right) => Number(right.count || 0) - Number(left.count || 0))
    .slice(0, limit);
}

async function analyzeFile(file, mappedIds, mappedSpells) {
  const source = await fs.readFile(file, "utf8");
  const unknownSpells = parseRecorderEntries(extractBalancedTable(source, "unknownSpells"));
  const unknownNpcs = parseRecorderEntries(extractBalancedTable(source, "unknownNpcs"));
  const actionableSpells = unknownSpells.filter((item) => isActionableSpell(item, mappedIds, mappedSpells));
  const actionableNpcs = unknownNpcs.filter((item) => isActionableNpc(item, mappedIds));
  const ignoredSpells = unknownSpells.length - actionableSpells.length;
  const ignoredNpcs = unknownNpcs.length - actionableNpcs.length;

  console.log(`\n${file}`);
  console.log(`  unknown spells: ${actionableSpells.length} actionable / ${ignoredSpells} ignored noise`);
  for (const item of topRows(actionableSpells, OUTPUT_LIMIT)) {
    console.log(`    spell ${item.spellId || item.mapKey} ${item.spellName || "unknown"} x${item.count || 0} source=${item.sourceName || "unknown"} encounter=${item.encounterId || "none"}`);
  }
  console.log(`  unknown NPCs: ${actionableNpcs.length} actionable / ${ignoredNpcs} ignored noise`);
  for (const item of topRows(actionableNpcs, OUTPUT_LIMIT)) {
    console.log(`    npc ${item.npcId || item.mapKey} ${item.name || "unknown"} x${item.count || 0} encounter=${item.encounterId || "none"}`);
  }
}

async function main() {
  const files = process.argv.slice(2);
  const savedFiles = files.length > 0
    ? files
    : await walk(DEFAULT_WOW_ROOT, (file) => file.endsWith(path.join("SavedVariables", "TbcRaidCoach.lua")));
  if (savedFiles.length === 0) {
    throw new Error(`No TbcRaidCoach SavedVariables found. Pass file paths explicitly or check ${DEFAULT_WOW_ROOT}.`);
  }
  const mappedIds = await mappedNpcs();
  const mappedSpells = await mappedSpellIds();
  for (const file of savedFiles) {
    await analyzeFile(file, mappedIds, mappedSpells);
  }
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
