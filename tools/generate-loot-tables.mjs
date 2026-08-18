#!/usr/bin/env node

import fs from "node:fs/promises";
import path from "node:path";
import os from "node:os";

const TMB_CSV_URL = "https://thatsmybis.com/loot/table/burning-crusade/html";
const NAPALM_TBC_CACHE_URL = "https://raw.githubusercontent.com/Napalmsteak/Classic-WoW-Item-Caches/main/TBC%20Classic%20Cache.json";
const WOWHEAD_ITEM_URL = (itemId) => `https://www.wowhead.com/tbc/item=${itemId}`;
const OUTPUT_PATH = "TbcRaidCoach/Data/LootTables.lua";
const CACHE_DIR = path.join(os.tmpdir(), "tbc-raid-coach-loot-cache");

const raids = {
  "Karazhan": { id: "karazhan", phase: 1 },
  "Gruul's Lair": { id: "gruuls_lair", phase: 1 },
  "Magtheridon's Lair": { id: "magtheridons_lair", phase: 1 },
  "Serpentshrine Cavern": { id: "serpentshrine_cavern", phase: 2 },
  "Tempest Keep": { id: "tempest_keep", phase: 2 },
  "Hyjal Summit": { id: "mount_hyjal", phase: 3, display: "Mount Hyjal" },
  "Black Temple": { id: "black_temple", phase: 3 },
  "Zul'Aman": { id: "zulaman", phase: 4 },
  "Sunwell Plateau": { id: "sunwell_plateau", phase: 5 },
};

const encounterBySource = {
  "Karazhan::Attumen": "attumen",
  "Karazhan::Moroes": "moroes",
  "Karazhan::Maiden": "maiden_of_virtue",
  "Karazhan::Opera Event": "opera_event",
  "Karazhan::The Curator": "curator",
  "Karazhan::Shade of Aran": "shade_of_aran",
  "Karazhan::Illhoof": "terestian_illhoof",
  "Karazhan::Netherspite": "netherspite",
  "Karazhan::Chess Event": "chess_event",
  "Karazhan::Malchezaar": "prince_malchezaar",
  "Karazhan::Nightbane": "nightbane",
  "Karazhan::Servants": "servant_quarters",

  "Gruul's Lair::Maulgar": "high_king_maulgar",
  "Gruul's Lair::Gruul": "gruul",
  "Magtheridon's Lair::Magtheridon": "magtheridon",

  "Serpentshrine Cavern::Hydross": "hydross",
  "Serpentshrine Cavern::Lurker Below": "lurker_below",
  "Serpentshrine Cavern::Leotheras": "leotheras",
  "Serpentshrine Cavern::Karathress": "fathomlord_karathress",
  "Serpentshrine Cavern::Morogrim": "morogrim_tidewalker",
  "Serpentshrine Cavern::Lady Vashj": "vashj",

  "Tempest Keep::Al'ar": "alar",
  "Tempest Keep::Void Reaver": "void_reaver",
  "Tempest Keep::Solarian": "solarian",
  "Tempest Keep::Kael'thas": "kaelthas",

  "Hyjal Summit::Winterchill": "rage_winterchill",
  "Hyjal Summit::Anetheron": "anetheron",
  "Hyjal Summit::Kaz'rogal": "kazrogal",
  "Hyjal Summit::Azgalor": "azgalor",
  "Hyjal Summit::Archimonde": "archimonde",

  "Black Temple::Naj'entus": "najentus",
  "Black Temple::Supremus": "supremus",
  "Black Temple::Shade": "shade_of_akama",
  "Black Temple::Gorefiend": "teron_gorefiend",
  "Black Temple::Gurtogg": "gurtogg_bloodboil",
  "Black Temple::Reliquary": "reliquary_of_souls",
  "Black Temple::Shahraz": "mother_shahraz",
  "Black Temple::Council": "illidari_council",
  "Black Temple::Illidan": "illidan",

  "Zul'Aman::Nalorakk": "nalorakk",
  "Zul'Aman::Akil'zon": "akilzon",
  "Zul'Aman::Jan'alai": "janalai",
  "Zul'Aman::Halazzi": "halazzi",
  "Zul'Aman::Malacrass": "hex_lord_malacrass",
  "Zul'Aman::Zul'jin": "zuljin",

  "Sunwell Plateau::Kalecgos": "kalecgos",
  "Sunwell Plateau::Brutallus": "brutallus",
  "Sunwell Plateau::Felmyst": "felmyst",
  "Sunwell Plateau::Eredar Twins": "eredar_twins",
  "Sunwell Plateau::M'uru": "muru",
  "Sunwell Plateau::Kil'Jaeden": "kiljaeden",
};

