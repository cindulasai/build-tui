import { test, expect } from "@microsoft/tui-test";

const bin = process.platform === "win32" ? "hello-tui.exe" : "./hello-tui";
const crash = /panic:|goroutine \d+ \[|Traceback \(most recent call last\)|panicked at/g;

test.use({ program: { file: bin }, rows: 24, columns: 80 });

test("UX-1 help overlay toggles", async ({ terminal }) => {
  await expect(terminal.getByText("? help")).toBeVisible();
  terminal.write("?");
  await expect(terminal.getByText("toggle help")).toBeVisible();
  terminal.keyEscape();
  await expect(terminal.getByText("alpha")).toBeVisible();
  await expect(terminal.getByText(crash)).not.toBeVisible();
});

test("SEC-1 hostile item cannot move the cursor", async ({ terminal }) => {
  await expect(terminal.getByText("OWNED")).toBeVisible();
  const header = terminal.getViewableBuffer()[0].join("");
  expect(header).toContain("hello-tui");
  expect(header).not.toContain("OWNED");
  await expect(terminal.getByText(crash)).not.toBeVisible();
});

test("UX-6 survives resize to 40x10", async ({ terminal }) => {
  await expect(terminal.getByText("alpha")).toBeVisible();
  terminal.resize(40, 10);
  terminal.write("j");
  await expect(terminal.getByText(crash)).not.toBeVisible();
});
