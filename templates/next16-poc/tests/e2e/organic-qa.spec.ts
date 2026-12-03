import { expect, test, type Page } from "@playwright/test";
import fs from "node:fs";
import path from "node:path";

const SCREENSHOT_DIR = path.resolve(process.cwd(), "qa-screenshots");

type AuditCollectors = {
  consoleErrors: string[];
  hydrationWarnings: string[];
  pageErrors: string[];
  badResponses: string[];
};

function attachMonitors(page: Page): AuditCollectors {
  const collectors: AuditCollectors = {
    consoleErrors: [],
    hydrationWarnings: [],
    pageErrors: [],
    badResponses: [],
  };

  page.on("console", (msg) => {
    const text = msg.text();
    if (msg.type() === "error") {
      collectors.consoleErrors.push(text);
    }
    if (/hydrat|did not match|mismatch/i.test(text)) {
      collectors.hydrationWarnings.push(text);
    }
  });

  page.on("pageerror", (err) => {
    collectors.pageErrors.push(String(err));
  });

  page.on("response", (res) => {
    if (res.status() >= 400) {
      collectors.badResponses.push(`${res.status()} ${res.url()}`);
    }
  });

  return collectors;
}

async function runDomInvariants(page: Page): Promise<void> {
  const overflow = await page.evaluate(() => ({
    scrollWidth: document.documentElement.scrollWidth,
    innerWidth: window.innerWidth,
  }));
  expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.innerWidth);

  const images = await page.evaluate(() =>
    Array.from(document.querySelectorAll("img")).map((img) => ({
      src: img.getAttribute("src") ?? "",
      complete: img.complete,
      naturalWidth: img.naturalWidth,
      decoding: img.decoding,
    })),
  );
  for (const img of images) {
    expect(img.complete, `Image not complete: ${img.src}`).toBe(true);
    expect(img.naturalWidth, `Image broken: ${img.src}`).toBeGreaterThan(0);
    expect(img.decoding, `Image decoding must be async: ${img.src}`).toBe("async");
  }

  const deadLinks = await page.evaluate(() =>
    Array.from(document.querySelectorAll("a"))
      .map((a) => a.getAttribute("href") ?? "")
      .filter(
        (href) =>
          href === "" ||
          href === "#" ||
          /^https?:\/\/wa\.me\/?(\?.*)?$/i.test(href),
      ),
  );
  expect(deadLinks, "Dead links or empty wa.me/ links detected").toEqual([]);

  const typography = await page.evaluate(async () => {
    await document.fonts.ready;
    const headings = Array.from(document.querySelectorAll("h1, h2, h3")).map((el) => ({
      tag: el.tagName,
      text: (el.textContent ?? "").trim(),
      fontStyle: window.getComputedStyle(el).fontStyle,
    }));
    const hasEmoji = /[\u{1F300}-\u{1FAFF}]/u.test(document.body.innerText);
    return { headings, hasEmoji };
  });

  expect(typography.hasEmoji, "Unicode emojis are forbidden in UI").toBe(false);
  for (const h of typography.headings) {
    expect(h.fontStyle, `Heading <${h.tag}> "${h.text}" must be upright (normal)`).toBe(
      "normal",
    );
  }
}

test.describe("Organic QA Gate (Mobile + Desktop + 3 JPEG Captures)", () => {
  test.beforeAll(() => {
    fs.mkdirSync(SCREENSHOT_DIR, { recursive: true });
  });

  test("Mobile 390x844: zero errors, zero hydration mismatch, zero overflow, capture #1", async ({
    page,
  }) => {
    const collectors = attachMonitors(page);
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto("/", { waitUntil: "networkidle" });
    await page.waitForTimeout(300);

    await page.screenshot({
      path: path.join(SCREENSHOT_DIR, "mobile-hero.jpg"),
      type: "jpeg",
      quality: 80,
      fullPage: false,
    });

    await runDomInvariants(page);

    expect(collectors.consoleErrors).toEqual([]);
    expect(collectors.hydrationWarnings).toEqual([]);
    expect(collectors.pageErrors).toEqual([]);
    expect(collectors.badResponses).toEqual([]);
  });

  test("Desktop 1440x900: upright foundry headings, interactive state, captures #2 and #3", async ({
    page,
  }) => {
    const collectors = attachMonitors(page);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto("/", { waitUntil: "networkidle" });
    await page.waitForTimeout(300);

    await page.screenshot({
      path: path.join(SCREENSHOT_DIR, "desktop-hero.jpg"),
      type: "jpeg",
      quality: 80,
      fullPage: false,
    });

    await runDomInvariants(page);

    const trigger = page.getByTestId("interactive-trigger").first();
    if ((await trigger.count()) > 0) {
      await trigger.scrollIntoViewIfNeeded();
      await trigger.click();
      await page.waitForTimeout(250);
    } else {
      const section = page.getByTestId("interactive-section").first();
      if ((await section.count()) > 0) {
        await section.scrollIntoViewIfNeeded();
        await page.waitForTimeout(250);
      }
    }

    await page.screenshot({
      path: path.join(SCREENSHOT_DIR, "interactive-state.jpg"),
      type: "jpeg",
      quality: 80,
      fullPage: false,
    });

    expect(collectors.consoleErrors).toEqual([]);
    expect(collectors.hydrationWarnings).toEqual([]);
    expect(collectors.pageErrors).toEqual([]);
    expect(collectors.badResponses).toEqual([]);
  });
});