const wowheadBossAliases = {
  "Karazhan::Attumen": ["Attumen the Huntsman", "Midnight"],
  "Karazhan::Opera Event": ["The Big Bad Wolf", "Julianne", "Romulo", "The Crone"],
  "Karazhan::Servants": ["Hyakiss the Lurker", "Rokad the Ravager", "Shadikith the Glider"],
  "Karazhan::Malchezaar": ["Prince Malchezaar"],
  "Karazhan::Illhoof": ["Terestian Illhoof"],
  "Karazhan::Maiden": ["Maiden of Virtue"],
  "Karazhan::The Curator": ["The Curator"],
  "Gruul's Lair::Maulgar": ["High King Maulgar"],
  "Gruul's Lair::Gruul": ["Gruul the Dragonkiller"],
  "Serpentshrine Cavern::Lurker Below": ["The Lurker Below"],
  "Serpentshrine Cavern::Karathress": ["Fathom-Lord Karathress"],
  "Tempest Keep::Solarian": ["High Astromancer Solarian"],
  "Tempest Keep::Kael'thas": ["Kael'thas Sunstrider"],
  "Hyjal Summit::Winterchill": ["Rage Winterchill"],
  "Black Temple::Naj'entus": ["High Warlord Naj'entus"],
  "Black Temple::Shade": ["Shade of Akama"],
  "Black Temple::Gorefiend": ["Teron Gorefiend"],
  "Black Temple::Gurtogg": ["Gurtogg Bloodboil"],
  "Black Temple::Reliquary": ["Essence of Suffering", "Essence of Desire", "Essence of Anger"],
  "Black Temple::Shahraz": ["Mother Shahraz"],
  "Black Temple::Council": ["Gathios the Shatterer", "High Nethermancer Zerevor", "Lady Malande", "Veras Darkshadow", "Illidari Council"],
  "Black Temple::Illidan": ["Illidan Stormrage"],
  "Zul'Aman::Malacrass": ["Hex Lord Malacrass"],
  "Sunwell Plateau::Eredar Twins": ["Grand Warlock Alythess", "Lady Sacrolash", "Eredar Twins"],
  "Sunwell Plateau::Kil'Jaeden": ["Kil'jaeden", "Kil'Jaeden"],
};

function parseCsvLine(line) {
  const values = [];
  let current = "";
  let quoted = false;
  for (let index = 0; index < line.length; index += 1) {
    const char = line[index];
    if (quoted) {
      if (char === "\"" && line[index + 1] === "\"") {
        current += "\"";
        index += 1;
      } else if (char === "\"") {
        quoted = false;
      } else {
        current += char;
      }
    } else if (char === "\"") {
      quoted = true;
    } else if (char === ",") {
      values.push(current);
      current = "";
    } else {
      current += char;
    }
  }
  values.push(current);
  return values;
}

function normalize(value) {
  return String(value || "")
    .toLowerCase()
    .replace(/&/g, "and")
    .replace(/[^a-z0-9]+/g, "_")
    .replace(/^_+|_+$/g, "");
}

function luaString(value) {
  return `"${String(value || "").replace(/\\/g, "\\\\").replace(/"/g, "\\\"")}"`;
}

function sourceKind(sourceName) {
  const normalized = normalize(sourceName);
  if (normalized === "trash") {
    return "trash";
  }
  if (normalized === "recipes") {
    return "recipe";
  }
  if (normalized === "timed_event") {
    return "timed";
  }
  return "boss";
}

function sourceAliases(instanceName, sourceName) {
  const key = `${instanceName}::${sourceName}`;
  return [sourceName, ...(wowheadBossAliases[key] || [])].map(normalize);
}

function extractDroppedBy(html) {
  const marker = "id: 'dropped-by'";
  const markerIndex = html.indexOf(marker);
  if (markerIndex === -1) {
    return [];
  }

  const dataIndex = html.indexOf("data:", markerIndex);
  if (dataIndex === -1) {
    return [];
  }

  const arrayStart = html.indexOf("[", dataIndex);
  if (arrayStart === -1) {
    return [];
  }

  let depth = 0;
  let inString = false;
  let escaped = false;
  for (let index = arrayStart; index < html.length; index += 1) {
    const char = html[index];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char === "\\") {
        escaped = true;
      } else if (char === "\"") {
        inString = false;
      }
    } else if (char === "\"") {
      inString = true;
    } else if (char === "[") {
      depth += 1;
    } else if (char === "]") {
      depth -= 1;
      if (depth === 0) {
        const json = html.slice(arrayStart, index + 1);
        try {
          return JSON.parse(json);
        } catch {
          return [];
        }
      }
    }
  }

  return [];
}

