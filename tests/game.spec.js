// Opens the built index.html straight from disk, the way a player does.
const { test, expect } = require("@playwright/test");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const GAME = pathToFileURL(path.join(__dirname, "..", "index.html")).href;
const SAVE = "colossus1";

const errors = [];
test.beforeEach(async ({ page }) => {
  errors.length = 0;
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
  // The web fonts are optional, so the checks don't depend on the network.
  await page.route(/^https?:/, (route) => route.fulfill({ contentType: "text/css", body: "" }));
});
test.afterEach(() => expect(errors, "script errors").toEqual([]));

const doorsOpen = (page) => expect(page.locator("body")).not.toHaveClass(/shut/);
const readSave = (page) => page.evaluate((key) => JSON.parse(localStorage.getItem(key)), SAVE);

async function startMapOnly(page) {
  await page.getByRole("button", { name: "Map only" }).click();
  await page.getByRole("button", { name: "Start campaign" }).click();
  await expect(page.locator("#tTurn")).toBeVisible();
  await expect(page.locator("#title")).toBeHidden();
  await doorsOpen(page);
}

async function endRound(page, next) {
  await page.getByRole("button", { name: "End turn" }).click();
  await expect(page.locator("#tTurn")).toHaveText(String(next));
  await doorsOpen(page);
}

test("title screen loads and draws its 3D scene", async ({ page }) => {
  await page.goto(GAME);
  await expect(page.getByRole("heading", { name: "Colossus Front" })).toBeVisible();
  await expect(page.locator("#resume")).toBeHidden();
  expect(await page.evaluate(() => !!GL), "WebGL is available").toBe(true);
  await page.evaluate(() => new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done))));
});

test("one Map only round, and resume after a reload", async ({ page }) => {
  // The game's own Fast graphics setting: without a graphics card, High takes about 15 seconds a click.
  await page.setViewportSize({ width: 800, height: 600 });
  // Set it on the page, not in an init script: writing localStorage there can lose the save on reload.
  await page.goto(GAME);
  await page.getByLabel("Graphics").selectOption("Fast");
  await page.reload();
  await startMapOnly(page);
  await expect(page.locator("#tTurn")).toHaveText("1");
  await endRound(page, 2);

  const saved = await readSave(page);
  expect(saved.mode).toBe("strat");
  expect(saved.turn).toBe(2);
  const status = await page.locator("#top .st b").allTextContents();

  await page.reload();
  await page.getByRole("button", { name: "Continue campaign" }).click();
  await expect(page.locator("#tTurn")).toBeVisible();
  await doorsOpen(page);
  expect(await page.locator("#top .st b").allTextContents()).toEqual(status);
  await endRound(page, 3);
});

test.describe("damaged save", () => {
  // These are about the save, not the 3D title scene, so they skip WebGL to stay quick.
  test.beforeEach(async ({ page }) => {
    await page.addInitScript(() => {
      const real = HTMLCanvasElement.prototype.getContext;
      HTMLCanvasElement.prototype.getContext = function (type, ...rest) {
        return type.includes("webgl") ? null : real.call(this, type, ...rest);
      };
    });
    await page.goto(GAME);
    // three.js logs an error when WebGL is missing, and the game carries on without it.
    errors.length = 0;
  });

  const rival = (d) => d.t.find((t) => t.o >= 0 && t.o !== d.me);
  const mine = (d) => d.t.find((t) => t.o === d.me);
  const reloadWith = async (page, text) => {
    await page.evaluate(([key, value]) => localStorage.setItem(key, value), [SAVE, text]);
    await page.reload();
    errors.length = 0;
  };

  const refused = {
    "a bare number": () => 5,
    "an empty object": () => ({}),
    "no countries": (d) => ({ ...d, t: undefined }),
    "a missing country": (d) => ((d.t[3] = null), d),
    "an unknown empire": (d) => ({ ...d, me: 9 }),
    "no credits": (d) => ({ ...d, cr: null }),
    "an unknown machine": (d) => ((mine(d).u = [{ id: 1, c: 99, hp: 1, k: 0 }]), d),
    "an unknown machine in a rival factory": (d) => ((rival(d).fac = { bays: [{ c: 99, l: 1 }], lvl: 1 }), d),
  };
  for (const [name, damage] of Object.entries(refused)) {
    test(`${name} is refused and a new campaign can start`, async ({ page }) => {
      await startMapOnly(page);
      await reloadWith(page, JSON.stringify(damage(await readSave(page))));
      await page.getByRole("button", { name: "Continue campaign" }).click();
      await expect(page.getByRole("heading", { name: "This campaign cannot be opened" })).toBeVisible();
      await doorsOpen(page);
      await page.getByRole("button", { name: "Close" }).click();
      await startMapOnly(page);
      await expect(page.locator("#tTurn")).toHaveText("1");
    });
  }

  test("text that is not a save offers no campaign to continue", async ({ page }) => {
    await reloadWith(page, '{"v":2,"seed":12');
    await expect(page.locator("#resume")).toBeHidden();
    await startMapOnly(page);
  });

  test("an order to a country that does not exist is dropped", async ({ page }) => {
    await startMapOnly(page);
    const save = await readSave(page);
    rival(save).u = [{ id: 1, c: 0, hp: 1, k: 0, ord: 999 }];
    await reloadWith(page, JSON.stringify(save));
    await page.getByRole("button", { name: "Continue campaign" }).click();
    await doorsOpen(page);
    await endRound(page, 2);
  });
});
