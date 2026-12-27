import { chromium } from "playwright";
const base = process.argv[2] || "http://localhost:4173/Gym-App";
const browser = await chromium.launch();

async function probe(reducedMotion) {
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 860 }, reducedMotion });
  const page = await ctx.newPage();
  await page.goto(base + "/", { waitUntil: "networkidle" });
  await page.waitForSelector(".page-enter", { timeout: 15000 });
  const out = await page.evaluate(() => {
    const el = document.querySelector(".page-enter");
    const cs = getComputedStyle(el);
    const bar = document.querySelector(".grow-bar");
    const barCs = bar ? getComputedStyle(bar) : null;
    const anim = document.querySelector(".reveal, .stagger > *");
    const animCs = anim ? getComputedStyle(anim) : null;
    return {
      pageEnter: { name: cs.animationName, duration: cs.animationDuration },
      bar: barCs ? { name: barCs.animationName, duration: barCs.animationDuration, transition: barCs.transitionDuration } : null,
      child: animCs ? { name: animCs.animationName, duration: animCs.animationDuration } : null,
    };
  });
  await ctx.close();
  return out;
}

const normal = await probe("no-preference");
const reduced = await probe("reduce");
console.log(JSON.stringify({ normal, reduced }, null, 2));
await browser.close();
