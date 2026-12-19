// Validate the actual installed Pi runtime without launching a session.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = new URL("../.pi/agent/", import.meta.url);
const pi =
  process.argv[2] ??
  resolve(
    execFileSync("npm", ["root", "-g"], { encoding: "utf8" }).trim(),
    "@earendil-works/pi-coding-agent",
  );
const dir = pathToFileURL(resolve(pi, "dist/modes/interactive/theme") + "/");
const readJson = (path) => JSON.parse(readFileSync(path, "utf8"));
const require = createRequire(dir);
const { Compile } = await import(
  pathToFileURL(require.resolve("typebox/compile"))
);
const schema = readJson(new URL("theme-schema.json", dir));
const compiled = Compile(schema);
const { validateThemeJson } = await import(new URL("theme-json.js", dir));
const { THEME_TOKENS } = await import(new URL("theme-tokens.js", dir));
const api = await import(new URL("theme.js", dir));
api.setThemeJsonValidator(validateThemeJson);

const setting = readJson(new URL("settings.json", root)).theme;
for (const [appearance, name] of [
  ["light", "folio-linen"],
  ["dark", "folio-walnut"],
]) {
  assert.equal(api.resolveThemeSetting(setting, appearance), name);
  const file = fileURLToPath(new URL(`themes/${name}.json`, root));
  const json = readJson(file);
  assert(
    compiled.Check(json),
    JSON.stringify([...compiled.Errors(json)], null, 2),
  );
  assert.deepEqual(
    Object.keys(json.colors).sort(),
    Object.keys(THEME_TOKENS).sort(),
  );
  validateThemeJson(name, json);

  for (const mode of ["truecolor", "256color"]) {
    const theme = api.loadThemeFromPath(file, mode);
    assert.equal(theme.name, name);
    assert.equal(theme.appearance, appearance);
    for (const [token, value] of Object.entries(json.colors)) {
      const hex = json.vars[value] ?? value;
      assert.match(hex, /^#[0-9a-f]{6}$/i);
      const bg = THEME_TOKENS[token].slot === "background";
      const prefix = bg ? 48 : 38;
      const ansi = bg ? theme.getBgAnsi(token) : theme.getFgAnsi(token);
      if (mode === "truecolor") {
        const rgb = hex
          .slice(1)
          .match(/../g)
          .map((part) => parseInt(part, 16));
        assert.equal(ansi, `\x1b[${prefix};2;${rgb.join(";")}m`, token);
      } else {
        assert.match(ansi, new RegExp(`^\\x1b\\[${prefix};5;\\d+m$`), token);
      }
    }
    for (const level of [
      "off",
      "minimal",
      "low",
      "medium",
      "high",
      "xhigh",
      "max",
    ]) {
      assert(theme.getThinkingBorderColor(level)("border").includes("border"));
    }
  }

  api.setRegisteredThemes([api.loadThemeFromPath(file, "truecolor")]);
  assert.deepEqual(api.getThemeExportColors(name), {
    pageBg: json.vars.bg,
    cardBg: json.vars.bar,
    infoBg: json.vars.line,
  });
  assert.equal(api.getResolvedThemeColors(name).text.toUpperCase(), json.vars.fg);
  console.log(
    `${name}: ${Object.keys(json.colors).length} tokens, schema, runtime and exports passed`,
  );
}
