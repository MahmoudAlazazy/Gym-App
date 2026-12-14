import { chromium } from "playwright";
const browser = await chromium.launch();
const ctx = await browser.newContext({ viewport: { width: 1280, height: 860 } });
const page = await ctx.newPage();
const failed = [];
page.on("requestfailed", (r) => failed.push(r.url()));
await page.goto("https://mahmoudalazazy.github.io/Gym-App/signin", { waitUntil: "networkidle" });
await page.waitForTimeout(1200);
const out = await page.evaluate(() => {
  const img = [...document.querySelectorAll("img")].find((i) => i.src.includes("fit-club-icon"));
  const fav = document.querySelector('link[rel="icon"]');
  return {
    title: document.title,
    iconSrc: img?.getAttribute("src"),
    naturalSize: img ? `${img.naturalWidth}x${img.naturalHeight}` : null,
    renderedCss: img ? `${Math.round(img.getBoundingClientRect().width)}x${Math.round(img.getBoundingClientRect().height)}` : null,
    complete: img?.complete,
    favicon: fav?.getAttribute("href"),
  };
});
console.log(JSON.stringify({ ...out, failed }, null, 2));
await page.screenshot({ path: "/downloads/live-signin-brand.png" });
await browser.close();
