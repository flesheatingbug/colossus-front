const { defineConfig } = require("@playwright/test");

module.exports = defineConfig({
  testDir: __dirname,
  timeout: 120_000,
  expect: { timeout: 30_000 }, // CI draws the 3D scenes without a graphics card
  fullyParallel: true,
  workers: 2,
  forbidOnly: !!process.env.CI,
  reporter: "list",
  use: { browserName: "chromium", viewport: { width: 1280, height: 800 } },
});
