# Test-writing conventions by stack

## TypeScript / JavaScript — Jest or Vitest
- Colocate: `src/foo.ts` → `src/foo.test.ts` unless repo uses `__tests__/` or `test/`.
- `describe` for module, `it` for scenario. Scenario text becomes `it` string verbatim.
- Match existing mock style (`jest.mock` vs `vi.fn()`).
- `async/await` over `.then()`.

## Kotlin / Android — JUnit
- Unit: `src/test/kotlin/...` mirroring source package.
- Follow repo's method-name style (backtick sentences vs camelCase).
- `runTest { }` for coroutines unless repo uses `runBlocking`.
- Use MockK over Mockito unless repo already uses Mockito. Match existing mock style.

## Espresso (Android View-based UI)
- Location: `src/androidTest/kotlin/...`.
- Selectors: `onView(withId(R.id.…))`. If ID not in diff, mark `review`.
- Use `IdlingResource` for async waits — never `Thread.sleep()`.
- Match existing `ActivityScenarioRule` or `ActivityTestRule` pattern.
- For RecyclerView: `onView(withId(R.id.list)).perform(actionOnItemAtPosition(…))`.

## Jetpack Compose UI Testing
- Location: `src/androidTest/kotlin/...` alongside Espresso tests, or `src/test/kotlin/...` for Robolectric-based Compose tests.
- Use `createComposeRule()` (standalone) or `createAndroidComposeRule<Activity>()` (with Activity context).
- Selectors in priority order: `onNodeWithContentDescription()`, `onNodeWithText()`, `onNodeWithTag()`. Use `testTag` modifier only if the convention exists in the codebase — if not, mark `review`.
- Assertions: `assertIsDisplayed()`, `assertTextEquals()`, `assertIsEnabled()`.
- Actions: `performClick()`, `performTextInput()`, `performScrollTo()`.
- For lazy lists: `performScrollToIndex()` or `performScrollToNode(hasText(…))`.
- Wait for async: `waitUntil { }` or `advanceTimeBy()` with test dispatchers. Never `Thread.sleep()`.
- If the repo uses Hilt, match `@HiltAndroidTest` + `@UninstallModules` pattern.

## XCUITest (iOS)
- Location: `<Project>UITests/` matching Xcode target structure.
- Test class extends `XCTestCase`. Method names start with `test`.
- Launch app in `setUp()`: `let app = XCUIApplication(); app.launch()`.
- Selectors in priority order: `app.buttons["identifier"]`, `app.staticTexts["label"]`, `app.textFields["placeholder"]`. Use accessibility identifiers when available — if not in diff, mark `review`.
- Assertions: `XCTAssertTrue(element.exists)`, `XCTAssertEqual(element.label, "expected")`.
- Waits: `element.waitForExistence(timeout: 5)`. Never `sleep()`.
- For navigation: `app.navigationBars["Title"].buttons["Back"].tap()`.
- For scrolling: `app.swipeUp()` or `element.swipeUp()` to reveal off-screen elements.
- For alerts/sheets: `app.alerts["Title"].buttons["OK"].tap()`.

## Python — pytest
- `tests/` at root mirroring package: `src/auth/jwt.py` → `tests/auth/test_jwt.py`.
- Names start `test_`. Use existing `conftest.py` fixtures before inventing.
- `pytest.mark.parametrize` for multi-input scenarios.

## Playwright
- `e2e/`, `tests/e2e/`, or `playwright/` — follow what exists.
- Prefer `getByRole`, `getByLabel`, `getByTestId`. If no testid convention, mark `review`.
- Don't hardcode timeouts.

## Cypress
- `cypress/e2e/`. `cy.get('[data-cy=...]')` if that convention exists, else `review`.
- `cy.intercept()` over stubbing fetch.

## Go
- `foo.go` → `foo_test.go`, same package. Table-driven tests are idiomatic.

## Flutter / Dart
- Unit: `test/` mirroring `lib/`. Widget: `testWidgets()`. Integration: `integration_test/`.

## General
- One scenario per test. Arrange/Act/Assert structure.
- No debug prints in committed tests.
- Assumptions get a single top-of-test comment: `// Assumes X; adjust if Y.`
- Minimal imports.