async function fetchText(url, cacheKey, options = {}) {
  const required = options.required !== false;
  await fs.mkdir(CACHE_DIR, { recursive: true });
  const cachePath = path.join(CACHE_DIR, cacheKey);
  try {
    return await fs.readFile(cachePath, "utf8");
  } catch {
    let response;
    for (let attempt = 1; attempt <= 2; attempt += 1) {
      response = await fetch(url, {
        headers: {
          "Accept": "text/html,application/json,text/plain,*/*",
          "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) TbcRaidCoachLootGenerator/1.0",
        },
      });
      if (response.ok) {
        break;
      }
      if (attempt < 2) {
        await new Promise((resolve) => setTimeout(resolve, 1000));
      }
    }
    if (!response || !response.ok) {
      const message = `Fetch failed ${response ? response.status : "unknown"} for ${url}`;
      if (!required) {
        console.error(`[loot] warning: ${message}`);
        return null;
      }
      throw new Error(message);
    }
    const text = await response.text();
    await fs.writeFile(cachePath, text, "utf8");
    return text;
  }
}

async function readCachedText(cacheKey) {
  try {
    return await fs.readFile(path.join(CACHE_DIR, cacheKey), "utf8");
  } catch {
    return null;
  }
}

async function mapLimit(values, limit, task) {
  const results = new Array(values.length);
  let next = 0;
  const workers = Array.from({ length: limit }, async () => {
    while (next < values.length) {
      const index = next;
      next += 1;
      results[index] = await task(values[index], index);
    }
  });
  await Promise.all(workers);
  return results;
}

function dropRateFor(source, droppedBy) {
  const aliases = sourceAliases(source.instanceName, source.sourceName);
  const candidate = droppedBy.find((drop) => aliases.includes(normalize(drop.name)));
  const count = Number(candidate && candidate.count);
  const outOf = Number(candidate && candidate.outof);
  if (!candidate || !Number.isFinite(count) || !Number.isFinite(outOf) || count <= 0 || outOf <= 0) {
    return null;
  }
  return {
    count,
    outOf,
    dropRate: Number(((count / outOf) * 100).toFixed(2)),
    statisticBossName: candidate.name,
  };
}

function parseNapalmDropChance(item) {
  const tooltip = String(item.tooltipHtml || "");
  const match = tooltip.match(/Drop Chance:\s*([0-9.]+)%/i);
  return match ? Number(match[1]) : null;
}

function napalmDropRateFor(source, item) {
  if (!item) {
    return null;
  }
  const aliases = sourceAliases(source.instanceName, source.sourceName);
  const bossNames = item.bossNames || [];
  const matchedBoss = bossNames.find((bossName) => aliases.includes(normalize(bossName)));
  if (!matchedBoss) {
    return null;
  }
  const dropRate = parseNapalmDropChance(item);
  if (dropRate === null) {
    return null;
  }
  return {
    dropRate,
    statisticBossName: matchedBoss,
  };
}

function buildRows(csvText) {
  const [header, ...lines] = csvText.trim().split(/\r?\n/);
  if (!header.startsWith("instance_name,source_name,item_name")) {
    throw new Error("Unexpected TMB CSV header");
  }

  return lines
    .map(parseCsvLine)
    .filter((row) => raids[row[0]])
    .map((row) => {
      const [instanceName, sourceName, itemName, itemQuality, itemId, url] = row;
      const raid = raids[instanceName];
      const key = `${instanceName}::${sourceName}`;
      return {
        instanceName,
        raidId: raid.id,
        raidName: raid.display || instanceName,
        phase: raid.phase,
        sourceName,
        sourceKind: sourceKind(sourceName),
        encounterId: encounterBySource[key] || null,
        itemName,
        quality: itemQuality,
        itemId: Number(itemId),
        url,
      };
    });
}

