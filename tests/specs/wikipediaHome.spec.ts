import { test, expect } from "../fixtures/base.fixture";

test.describe("Wikipedia Home", () => {

    test.beforeEach(async ({ wikipediaHomePage }) => {
        await wikipediaHomePage.open();
        await wikipediaHomePage.closeDonationModalIfVisible();
    });

    test("loads homepage with essential elements", { tag: ["@smoke", "@sanity"] }, async ({ page, wikipediaHomePage }) => {
        await expect(page).toHaveTitle(/Wikipedia/);
        expect(await wikipediaHomePage.isSearchVisible()).toBeTruthy();
        await expect(wikipediaHomePage.getWikipediaLogo()).toBeVisible();
    });

    test("shows many language options", { tag: "@smoke" }, async ({ wikipediaHomePage }) => {
        const languageCount = await wikipediaHomePage.getLanguageCount();
        expect(languageCount).toBeGreaterThan(8);
    });

    test("can open English language portal", { tag: "@smoke" }, async ({ page, wikipediaHomePage }) => {
        await wikipediaHomePage.openEnglishPortal();
        await expect(page).toHaveURL(/en\.wikipedia\.org/);
        await expect(page).toHaveTitle(/Wikipedia/);
    });

    test("search submit navigates to Playwright content", { tag: ["@smoke", "@sanity"] }, async ({ page, wikipediaHomePage }) => {
        await wikipediaHomePage.searchWithEnter("Playwright");
        await expect(page).toHaveURL(/wikipedia\.org/);
        await expect(page).toHaveTitle(/Playwright|Search results/);
    });
});
