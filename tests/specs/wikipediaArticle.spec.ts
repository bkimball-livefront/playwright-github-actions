import { expect, test } from "../fixtures/base.fixture";

test.describe("Wikipedia Article", () => {

    test.beforeEach(async ({ wikipediaHomePage }) => {
        await wikipediaHomePage.open();
        await wikipediaHomePage.closeDonationModalIfVisible();
    });

    test("complex flow: suggestion navigation + article assertions + history", { tag: ["@regression", "@complex"] }, async ({ page, wikipediaHomePage, wikipediaArticlePage }) => {
        const SEARCH_TERM = "Playwright (software)";

        // Use autosuggest, then assert we arrived at the expected article.
        await wikipediaHomePage.typeSearchAndWaitForSuggestions(SEARCH_TERM);
        await expect(wikipediaHomePage.suggestionLinks.first()).toBeVisible();
        const suggestionTitles = await wikipediaHomePage.getSuggestionTitles();
        expect(suggestionTitles).toContain(SEARCH_TERM);

        await wikipediaHomePage.clickSuggestionByTitle(SEARCH_TERM);
        await wikipediaArticlePage.waitForArticleLoad();

        await expect(page).toHaveURL(/\/wiki\/Playwright_\(software\)/);
        await expect(page).toHaveTitle(`${SEARCH_TERM} - Wikipedia`);
        await expect(wikipediaArticlePage.articleTitle).toHaveText(SEARCH_TERM);
        await expect(wikipediaArticlePage.articleContent).toContainText("Node.js");

        // Continue within article search, then validate browser history behavior.
        await wikipediaArticlePage.searchFromArticle("TypeScript");
        await expect(page).toHaveURL(/\/wiki\/TypeScript/);
        await expect(wikipediaArticlePage.articleTitle).toHaveText("TypeScript");

        await wikipediaArticlePage.goBack();
        await wikipediaArticlePage.waitForArticleLoad();
        await expect(page).toHaveURL(/\/wiki\/Playwright_\(software\)/);
        await expect(wikipediaArticlePage.articleTitle).toHaveText(SEARCH_TERM);

        await wikipediaArticlePage.goForward();
        await wikipediaArticlePage.waitForArticleLoad();
        await expect(page).toHaveURL(/\/wiki\/TypeScript/);
    });
});