async function main() {
  const csvText = await fetchText(TMB_CSV_URL, "tmb-burning-crusade.csv");
  const napalmText = await fetchText(NAPALM_TBC_CACHE_URL, "napalm-tbc-cache.json");
  const napalmByItemId = new Map(JSON.parse(napalmText).map((item) => [Number(item.itemId), item]));
  const rows = buildRows(csvText);
  const itemIds = [...new Set(rows.map((row) => row.itemId))].sort((a, b) => a - b);
  const progressEvery = Math.max(25, Math.floor(itemIds.length / 20));
  let completed = 0;
  let wowheadBlocked = false;

  const droppedByByItemId = new Map();
  await mapLimit(itemIds, 4, async (itemId) => {
    const cacheKey = `wowhead-item-${itemId}.html`;
    let html = await readCachedText(cacheKey);
    if (!html && !wowheadBlocked) {
      html = await fetchText(WOWHEAD_ITEM_URL(itemId), cacheKey, { required: false });
      if (!html) {
        wowheadBlocked = true;
      }
    }
    droppedByByItemId.set(itemId, html ? extractDroppedBy(html) : []);
    completed += 1;
    if (completed % progressEvery === 0 || completed === itemIds.length) {
      console.error(`[loot] fetched ${completed}/${itemIds.length}`);
    }
  });

  for (const row of rows) {
    if (row.sourceKind !== "boss") {
      continue;
    }
    const rate = dropRateFor(row, droppedByByItemId.get(row.itemId) || []);
    const napalmRate = rate || napalmDropRateFor(row, napalmByItemId.get(row.itemId));
    if (napalmRate) {
      Object.assign(row, napalmRate);
    }
  }

  const byItem = new Map();
  for (const row of rows) {
    if (!byItem.has(row.itemId)) {
      byItem.set(row.itemId, {
        itemId: row.itemId,
        name: row.itemName,
        quality: row.quality,
        url: row.url,
        sources: [],
      });
    }
    byItem.get(row.itemId).sources.push(row);
  }

  const lines = [
    "local ADDON_NAME, ns = ...",
    "local Addon = TbcRaidCoach",
    "",
    "-- Generated by tools/generate-loot-tables.mjs.",
    "-- Sources: That's My BIS Burning Crusade CSV and Wowhead TBC item dropped-by statistics.",
    `-- Generated at: ${new Date().toISOString()}`,
    "",
    "Addon.lootByItemId = {",
  ];

  for (const item of [...byItem.values()].sort((a, b) => a.itemId - b.itemId)) {
    lines.push(`    [${item.itemId}] = {`);
    lines.push(`        itemId = ${item.itemId},`);
    lines.push(`        name = ${luaString(item.name)},`);
    lines.push(`        quality = ${luaString(item.quality)},`);
    lines.push(`        url = ${luaString(item.url)},`);
    lines.push("        sources = {");
    for (const source of item.sources.sort((a, b) => {
      const raidCompare = a.phase - b.phase || a.raidName.localeCompare(b.raidName);
      return raidCompare || a.sourceName.localeCompare(b.sourceName);
    })) {
      const parts = [
        `raidId = ${luaString(source.raidId)}`,
        `raidName = ${luaString(source.raidName)}`,
        `phase = ${source.phase}`,
        `sourceName = ${luaString(source.sourceName)}`,
        `sourceKind = ${luaString(source.sourceKind)}`,
      ];
      if (source.encounterId) {
        parts.push(`encounterId = ${luaString(source.encounterId)}`);
      }
      if (source.dropRate !== undefined) {
        parts.push(`dropRate = ${source.dropRate}`);
        if (Number.isFinite(source.count) && Number.isFinite(source.outOf)) {
          parts.push(`count = ${source.count}`);
          parts.push(`outOf = ${source.outOf}`);
        }
        parts.push(`statisticBossName = ${luaString(source.statisticBossName)}`);
      }
      lines.push(`            { ${parts.join(", ")} },`);
    }
    lines.push("        },");
    lines.push("    },");
  }

  lines.push("}");
  lines.push("");
  lines.push("Addon.lootByEncounterId = {}");
  lines.push("for itemId, item in pairs(Addon.lootByItemId) do");
  lines.push("    for _, source in ipairs(item.sources or {}) do");
  lines.push("        if source.encounterId then");
  lines.push("            Addon.lootByEncounterId[source.encounterId] = Addon.lootByEncounterId[source.encounterId] or {}");
  lines.push("            table.insert(Addon.lootByEncounterId[source.encounterId], itemId)");
  lines.push("        end");
  lines.push("    end");
  lines.push("end");
  lines.push("");
  lines.push("Addon.lootTableMetadata = {");
  lines.push(`    generatedAt = ${luaString(new Date().toISOString())},`);
  lines.push(`    itemCount = ${byItem.size},`);
  lines.push(`    rowCount = ${rows.length},`);
  lines.push(`    source = ${luaString("That's My BIS CSV + Wowhead TBC dropped-by statistics")},`);
  lines.push("}");
  lines.push("");

  await fs.writeFile(OUTPUT_PATH, `${lines.join("\n")}`, "utf8");
  const withRates = rows.filter((row) => row.dropRate !== undefined).length;
  console.error(`[loot] wrote ${OUTPUT_PATH}: ${byItem.size} items, ${rows.length} rows, ${withRates} rows with matched drop rates`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
