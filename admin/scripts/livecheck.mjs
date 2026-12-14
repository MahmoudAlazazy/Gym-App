import { chromium } from "playwright";
const url = process.argv[2];
const browser = await chromium.launch();
const ctx = await browser.newContext({ viewport: { width: 1280, height: 860 } });
const page = await ctx.newPage();
const failed = [];
page.on("requestfailed", (r) => failed.push(`${r.url()} ${r.failure()?.errorText}`));
page.on("response", (r) => { if (r.status() >= 400 && !r.url().endsWith("/applications")) failed.push(`${r.status()} ${r.url()}`); });
const resp = await page.goto(url, { waitUntil: "networkidle" });
await page.waitForTimeout(1200);
const info = await page.evaluate(() => ({
  title: document.title,
  url: location.href,
  rootChildren: document.getElementById("root")?.childElementCount ?? 0,
  text: (document.body.innerText || "").replace(/\s+/g, " ").slice(0, 300),
}));
console.log(JSON.stringify({ status: resp?.status(), ...info, failed }, null, 2));
await page.screenshot({ path: "/downloads/live-deep-link.png" });
await browser.close();
